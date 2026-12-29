#include "HouseDocument.h"

#include "DevicePlacementItem.h"
#include "LayoutItemFactory.h"
#include "OpeningItem.h"
#include "RoomItem.h"
#include "WallItem.h"
#include "../devices/DeviceFactory.h"
#include "../devices/base/Device.h"
#include "../home/Home.h"
#include "../rooms/Room.h"

#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonParseError>
#include <QJsonValue>
#include <QSet>
#include <QUuid>

#include <algorithm>
#include <cmath>

namespace
{
	struct Interval
	{
		double start = 0.0;
		double end = 0.0;
	};

	QString currentIsoTimestamp()
	{
		return QDateTime::currentDateTime().toString(Qt::ISODate);
	}

	double normalizedDegrees(double degrees)
	{
		double result = std::fmod(degrees, 360.0);
		if (result < 0.0)
			result += 360.0;
		return result;
	}

	double angularDistance(double a, double b)
	{
		const double diff = std::fmod(std::abs(a - b), 360.0);
		return diff > 180.0 ? 360.0 - diff : diff;
	}

	QList<Interval> subtractIntervals(double totalStart, double totalEnd, QList<Interval> cuts)
	{
		std::sort(cuts.begin(), cuts.end(), [](const Interval& a, const Interval& b) {
			return a.start < b.start;
		});

		QList<Interval> result;
		double cursor = totalStart;
		for (const Interval& cut : cuts)
		{
			const double s = qMax(totalStart, cut.start);
			const double e = qMin(totalEnd, cut.end);
			if (e <= s + 1e-4)
				continue;
			if (s > cursor + 0.02)
				result.append({ cursor, s });
			cursor = qMax(cursor, e);
		}
		if (totalEnd > cursor + 0.02)
			result.append({ cursor, totalEnd });
		return result;
	}

	QJsonArray serializeScenes(const QList<Scene>& scenes)
	{
		QJsonArray result;
		for (const Scene& scene : scenes)
		{
			const QVariantMap variant = scene.toVariant();
			QJsonObject obj;
			obj.insert(QStringLiteral("name"), variant.value(QStringLiteral("name")).toString());
			obj.insert(QStringLiteral("enabled"), variant.value(QStringLiteral("enabled")).toBool());
			obj.insert(QStringLiteral("runs"), variant.value(QStringLiteral("runs")).toInt());
			QJsonArray actions;
			for (const QVariant& av : variant.value(QStringLiteral("actions")).toList())
			{
				const QVariantMap am = av.toMap();
				QJsonObject ao;
				ao.insert(QStringLiteral("device"), am.value(QStringLiteral("device")).toString());
				ao.insert(QStringLiteral("key"), am.value(QStringLiteral("key")).toString());
				ao.insert(QStringLiteral("value"), QJsonValue::fromVariant(am.value(QStringLiteral("value"))));
				actions.append(ao);
			}
			obj.insert(QStringLiteral("actions"), actions);
			result.append(obj);
		}
		return result;
	}

	bool parseScenes(const QJsonArray& arr, QList<Scene>& outScenes, QString& error)
	{
		QList<Scene> scenes;
		QSet<QString> names;
		for (const QJsonValue& sv : arr)
		{
			if (!sv.isObject())
			{
				error = QStringLiteral("场景项应为对象");
				return false;
			}
			const QJsonObject so = sv.toObject();
			const QString name = so.value(QStringLiteral("name")).toString().trimmed();
			if (name.isEmpty())
			{
				error = QStringLiteral("场景名称不能为空");
				return false;
			}
			if (names.contains(name))
				continue;
			names.insert(name);

			Scene scene(name);
			if (so.contains(QStringLiteral("enabled")))
				scene.setEnabled(so.value(QStringLiteral("enabled")).toBool(true));
			if (so.contains(QStringLiteral("runs")))
				scene.setRunCount(so.value(QStringLiteral("runs")).toInt(0));

			const QJsonArray actions = so.value(QStringLiteral("actions")).toArray();
			for (const QJsonValue& av : actions)
			{
				if (!av.isObject())
					continue;
				const QJsonObject ao = av.toObject();
				const QString devId = ao.value(QStringLiteral("device")).toString().trimmed();
				const QString key = ao.value(QStringLiteral("key")).toString();
				if (devId.isEmpty() || key.isEmpty() || !ao.contains(QStringLiteral("value")))
					continue;
				scene.addAction(devId, key, ao.value(QStringLiteral("value")).toVariant());
			}
			scenes.append(scene);
		}
		outScenes = scenes;
		return true;
	}
}

