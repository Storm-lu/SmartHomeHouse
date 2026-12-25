#include "LayoutValidator.h"

#include "DevicePlacementItem.h"
#include "HouseDocument.h"
#include "OpeningItem.h"
#include "RoomItem.h"
#include "WallItem.h"

#include <QHash>

QString LayoutValidator::checkOpeningPlacement(
	const HouseDocument& doc,
	const QString& wallId,
	double offset,
	double width,
	double height,
	double sill,
	const QString& ignoreOpeningId
)
{
	const auto* wall = dynamic_cast<const WallItem*>(doc.findItem(wallId));
	if (!wall)
		return QStringLiteral("门窗未附着到有效墙体");

	const double wallLen = wall->length();
	if (width <= 0.1)
		return QStringLiteral("门窗宽度过小");
	if (offset < -1e-4)
		return QStringLiteral("门窗超出墙体起点");
	if (offset + width > wallLen + 1e-4)
		return QStringLiteral("门窗超出墙体长度（墙长 %1 m）").arg(wallLen, 0, 'f', 2);
	if (sill < -1e-4)
		return QStringLiteral("窗台高度不能为负数");
	if (sill + height > wall->height() + 1e-4)
		return QStringLiteral("门窗超出墙体高度（墙高 %1 m）").arg(wall->height(), 0, 'f', 2);

	for (const OpeningItem* other : doc.openingsOnWall(wallId))
	{
		if (!ignoreOpeningId.isEmpty() && other->id() == ignoreOpeningId)
			continue;
		const double startA = offset;
		const double endA = offset + width;
		const double startB = other->offset();
		const double endB = other->endOffset();
		if (startA < endB - 1e-4 && endA > startB + 1e-4)
			return QStringLiteral("与现有%1重叠").arg(other->isDoor() ? QStringLiteral("门") : QStringLiteral("窗"));
	}

	return {};
}

QString LayoutValidator::checkDevicePlacement(
	const HouseDocument& doc,
	const QString& deviceType,
	double x,
	double y,
	const QString& attachedToId
)
{
	if (!doc.findRoomAt(x, y))
		return QStringLiteral("设备必须放置在房间内部");

	if (deviceType == QStringLiteral("Curtain") && !attachedToId.isEmpty())
	{
		const auto* op = dynamic_cast<const OpeningItem*>(doc.findItem(attachedToId));
		if (!op || !op->isWindow())
			return QStringLiteral("窗帘必须附着在窗户上");
	}
	if (deviceType == QStringLiteral("DoorLock") && !attachedToId.isEmpty())
	{
		const auto* op = dynamic_cast<const OpeningItem*>(doc.findItem(attachedToId));
		if (!op || !op->isDoor())
			return QStringLiteral("门锁必须附着在门上");
	}
	return {};
}

QList<ValidationIssue> LayoutValidator::validate(const HouseDocument& doc)
{
	QList<ValidationIssue> issues;
	const QList<const RoomItem*> rooms = doc.rooms();
	const QList<const WallItem*> walls = doc.walls();
	const QList<const OpeningItem*> openings = doc.openings();
	const QList<const DevicePlacementItem*> devices = doc.devices();

	// 1. At least one room
	if (rooms.isEmpty())
	{
		issues.append({
			ValidationIssue::Severity::Error,
			{},
			QStringLiteral("house"),
			QStringLiteral("至少需要添加一个房间")
		});
	}

	// 2. Unique non-empty room names
	QHash<QString, QString> nameToId;
	for (const RoomItem* room : rooms)
	{
		if (room->name().trimmed().isEmpty())
		{
			issues.append({
				ValidationIssue::Severity::Error,
				room->id(),
				QStringLiteral("room"),
				QStringLiteral("存在未命名的房间")
			});
			continue;
		}
		if (nameToId.contains(room->name()))
		{
			issues.append({
				ValidationIssue::Severity::Error,
				room->id(),
				QStringLiteral("room"),
				QStringLiteral("房间名称重复：「%1」").arg(room->name())
			});
		}
		else
		{
			nameToId.insert(room->name(), room->id());
		}

		if (room->width() < 0.5 || room->depth() < 0.5)
		{
			issues.append({
				ValidationIssue::Severity::Error,
				room->id(),
				QStringLiteral("room"),
				QStringLiteral("房间「%1」尺寸过小").arg(room->name())
			});
		}
	}

	// 3. Valid walls
	for (const WallItem* wall : walls)
	{
		if (wall->length() < 0.1)
		{
			issues.append({
				ValidationIssue::Severity::Error,
				wall->id(),
				QStringLiteral("wall"),
				QStringLiteral("墙体长度过短（小于 0.1 m）")
			});
		}
	}

	// 4. Openings fit their walls and do not overlap
	for (const OpeningItem* op : openings)
	{
		const QString err = checkOpeningPlacement(
			doc, op->wallId(), op->offset(), op->width(), op->height(), op->sill(), op->id()
		);
		if (!err.isEmpty())
		{
			issues.append({
				ValidationIssue::Severity::Error,
				op->id(),
				QStringLiteral("opening"),
				QStringLiteral("%1（%2）：%3")
					.arg(op->isDoor() ? QStringLiteral("门") : QStringLiteral("窗"), op->id(), err)
			});
		}
	}

	// 5. Devices inside valid rooms
	for (const DevicePlacementItem* dev : devices)
	{
		const QString err = checkDevicePlacement(
			doc, dev->deviceType(), dev->x(), dev->y(), dev->attachedToId()
		);
		if (!err.isEmpty())
		{
			issues.append({
				ValidationIssue::Severity::Error,
				dev->id(),
				QStringLiteral("device"),
				QStringLiteral("设备「%1」：%2").arg(dev->name(), err)
			});
		}
		if (dev->deviceType() == QStringLiteral("Curtain") && dev->attachedToId().isEmpty())
		{
			issues.append({
				ValidationIssue::Severity::Warning,
				dev->id(),
				QStringLiteral("device"),
				QStringLiteral("窗帘「%1」未绑定到窗户，3D 视图中将按独立位置显示").arg(dev->name())
			});
		}
		if (dev->deviceType() == QStringLiteral("DoorLock") && dev->attachedToId().isEmpty())
		{
			issues.append({
				ValidationIssue::Severity::Warning,
				dev->id(),
				QStringLiteral("device"),
				QStringLiteral("门锁「%1」未绑定到门，3D 视图中将按独立位置显示").arg(dev->name())
			});
		}
	}

	return issues;
}

bool LayoutValidator::canUseHouse(const HouseDocument& doc, QList<ValidationIssue>& issues)
{
	issues = validate(doc);
	for (const ValidationIssue& issue : issues)
	{
		if (issue.severity == ValidationIssue::Severity::Error)
			return false;
	}
	return true;
}