HouseDocument::HouseDocument(const QString& id, const QString& name)
	: m_id(id.trimmed().isEmpty() ? QUuid::createUuid().toString(QUuid::WithoutBraces) : id.trimmed())
	, m_name(name.trimmed().isEmpty() ? QStringLiteral("我的新家") : name.trimmed())
	, m_createdAt(currentIsoTimestamp())
	, m_updatedAt(m_createdAt)
{}

HouseDocument::HouseDocument(const HouseDocument& other)
	: m_schemaVersion(other.m_schemaVersion)
	, m_id(other.m_id)
	, m_name(other.m_name)
	, m_createdAt(other.m_createdAt)
	, m_updatedAt(other.m_updatedAt)
	, m_scenes(other.m_scenes)
{
	m_items.reserve(other.m_items.size());
	for (const auto& item : other.m_items)
	{
		if (item)
			m_items.push_back(item->clone());
	}
}

HouseDocument& HouseDocument::operator=(const HouseDocument& other)
{
	if (this == &other)
		return *this;
	m_schemaVersion = other.m_schemaVersion;
	m_id = other.m_id;
	m_name = other.m_name;
	m_createdAt = other.m_createdAt;
	m_updatedAt = other.m_updatedAt;
	m_scenes = other.m_scenes;
	m_items.clear();
	m_items.reserve(other.m_items.size());
	for (const auto& item : other.m_items)
	{
		if (item)
			m_items.push_back(item->clone());
	}
	return *this;
}

int HouseDocument::schemaVersion() const { return m_schemaVersion; }
QString HouseDocument::id() const { return m_id; }
void HouseDocument::setId(const QString& id) { m_id = id.trimmed(); }
QString HouseDocument::name() const { return m_name; }

void HouseDocument::setName(const QString& name)
{
	const QString trimmed = name.trimmed();
	if (!trimmed.isEmpty())
		m_name = trimmed;
}

QString HouseDocument::createdAt() const { return m_createdAt; }
void HouseDocument::setCreatedAt(const QString& isoTimestamp) { m_createdAt = isoTimestamp; }
QString HouseDocument::updatedAt() const { return m_updatedAt; }
void HouseDocument::setUpdatedAt(const QString& isoTimestamp) { m_updatedAt = isoTimestamp; }
void HouseDocument::touchUpdatedAt() { m_updatedAt = currentIsoTimestamp(); }

const std::vector<std::unique_ptr<LayoutItem>>& HouseDocument::items() const
{
	return m_items;
}

int HouseDocument::itemCount() const
{
	return static_cast<int>(m_items.size());
}

void HouseDocument::addItem(std::unique_ptr<LayoutItem> item)
{
	if (!item)
		return;
	if (item->id().isEmpty())
		item->setId(LayoutItemFactory::newId(item->itemType()));
	m_items.push_back(std::move(item));
}

std::unique_ptr<LayoutItem> HouseDocument::removeItem(const QString& id)
{
	const QString target = id.trimmed();
	for (auto it = m_items.begin(); it != m_items.end(); ++it)
	{
		if (*it && (*it)->id() == target)
		{
			auto removed = std::move(*it);
			m_items.erase(it);
			return removed;
		}
	}
	return nullptr;
}

LayoutItem* HouseDocument::findItem(const QString& id)
{
	const QString target = id.trimmed();
	for (const auto& item : m_items)
	{
		if (item && item->id() == target)
			return item.get();
	}
	return nullptr;
}

const LayoutItem* HouseDocument::findItem(const QString& id) const
{
	const QString target = id.trimmed();
	for (const auto& item : m_items)
	{
		if (item && item->id() == target)
			return item.get();
	}
	return nullptr;
}

QList<RoomItem*> HouseDocument::rooms()
{
	QList<RoomItem*> result;
	for (const auto& item : m_items)
	{
		if (auto* room = dynamic_cast<RoomItem*>(item.get()))
			result.append(room);
	}
	return result;
}

QList<const RoomItem*> HouseDocument::rooms() const
{
	QList<const RoomItem*> result;
	for (const auto& item : m_items)
	{
		if (const auto* room = dynamic_cast<const RoomItem*>(item.get()))
			result.append(room);
	}
	return result;
}

QList<WallItem*> HouseDocument::walls()
{
	QList<WallItem*> result;
	for (const auto& item : m_items)
	{
		if (auto* wall = dynamic_cast<WallItem*>(item.get()))
			result.append(wall);
	}
	return result;
}

QList<const WallItem*> HouseDocument::walls() const
{
	QList<const WallItem*> result;
	for (const auto& item : m_items)
	{
		if (const auto* wall = dynamic_cast<const WallItem*>(item.get()))
			result.append(wall);
	}
	return result;
}

QList<OpeningItem*> HouseDocument::openings()
{
	QList<OpeningItem*> result;
	for (const auto& item : m_items)
	{
		if (auto* op = dynamic_cast<OpeningItem*>(item.get()))
			result.append(op);
	}
	return result;
}

QList<const OpeningItem*> HouseDocument::openings() const
{
	QList<const OpeningItem*> result;
	for (const auto& item : m_items)
	{
		if (const auto* op = dynamic_cast<const OpeningItem*>(item.get()))
			result.append(op);
	}
	return result;
}

QList<DevicePlacementItem*> HouseDocument::devices()
{
	QList<DevicePlacementItem*> result;
	for (const auto& item : m_items)
	{
		if (auto* dev = dynamic_cast<DevicePlacementItem*>(item.get()))
			result.append(dev);
	}
	return result;
}

QList<const DevicePlacementItem*> HouseDocument::devices() const
{
	QList<const DevicePlacementItem*> result;
	for (const auto& item : m_items)
	{
		if (const auto* dev = dynamic_cast<const DevicePlacementItem*>(item.get()))
			result.append(dev);
	}
	return result;
}

QList<const OpeningItem*> HouseDocument::openingsOnWall(const QString& wallId) const
{
	QList<const OpeningItem*> result;
	for (const OpeningItem* op : openings())
	{
		if (op->wallId() == wallId)
			result.append(op);
	}
	std::sort(result.begin(), result.end(), [](const OpeningItem* a, const OpeningItem* b) {
		return a->offset() < b->offset();
	});
	return result;
}

const RoomItem* HouseDocument::findRoomAt(double x, double y) const
{
	for (const RoomItem* room : rooms())
	{
		if (room->containsPoint(x, y, 0.001))
			return room;
	}
	return nullptr;
}

const RoomItem* HouseDocument::findRoomByName(const QString& name) const
{
	const QString target = name.trimmed();
	for (const RoomItem* room : rooms())
	{
		if (room->name() == target)
			return room;
	}
	return nullptr;
}

const WallItem* HouseDocument::findNearestWall(
	double px,
	double py,
	double maxDistance,
	WallProjection* outProj
) const
{
	const WallItem* best = nullptr;
	double bestDist = maxDistance;
	WallProjection bestProj;
	for (const WallItem* wall : walls())
	{
		const WallProjection proj = wall->projectPoint(px, py);
		if (proj.distance <= bestDist)
		{
			bestDist = proj.distance;
			best = wall;
			bestProj = proj;
		}
	}
	if (best && outProj)
		*outProj = bestProj;
	return best;
}

const OpeningItem* HouseDocument::findNearestOpening(
	double px,
	double py,
	const QString& kindFilter,
	double maxDistance
) const
{
	const OpeningItem* best = nullptr;
	double bestDist = maxDistance;
	for (const OpeningItem* op : openings())
	{
		if (!kindFilter.isEmpty() && op->kind() != kindFilter)
			continue;
		const double dist = std::hypot(px - op->x(), py - op->y());
		if (dist <= bestDist)
		{
			bestDist = dist;
			best = op;
		}
	}
	return best;
}

QList<Scene>& HouseDocument::scenes() { return m_scenes; }
const QList<Scene>& HouseDocument::scenes() const { return m_scenes; }
void HouseDocument::setScenes(const QList<Scene>& scenes) { m_scenes = scenes; }

WallDevicePlacement HouseDocument::resolveWallDevicePlacement(
	const WallItem& wall,
	double pointerX,
	double pointerY,
	const QString& preferredRoomId,
	double preferredRotation,
	bool hasPreferredRotation
) const
{
	WallDevicePlacement out;
	if (wall.length() <= 1e-9)
		return out;

	constexpr double kPi = 3.14159265358979323846;
	constexpr double kSideEpsilon = 1e-4;
	const double angle = wall.angleDegrees();
	const double radians = angle * (kPi / 180.0);
	// Front normal for rotation == wall angle; matches CustomHouseScene3D
	// (local +Z maps to (-sin(rotation), cos(rotation)) in plan coordinates).
	const double nx = -std::sin(radians);
	const double ny = std::cos(radians);
	const WallProjection proj = wall.projectPoint(pointerX, pointerY);
	out.x = proj.x;
	out.y = proj.y;
	out.rotation = normalizedDegrees(angle);
	const double side = (pointerX - proj.x) * nx + (pointerY - proj.y) * ny;
	const bool onCenterline = std::abs(side) <= kSideEpsilon;
	const double probe = wall.thickness() * 0.5 + 0.01;

	const RoomItem* target = nullptr;
	if (!onCenterline)
	{
		const double sign = side > 0.0 ? 1.0 : -1.0;
		target = findRoomAt(proj.x + nx * probe * sign, proj.y + ny * probe * sign);
		if (!target)
			target = findRoomAt(pointerX, pointerY);
		if (!target)
			return out;
	}
	else
	{
		if (!preferredRoomId.isEmpty())
		{
			// Only honor a preferred room while it is still adjacent to this
			// wall (e.g. dragging a device along a shared wall must keep its
			// side, but dragging it onto a different wall must not keep an
			// unrelated room id).
			const auto* preferred = dynamic_cast<const RoomItem*>(findItem(preferredRoomId));
			if (preferred)
			{
				const RoomItem* plusRoom = findRoomAt(proj.x + nx * probe, proj.y + ny * probe);
				const RoomItem* minusRoom = findRoomAt(proj.x - nx * probe, proj.y - ny * probe);
				const bool adjacent = (plusRoom && plusRoom->id() == preferred->id())
					|| (minusRoom && minusRoom->id() == preferred->id())
					|| preferred->containsPoint(proj.x, proj.y, 0.001);
				if (adjacent)
					target = preferred;
			}
		}
		if (!target)
			target = findRoomAt(proj.x, proj.y);
		if (!target)
			target = findRoomAt(pointerX, pointerY);
		if (!target)
			return out;
	}

	const bool plusInside = target->containsPoint(
		proj.x + nx * probe, proj.y + ny * probe, 0.001
	);
	const bool minusInside = target->containsPoint(
		proj.x - nx * probe, proj.y - ny * probe, 0.001
	);

	double rotation = angle;
	if (plusInside != minusInside)
	{
		rotation = plusInside ? angle : angle + 180.0;
	}
	else if (!onCenterline)
	{
		rotation = side > 0.0 ? angle : angle + 180.0;
	}
	else if (hasPreferredRotation)
	{
		const double preferred = normalizedDegrees(preferredRotation);
		const double first = normalizedDegrees(angle);
		const double second = normalizedDegrees(angle + 180.0);
		rotation = angularDistance(first, preferred) <= angularDistance(second, preferred)
			? first : second;
	}
	else
	{
		const LayoutRect roomRect = target->rect();
		const double centerSide = (roomRect.centerX() - proj.x) * nx
			+ (roomRect.centerY() - proj.y) * ny;
		rotation = centerSide < -1e-9 ? angle + 180.0 : angle;
	}

	out.valid = true;
	out.x = proj.x;
	out.y = proj.y;
	out.rotation = normalizedDegrees(rotation);
	out.roomId = target->id();
	out.roomName = target->name();
	return out;
}

void HouseDocument::refreshDerivedGeometry()
{
	// Recompute world center & angle of every opening from its host wall.
	for (OpeningItem* op : openings())
	{
		const auto* wall = dynamic_cast<const WallItem*>(findItem(op->wallId()));
		if (!wall)
			continue;
		const double midOffset = op->offset() + op->width() * 0.5;
		const LayoutPoint mid = wall->pointAtOffset(midOffset);
		op->setPosition(mid.x, mid.y);
		op->setRotation(wall->angleDegrees());
	}

	// Keep attached devices aligned to openings if they still exist.
	for (DevicePlacementItem* dev : devices())
	{
		bool resolvedWallRoom = false;
		if (!dev->attachedToId().isEmpty())
		{
			if (const auto* op = dynamic_cast<const OpeningItem*>(findItem(dev->attachedToId())))
			{
				dev->setPosition(op->x(), op->y());
				dev->setRotation(op->rotation());
			}
			else if (const auto* wall = dynamic_cast<const WallItem*>(findItem(dev->attachedToId())))
			{
				if (DeviceFactory::mountingType(dev->deviceType()) == Device::MountingType::Wall)
				{
					const WallDevicePlacement placement = resolveWallDevicePlacement(
						*wall,
						dev->x(),
						dev->y(),
						dev->roomId(),
						dev->rotation(),
						true
					);
					if (placement.valid)
					{
						dev->setPosition(placement.x, placement.y);
						dev->setRotation(placement.rotation);
						dev->setRoomId(placement.roomId);
						resolvedWallRoom = true;
					}
				}
			}
		}
		// A wall-mounted device on a shared wall keeps the room chosen by its
		// facing side; findRoomAt() would always return the first drawn room.
		if (!resolvedWallRoom)
		{
			if (const RoomItem* room = findRoomAt(dev->x(), dev->y()))
				dev->setRoomId(room->id());
		}
	}
}

LayoutRect HouseDocument::bounds() const
{
	LayoutRect rect;
	for (const auto& item : m_items)
	{
		if (!item)
			continue;
		if (item->itemType() == QStringLiteral("room") || item->itemType() == QStringLiteral("wall"))
			rect = rect.united(item->boundingBox());
	}
	if (!rect.isValid())
		return { 0.0, 0.0, 10.0, 8.0 };
	return rect;
}

QList<WallSegment3D> HouseDocument::splitWallSegments(const WallItem& wall) const
{
	QList<WallSegment3D> segments;
	const double len = wall.length();
	if (len <= 0.01)
		return segments;

	const QList<const OpeningItem*> wallOpenings = openingsOnWall(wall.id());
	QList<Interval> cuts;
	for (const OpeningItem* op : wallOpenings)
	{
		const double s = qMax(0.0, op->offset());
		const double e = qMin(len, op->endOffset());
		if (e <= s + 0.01)
			continue;
		cuts.append({ s, e });

		const LayoutPoint p0 = wall.pointAtOffset(s);
		const LayoutPoint p1 = wall.pointAtOffset(e);
		const double sill = op->isDoor() ? 0.0 : qBound(0.0, op->sill(), wall.height());
		const double head = qBound(sill, sill + op->height(), wall.height());

		// Sill wall below windows
		if (sill > 0.02)
		{
			WallSegment3D low;
			low.startX = p0.x;
			low.startY = p0.y;
			low.endX = p1.x;
			low.endY = p1.y;
			low.bottom = 0.0;
			low.top = sill;
			low.thickness = wall.thickness();
			low.kind = QStringLiteral("wall");
			segments.append(low);
		}

		// Lintel wall above doors/windows
		if (wall.height() - head > 0.02)
		{
			WallSegment3D lintel;
			lintel.startX = p0.x;
			lintel.startY = p0.y;
			lintel.endX = p1.x;
			lintel.endY = p1.y;
			lintel.bottom = head;
			lintel.top = wall.height();
			lintel.thickness = wall.thickness();
			lintel.kind = QStringLiteral("wall");
			segments.append(lintel);
		}

		// The opening leaf/pane itself
		WallSegment3D pane;
		pane.startX = p0.x;
		pane.startY = p0.y;
		pane.endX = p1.x;
		pane.endY = p1.y;
		pane.bottom = sill;
		pane.top = head;
		pane.thickness = op->isDoor() ? 0.05 : 0.06;
		pane.kind = op->kind();
		pane.openingId = op->id();
		segments.append(pane);
	}

	const QList<Interval> solids = subtractIntervals(0.0, len, cuts);
	for (const Interval& solid : solids)
	{
		const LayoutPoint p0 = wall.pointAtOffset(solid.start);
		const LayoutPoint p1 = wall.pointAtOffset(solid.end);
		WallSegment3D seg;
		seg.startX = p0.x;
		seg.startY = p0.y;
		seg.endX = p1.x;
		seg.endY = p1.y;
		seg.bottom = 0.0;
		seg.top = wall.height();
		seg.thickness = wall.thickness();
		seg.kind = QStringLiteral("wall");
		segments.append(seg);
	}

	return segments;
}

std::vector<std::unique_ptr<WallItem>> HouseDocument::createNonOverlappingWallsForRoom(
	const RoomItem& room,
	double thickness,
	double height
) const
{
	struct Edge
	{
		double x1, y1, x2, y2;
	};
	const LayoutRect r = room.rect();
	const QList<Edge> edges{
		{ r.left(), r.top(), r.right(), r.top() },
		{ r.right(), r.top(), r.right(), r.bottom() },
		{ r.right(), r.bottom(), r.left(), r.bottom() },
		{ r.left(), r.bottom(), r.left(), r.top() }
	};

	const QList<const WallItem*> existingWalls = walls();
	std::vector<std::unique_ptr<WallItem>> created;

	for (const Edge& edge : edges)
	{
		const double dx = edge.x2 - edge.x1;
		const double dy = edge.y2 - edge.y1;
		const double edgeLen = std::hypot(dx, dy);
		if (edgeLen < 0.1)
			continue;

		const double ux = dx / edgeLen;
		const double uy = dy / edgeLen;
		QList<Interval> covered;

		for (const WallItem* wall : existingWalls)
		{
			if (wall->length() < 0.05)
				continue;
			const double perp1 = std::abs((wall->x() - edge.x1) * (-uy) + (wall->y() - edge.y1) * ux);
			const double perp2 = std::abs((wall->endX() - edge.x1) * (-uy) + (wall->endY() - edge.y1) * ux);
			if (perp1 > 0.05 || perp2 > 0.05)
				continue;

			const double t1 = (wall->x() - edge.x1) * ux + (wall->y() - edge.y1) * uy;
			const double t2 = (wall->endX() - edge.x1) * ux + (wall->endY() - edge.y1) * uy;
			const double s = qMax(0.0, qMin(t1, t2));
			const double e = qMin(edgeLen, qMax(t1, t2));
			if (e > s + 0.02)
				covered.append({ s, e });
		}

		const QList<Interval> uncovered = subtractIntervals(0.0, edgeLen, covered);
		for (const Interval& seg : uncovered)
		{
			if (seg.end - seg.start < 0.1)
				continue;
			const double sx = LayoutDefaults::snapToGrid(edge.x1 + ux * seg.start);
			const double sy = LayoutDefaults::snapToGrid(edge.y1 + uy * seg.start);
			const double ex = LayoutDefaults::snapToGrid(edge.x1 + ux * seg.end);
			const double ey = LayoutDefaults::snapToGrid(edge.y1 + uy * seg.end);
			created.push_back(std::make_unique<WallItem>(
				LayoutItemFactory::newId(QStringLiteral("w")),
				sx, sy, ex, ey, thickness, height
			));
		}
	}

	return created;
}

std::unique_ptr<Home> HouseDocument::buildRuntimeHome(QString* error) const
{
	auto home = std::make_unique<Home>();
	QHash<QString, QString> roomIdToName;

	for (const RoomItem* room : rooms())
	{
		if (room->name().isEmpty())
			continue;
		QString opError;
		if (!home->addRoom(room->name(), &opError))
		{
			if (error)
				*error = opError;
			return nullptr;
		}
		roomIdToName.insert(room->id(), room->name());
	}

	for (const DevicePlacementItem* dp : devices())
	{
		QString roomName = roomIdToName.value(dp->roomId());
		if (roomName.isEmpty())
		{
			if (const RoomItem* found = findRoomAt(dp->x(), dp->y()))
				roomName = roomIdToName.value(found->id());
		}
		if (roomName.isEmpty())
		{
			if (error)
				*error = QStringLiteral("设备「%1」未位于任何房间内").arg(dp->name());
			return nullptr;
		}

		QString opError;
		if (!home->addDevice(roomName, dp->deviceType(), dp->id(), dp->name(), &opError))
		{
			if (error)
				*error = opError;
			return nullptr;
		}

		Device* device = home->findDevice(dp->id());
		if (!device)
			continue;
		device->setPowered(dp->powered());
		const QVariantMap& props = dp->properties();
		for (auto it = props.constBegin(); it != props.constEnd(); ++it)
		{
			QString propError;
			device->applyAction(it.key(), it.value(), propError);
		}
	}

	return home;
}

void HouseDocument::syncDeviceStatesFromHome(const Home& home)
{
	for (DevicePlacementItem* dp : devices())
	{
		const Device* runtime = home.findDevice(dp->id());
		if (!runtime)
			continue;
		dp->setPowered(runtime->powered());
		QVariantMap props;
		for (const QVariant& pv : runtime->tunableProperties())
		{
			const QVariantMap pm = pv.toMap();
			if (pm.value(QStringLiteral("readOnly")).toBool())
				continue;
			props.insert(pm.value(QStringLiteral("key")).toString(), pm.value(QStringLiteral("value")));
		}
		dp->setProperties(props);
	}
	touchUpdatedAt();
}

QJsonObject HouseDocument::toJsonObject() const
{
	QJsonArray roomArr;
	QJsonArray wallArr;
	QJsonArray openingArr;
	QJsonArray deviceArr;

	for (const auto& item : m_items)
	{
		if (!item)
			continue;
		const QString type = item->itemType();
		if (type == QStringLiteral("room"))
			roomArr.append(item->toJson());
		else if (type == QStringLiteral("wall"))
			wallArr.append(item->toJson());
		else if (type == QStringLiteral("opening"))
			openingArr.append(item->toJson());
		else if (type == QStringLiteral("device"))
			deviceArr.append(item->toJson());
	}

	QJsonObject root;
	root.insert(QStringLiteral("format"), QStringLiteral("SmartHomeHouseLayout"));
	root.insert(QStringLiteral("schemaVersion"), m_schemaVersion);
	root.insert(QStringLiteral("id"), m_id);
	root.insert(QStringLiteral("name"), m_name);
	root.insert(QStringLiteral("createdAt"), m_createdAt);
	root.insert(QStringLiteral("updatedAt"), m_updatedAt);
	root.insert(QStringLiteral("rooms"), roomArr);
	root.insert(QStringLiteral("walls"), wallArr);
	root.insert(QStringLiteral("openings"), openingArr);
	root.insert(QStringLiteral("devices"), deviceArr);
	root.insert(QStringLiteral("scenes"), serializeScenes(m_scenes));
	return root;
}

bool HouseDocument::fromJsonObject(const QJsonObject& obj, QString& error)
{
	if (!obj.contains(QStringLiteral("schemaVersion")))
	{
		error = QStringLiteral("文件缺少 schemaVersion 字段");
		return false;
	}
	const int version = obj.value(QStringLiteral("schemaVersion")).toInt(-1);
	if (version <= 0)
	{
		error = QStringLiteral("文件版本无效");
		return false;
	}
	if (version > LayoutDefaults::kSchemaVersion)
	{
		error = QStringLiteral("文件来自更新版本（schemaVersion=%1，当前支持 %2），请升级应用后打开")
			.arg(version)
			.arg(LayoutDefaults::kSchemaVersion);
		return false;
	}

	const QString id = obj.value(QStringLiteral("id")).toString().trimmed();
	const QString name = obj.value(QStringLiteral("name")).toString().trimmed();
	if (id.isEmpty() || name.isEmpty())
	{
		error = QStringLiteral("房屋文件缺少 id 或 name");
		return false;
	}

	if (!obj.value(QStringLiteral("rooms")).isArray()
		|| !obj.value(QStringLiteral("walls")).isArray()
		|| !obj.value(QStringLiteral("openings")).isArray()
		|| !obj.value(QStringLiteral("devices")).isArray())
	{
		error = QStringLiteral("房屋文件缺少 rooms / walls / openings / devices 数组");
		return false;
	}

	std::vector<std::unique_ptr<LayoutItem>> parsedItems;
	QSet<QString> seenIds;

	auto loadArray = [&](const QString& arrayKey, const QString& itemType) -> bool {
		const QJsonArray arr = obj.value(arrayKey).toArray();
		for (const QJsonValue& val : arr)
		{
			if (!val.isObject())
			{
				error = arrayKey + QStringLiteral(" 中的元素应为对象");
				return false;
			}
			auto item = LayoutItemFactory::createFromJson(itemType, val.toObject(), error);
			if (!item)
				return false;
			if (seenIds.contains(item->id()))
			{
				error = QStringLiteral("存在重复元素 ID：") + item->id();
				return false;
			}
			seenIds.insert(item->id());
			parsedItems.push_back(std::move(item));
		}
		return true;
	};

	if (!loadArray(QStringLiteral("rooms"), QStringLiteral("room"))
		|| !loadArray(QStringLiteral("walls"), QStringLiteral("wall"))
		|| !loadArray(QStringLiteral("openings"), QStringLiteral("opening"))
		|| !loadArray(QStringLiteral("devices"), QStringLiteral("device")))
	{
		return false;
	}

	QList<Scene> parsedScenes;
	if (obj.contains(QStringLiteral("scenes")))
	{
		if (!obj.value(QStringLiteral("scenes")).isArray())
		{
			error = QStringLiteral("scenes 字段应为数组");
			return false;
		}
		if (!parseScenes(obj.value(QStringLiteral("scenes")).toArray(), parsedScenes, error))
			return false;
	}

	m_schemaVersion = version;
	m_id = id;
	m_name = name;
	m_createdAt = obj.value(QStringLiteral("createdAt")).toString(currentIsoTimestamp());
	m_updatedAt = obj.value(QStringLiteral("updatedAt")).toString(m_createdAt);
	m_items = std::move(parsedItems);
	m_scenes = parsedScenes;
	refreshDerivedGeometry();
	return true;
}

QByteArray HouseDocument::serialize() const
{
	return QJsonDocument(toJsonObject()).toJson(QJsonDocument::Indented);
}

bool HouseDocument::deserialize(const QByteArray& bytes, QString& error)
{
	QJsonParseError parseError;
	const QJsonDocument doc = QJsonDocument::fromJson(bytes, &parseError);
	if (parseError.error != QJsonParseError::NoError)
	{
		error = QStringLiteral("JSON 解析失败：") + parseError.errorString();
		return false;
	}
	if (!doc.isObject())
	{
		error = QStringLiteral("文件根节点应为 JSON 对象");
		return false;
	}
	return fromJsonObject(doc.object(), error);
}

std::unique_ptr<HouseDocument> HouseDocument::createBlank(const QString& name)
{
	return std::make_unique<HouseDocument>(QString(), name);
}
