#include "HouseEditorController.h"

#include "HouseLibraryController.h"
#include "../core/devices/DeviceFactory.h"
#include "../core/layout/DevicePlacementItem.h"
#include "../core/layout/LayoutItemFactory.h"
#include "../core/layout/LayoutValidator.h"
#include "../core/layout/OpeningItem.h"
#include "../core/layout/RoomItem.h"
#include "../core/layout/WallItem.h"
#include "../infrastructure/persistence/HouseStorage.h"

#include <QSet>
#include <QtGlobal>

#include <cmath>

HouseEditorController::HouseEditorController(
	HouseLibraryController* libraryController,
	QObject* parent
)
	: QObject(parent)
	, m_library(libraryController)
{
	m_draftTimer.setSingleShot(true);
	m_draftTimer.setInterval(1200);
	connect(&m_draftTimer, &QTimer::timeout, this, &HouseEditorController::autosaveDraft);
}

void HouseEditorController::setStorageDirectory(const QString& dir)
{
	m_storageDir = dir.trimmed();
}

QString HouseEditorController::storageDir() const
{
	if (!m_storageDir.isEmpty())
		return m_storageDir;
	return m_library ? m_library->housesDirectory() : HouseStorage::defaultHousesDirectory();
}

bool HouseEditorController::isActive() const { return m_active; }
QString HouseEditorController::houseId() const { return m_document ? m_document->id() : QString(); }
QString HouseEditorController::houseName() const { return m_document ? m_document->name() : QString(); }
bool HouseEditorController::isDirty() const { return m_history.isDirty(); }
bool HouseEditorController::canUndo() const { return m_history.canUndo(); }
bool HouseEditorController::canRedo() const { return m_history.canRedo(); }
QString HouseEditorController::undoDescription() const { return m_history.undoDescription(); }
QString HouseEditorController::redoDescription() const { return m_history.redoDescription(); }
QString HouseEditorController::activeTool() const { return m_activeTool; }
QString HouseEditorController::pendingRoomType() const { return m_pendingRoomType; }
QString HouseEditorController::pendingDeviceType() const { return m_pendingDeviceType; }
QString HouseEditorController::selectedId() const { return m_selectedId; }
QVariantMap HouseEditorController::layout() const { return m_layoutCache; }
QVariantList HouseEditorController::validationIssues() const { return m_issuesCache; }
bool HouseEditorController::hasDraftRecovery() const { return m_hasDraftRecovery; }

QVariantList HouseEditorController::roomTypeOptions() const
{
	QVariantList list;
	for (const QString& type : LayoutDefaults::supportedRoomTypes())
	{
		QVariantMap m;
		m.insert(QStringLiteral("key"), type);
		m.insert(QStringLiteral("label"), LayoutDefaults::roomTypeDisplayName(type));
		m.insert(QStringLiteral("floor"), LayoutDefaults::defaultFloorColorForRoomType(type));
		list.append(m);
	}
	return list;
}

QVariantList HouseEditorController::deviceTypeOptions() const
{
	QVariantList list;
	for (const QString& type : DeviceFactory::supportedTypes())
	{
		QVariantMap m;
		m.insert(QStringLiteral("key"), type);
		m.insert(QStringLiteral("label"), DeviceFactory::displayName(type));
		list.append(m);
	}
	return list;
}

void HouseEditorController::setActiveTool(const QString& tool)
{
	const QString normalized = tool.trimmed().toLower();
	if (m_activeTool == normalized)
		return;
	m_activeTool = normalized;
	emit toolChanged();
}

void HouseEditorController::setPendingRoomType(const QString& roomType)
{
	const QString normalized = roomType.trimmed().toLower();
	if (!LayoutDefaults::supportedRoomTypes().contains(normalized) || m_pendingRoomType == normalized)
		return;
	m_pendingRoomType = normalized;
	emit toolChanged();
}

void HouseEditorController::setPendingDeviceType(const QString& deviceType)
{
	if (m_pendingDeviceType == deviceType)
		return;
	m_pendingDeviceType = deviceType;
	emit toolChanged();
}

void HouseEditorController::setSelectedId(const QString& id)
{
	const QString trimmed = id.trimmed();
	if (m_selectedId == trimmed)
		return;
	m_selectedId = trimmed;
	emit selectionChanged();
}

QVariantMap HouseEditorController::selectedItem() const
{
	if (!m_document || m_selectedId.isEmpty())
		return {};
	const LayoutItem* item = m_document->findItem(m_selectedId);
	if (!item)
		return {};
	QVariantMap map = item->toVariantMap();
	if (const auto* dev = dynamic_cast<const DevicePlacementItem*>(item))
	{
		if (const auto* room = dynamic_cast<const RoomItem*>(m_document->findItem(dev->roomId())))
			map.insert(QStringLiteral("roomName"), room->name());
	}
	return map;
}

void HouseEditorController::rebuildCaches()
{
	if (!m_document)
	{
		m_layoutCache.clear();
		m_issuesCache.clear();
		return;
	}
	m_document->refreshDerivedGeometry();
	m_layoutCache = HouseLibraryController::buildLayoutSnapshot(*m_document);
	m_issuesCache = HouseLibraryController::issuesToVariantList(LayoutValidator::validate(*m_document));
	if (!m_selectedId.isEmpty() && !m_document->findItem(m_selectedId))
		m_selectedId.clear();
}

void HouseEditorController::scheduleDraft()
{
	if (m_active && m_document && m_history.isDirty())
		m_draftTimer.start();
}

void HouseEditorController::autosaveDraft()
{
	if (!m_active || !m_document || !m_history.isDirty())
		return;
	QString error;
	HouseStorage::saveDraft(*m_document, error, storageDir());
}

QString HouseEditorController::openHouse(const QString& id)
{
	if (id == QStringLiteral("default"))
		return QStringLiteral("内置默认房屋为只读，无法编辑");

	std::unique_ptr<HouseDocument> doc;
	QString error;
	if (!HouseStorage::loadHouse(id, doc, error, storageDir()))
		return error;

	m_document = std::move(doc);
	m_history.clear();
	m_selectedId.clear();
	m_activeTool = QStringLiteral("select");
	m_hasDraftRecovery = HouseStorage::hasDraft(m_document->id(), storageDir());
	m_active = true;
	rebuildCaches();

	emit activeChanged();
	emit toolChanged();
	emit draftChanged();
	emit documentChanged();
	emit selectionChanged();
	emit stateChanged();
	return {};
}

QString HouseEditorController::openNewHouse(const QString& name)
{
	const QString trimmed = name.trimmed().isEmpty() ? QStringLiteral("我的新家") : name.trimmed();
	m_document = HouseDocument::createBlank(trimmed);
	QString error;
	if (!HouseStorage::saveHouse(*m_document, error, storageDir()))
		return error;

	m_history.clear();
	m_selectedId.clear();
	m_activeTool = QStringLiteral("room");
	m_hasDraftRecovery = false;
	m_active = true;
	rebuildCaches();

	if (m_library)
		m_library->refresh();

	emit activeChanged();
	emit toolChanged();
	emit draftChanged();
	emit documentChanged();
	emit selectionChanged();
	emit stateChanged();
	return {};
}

void HouseEditorController::closeEditor()
{
	m_draftTimer.stop();
	m_active = false;
	m_selectedId.clear();
	m_hasDraftRecovery = false;
	emit activeChanged();
	emit selectionChanged();
	emit draftChanged();
}

QString HouseEditorController::restoreDraft()
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");
	std::unique_ptr<HouseDocument> draft;
	QString error;
	if (!HouseStorage::loadDraft(m_document->id(), draft, error, storageDir()))
		return error;

	m_document = std::move(draft);
	m_history.clear();
	// Mark dirty by setting cleanIndex out of reach via a harmless rename? Simply keep flag clear and notify.
	m_hasDraftRecovery = false;
	m_selectedId.clear();
	rebuildCaches();
	emit draftChanged();
	emit documentChanged();
	emit selectionChanged();
	emit stateChanged();
	emit statusMessage(QStringLiteral("已恢复未保存草稿，请及时保存"), false);
	return {};
}

void HouseEditorController::discardDraft()
{
	if (m_document)
		HouseStorage::removeDraft(m_document->id(), storageDir());
	m_hasDraftRecovery = false;
	emit draftChanged();
}

QString HouseEditorController::save()
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");

	m_document->refreshDerivedGeometry();
	m_document->touchUpdatedAt();
	QString error;
	if (!HouseStorage::saveHouse(*m_document, error, storageDir()))
	{
		emit statusMessage(error, true);
		return error;
	}

	m_draftTimer.stop();
	HouseStorage::removeDraft(m_document->id(), storageDir());
	m_hasDraftRecovery = false;
	m_history.markClean();
	rebuildCaches();

	if (m_library)
		m_library->reloadIfActive(m_document->id());

	emit draftChanged();
	emit documentChanged();
	emit stateChanged();
	emit statusMessage(QStringLiteral("已保存房屋「%1」").arg(m_document->name()), false);
	return {};
}

QString HouseEditorController::renameHouse(const QString& newName)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");
	return executeCommand(std::make_unique<RenameHouseCommand>(newName));
}

QString HouseEditorController::executeCommand(std::unique_ptr<LayoutCommand> cmd)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");

	QString error;
	if (!m_history.pushAndExecute(std::move(cmd), *m_document, error))
	{
		emit statusMessage(error, true);
		return error;
	}

	rebuildCaches();
	scheduleDraft();
	emit documentChanged();
	emit selectionChanged();
	emit stateChanged();
	return {};
}

QString HouseEditorController::nextDefaultRoomName(const QString& roomType) const
{
	const QString base = LayoutDefaults::roomTypeDisplayName(roomType);
	QSet<QString> existing;
	if (m_document)
	{
		for (const RoomItem* room : m_document->rooms())
			existing.insert(room->name());
	}
	if (!existing.contains(base))
		return base;
	for (int i = 2; i < 100; ++i)
	{
		const QString candidate = base + QString::number(i);
		if (!existing.contains(candidate))
			return candidate;
	}
	return base + QStringLiteral("_") + LayoutItemFactory::newId();
}

QString HouseEditorController::nextDefaultDeviceName(const QString& deviceType) const
{
	const QString base = DeviceFactory::displayName(deviceType);
	int count = 0;
	if (m_document)
	{
		for (const DevicePlacementItem* dev : m_document->devices())
		{
			if (dev->deviceType() == deviceType)
				++count;
		}
	}
	return base + QString::number(count + 1);
}

QString HouseEditorController::addRoomRect(
	double x,
	double y,
	double width,
	double depth,
	const QString& name,
	const QString& roomType
)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");

	double rx = LayoutDefaults::snapToGrid(qMin(x, x + width));
	double ry = LayoutDefaults::snapToGrid(qMin(y, y + depth));
	double rw = LayoutDefaults::snapToGrid(std::abs(width));
	double rd = LayoutDefaults::snapToGrid(std::abs(depth));
	if (rw < 0.8 || rd < 0.8)
		return QStringLiteral("房间尺寸过小（最小 0.8 m × 0.8 m）");

	const QString resolvedType = LayoutDefaults::supportedRoomTypes().contains(roomType)
		? roomType : m_pendingRoomType;
	const QString resolvedName = name.trimmed().isEmpty()
		? nextDefaultRoomName(resolvedType) : name.trimmed();
	const QString roomId = LayoutItemFactory::newId(QStringLiteral("r"));

	auto room = std::make_unique<RoomItem>(roomId, resolvedName, resolvedType, rx, ry, rw, rd);
	auto newWalls = m_document->createNonOverlappingWallsForRoom(*room);

	auto batch = std::make_unique<CompositeCommand>(QStringLiteral("添加房间 ") + resolvedName);
	batch->addCommand(std::make_unique<AddItemCommand>(std::move(room), QStringLiteral("添加房间")));
	for (auto& wall : newWalls)
		batch->addCommand(std::make_unique<AddItemCommand>(std::move(wall), QStringLiteral("生成墙体")));

	const QString err = executeCommand(std::move(batch));
	if (err.isEmpty())
		setSelectedId(roomId);
	return err;
}

QString HouseEditorController::addWallSegment(double x1, double y1, double x2, double y2)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");

	const double sx = LayoutDefaults::snapToGrid(x1);
	const double sy = LayoutDefaults::snapToGrid(y1);
	const double ex = LayoutDefaults::snapToGrid(x2);
	const double ey = LayoutDefaults::snapToGrid(y2);
	if (std::hypot(ex - sx, ey - sy) < 0.2)
		return QStringLiteral("墙体长度过短（至少 0.2 m）");

	const QString wallId = LayoutItemFactory::newId(QStringLiteral("w"));
	auto wall = std::make_unique<WallItem>(wallId, sx, sy, ex, ey);
	const QString err = executeCommand(
		std::make_unique<AddItemCommand>(std::move(wall), QStringLiteral("添加墙体"))
	);
	if (err.isEmpty())
		setSelectedId(wallId);
	return err;
}

QVariantMap HouseEditorController::previewOpeningAt(
	const QString& kind,
	double x,
	double y,
	const QString& ignoreId
) const
{
	QVariantMap res;
	res.insert(QStringLiteral("valid"), false);
	if (!m_document)
		return res;

	const QString resolvedKind = (kind == QStringLiteral("window")) ? QStringLiteral("window") : QStringLiteral("door");
	const double width = resolvedKind == QStringLiteral("window")
		? LayoutDefaults::kDefaultWindowWidth : LayoutDefaults::kDefaultDoorWidth;
	const double height = resolvedKind == QStringLiteral("window")
		? LayoutDefaults::kDefaultWindowHeight : LayoutDefaults::kDefaultDoorHeight;
	const double sill = resolvedKind == QStringLiteral("window")
		? LayoutDefaults::kDefaultWindowSill : 0.0;

	WallProjection proj;
	const WallItem* wall = m_document->findNearestWall(x, y, 0.75, &proj);
	if (!wall)
	{
		res.insert(QStringLiteral("reason"), QStringLiteral("请靠近墙体放置"));
		return res;
	}

	const double wallLen = wall->length();
	double offset = LayoutDefaults::snapToGrid(proj.offset - width * 0.5);
	offset = qBound(0.0, offset, qMax(0.0, wallLen - width));
	const LayoutPoint center = wall->pointAtOffset(offset + width * 0.5);
	const QString error = LayoutValidator::checkOpeningPlacement(
		*m_document, wall->id(), offset, width, height, sill, ignoreId
	);

	res.insert(QStringLiteral("valid"), error.isEmpty());
	res.insert(QStringLiteral("reason"), error);
	res.insert(QStringLiteral("wallId"), wall->id());
	res.insert(QStringLiteral("offset"), offset);
	res.insert(QStringLiteral("width"), width);
	res.insert(QStringLiteral("height"), height);
	res.insert(QStringLiteral("sill"), sill);
	res.insert(QStringLiteral("x"), center.x);
	res.insert(QStringLiteral("y"), center.y);
	res.insert(QStringLiteral("angle"), wall->angleDegrees());
	return res;
}

QString HouseEditorController::addOpeningAt(const QString& kind, double x, double y)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");

	const QVariantMap preview = previewOpeningAt(kind, x, y);
	if (!preview.value(QStringLiteral("valid")).toBool())
		return preview.value(QStringLiteral("reason")).toString();

	const QString resolvedKind = (kind == QStringLiteral("window")) ? QStringLiteral("window") : QStringLiteral("door");
	const QString id = LayoutItemFactory::newId(resolvedKind == QStringLiteral("window") ? QStringLiteral("win") : QStringLiteral("door"));
	auto op = std::make_unique<OpeningItem>(
		id,
		resolvedKind,
		preview.value(QStringLiteral("wallId")).toString(),
		preview.value(QStringLiteral("offset")).toDouble(),
		preview.value(QStringLiteral("width")).toDouble(),
		preview.value(QStringLiteral("height")).toDouble(),
		preview.value(QStringLiteral("sill")).toDouble()
	);
	const QString err = executeCommand(
		std::make_unique<AddItemCommand>(std::move(op), resolvedKind == QStringLiteral("window") ? QStringLiteral("添加窗户") : QStringLiteral("添加门"))
	);
	if (err.isEmpty())
		setSelectedId(id);
	return err;
}

QVariantMap HouseEditorController::previewDeviceAt(const QString& deviceType, double x, double y) const
{
	QVariantMap res;
	res.insert(QStringLiteral("valid"), false);
	if (!m_document)
		return res;

	double px = LayoutDefaults::snapToGrid(x);
	double py = LayoutDefaults::snapToGrid(y);
	QString attachedId;

	if (deviceType == QStringLiteral("Curtain"))
	{
		if (const OpeningItem* win = m_document->findNearestOpening(x, y, QStringLiteral("window"), 1.0))
		{
			px = win->x();
			py = win->y();
			attachedId = win->id();
		}
	}
	else if (deviceType == QStringLiteral("DoorLock"))
	{
		if (const OpeningItem* door = m_document->findNearestOpening(x, y, QStringLiteral("door"), 1.0))
		{
			px = door->x();
			py = door->y();
			attachedId = door->id();
		}
	}

	const RoomItem* room = m_document->findRoomAt(px, py);
	QString reason;
	if (!room)
		reason = QStringLiteral("请将设备放置在房间内");

	res.insert(QStringLiteral("valid"), room != nullptr);
	res.insert(QStringLiteral("reason"), reason);
	res.insert(QStringLiteral("x"), px);
	res.insert(QStringLiteral("y"), py);
	res.insert(QStringLiteral("roomId"), room ? room->id() : QString());
	res.insert(QStringLiteral("roomName"), room ? room->name() : QString());
	res.insert(QStringLiteral("attachedToId"), attachedId);
	return res;
}

QString HouseEditorController::addDeviceAt(const QString& deviceType, double x, double y)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");

	const QString resolvedType = deviceType.trimmed().isEmpty() ? m_pendingDeviceType : deviceType.trimmed();
	const QVariantMap preview = previewDeviceAt(resolvedType, x, y);
	if (!preview.value(QStringLiteral("valid")).toBool())
		return preview.value(QStringLiteral("reason")).toString();

	const QString prefix = resolvedType.left(1).toUpper();
	int seq = static_cast<int>(m_document->devices().size()) + 1;
	QString id = prefix + QString::number(seq);
	while (m_document->findItem(id))
		id = prefix + QString::number(++seq);

	auto dev = std::make_unique<DevicePlacementItem>(
		id,
		resolvedType,
		nextDefaultDeviceName(resolvedType),
		preview.value(QStringLiteral("roomId")).toString(),
		preview.value(QStringLiteral("x")).toDouble(),
		preview.value(QStringLiteral("y")).toDouble()
	);
	dev->setAttachedToId(preview.value(QStringLiteral("attachedToId")).toString());
	if (resolvedType == QStringLiteral("Light") || resolvedType == QStringLiteral("DoorLock"))
		dev->setPowered(true);

	const QString err = executeCommand(
		std::make_unique<AddItemCommand>(std::move(dev), QStringLiteral("添加设备 ") + id)
	);
	if (err.isEmpty())
		setSelectedId(id);
	return err;
}

QString HouseEditorController::moveItemTo(const QString& id, double x, double y, bool merge)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");
	const LayoutItem* item = m_document->findItem(id);
	if (!item)
		return QStringLiteral("元素不存在");

	if (item->itemType() == QStringLiteral("opening"))
		return slideOpeningTo(id, x, y, merge);

	auto copy = item->clone();
	const double nx = LayoutDefaults::snapToGrid(x);
	const double ny = LayoutDefaults::snapToGrid(y);
	copy->translate(nx - item->x(), ny - item->y());
	return executeCommand(std::make_unique<ReplaceItemCommand>(std::move(copy), QStringLiteral("移动元素"), merge));
}

QString HouseEditorController::moveWallEndpoint(const QString& wallId, bool isEnd, double x, double y, bool merge)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");
	const auto* wall = dynamic_cast<const WallItem*>(m_document->findItem(wallId));
	if (!wall)
		return QStringLiteral("墙体不存在");

	const auto snapped = snapPoint(x, y, 0.25);
	const double nx = snapped.value(QStringLiteral("x")).toDouble();
	const double ny = snapped.value(QStringLiteral("y")).toDouble();

	auto copy = std::make_unique<WallItem>(*wall);
	if (isEnd)
		copy->setEnd(nx, ny);
	else
		copy->setPosition(nx, ny);

	if (copy->length() < 0.2)
		return QStringLiteral("墙体长度不能小于 0.2 m");

	return executeCommand(std::make_unique<ReplaceItemCommand>(std::move(copy), QStringLiteral("调整墙体"), merge));
}

QString HouseEditorController::slideOpeningTo(const QString& openingId, double x, double y, bool merge)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");
	const auto* op = dynamic_cast<const OpeningItem*>(m_document->findItem(openingId));
	if (!op)
		return QStringLiteral("门窗不存在");

	WallProjection proj;
	const WallItem* wall = m_document->findNearestWall(x, y, 0.9, &proj);
	if (!wall)
		return QStringLiteral("请沿墙体拖动门窗");

	double offset = LayoutDefaults::snapToGrid(proj.offset - op->width() * 0.5);
	offset = qBound(0.0, offset, qMax(0.0, wall->length() - op->width()));
	const QString err = LayoutValidator::checkOpeningPlacement(
		*m_document, wall->id(), offset, op->width(), op->height(), op->sill(), op->id()
	);
	if (!err.isEmpty())
		return err;

	auto copy = std::make_unique<OpeningItem>(*op);
	copy->setWallId(wall->id());
	copy->setOffset(offset);
	return executeCommand(std::make_unique<ReplaceItemCommand>(std::move(copy), QStringLiteral("移动门窗"), merge));
}

QString HouseEditorController::nudgeSelected(double dx, double dy)
{
	if (!m_document || m_selectedId.isEmpty())
		return {};
	const LayoutItem* item = m_document->findItem(m_selectedId);
	if (!item)
		return {};

	if (const auto* op = dynamic_cast<const OpeningItem*>(item))
	{
		const auto* wall = dynamic_cast<const WallItem*>(m_document->findItem(op->wallId()));
		if (!wall)
			return {};
		const double delta = (std::abs(dx) >= std::abs(dy)) ? dx : dy;
		return slideOpeningTo(op->id(), op->x() + (wall->endX() - wall->x()) / qMax(0.01, wall->length()) * delta,
			op->y() + (wall->endY() - wall->y()) / qMax(0.01, wall->length()) * delta, true);
	}

	return moveItemTo(item->id(), item->x() + dx, item->y() + dy, true);
}

QString HouseEditorController::updateProperty(const QString& id, const QString& key, const QVariant& value)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");
	const LayoutItem* item = m_document->findItem(id);
	if (!item)
		return QStringLiteral("元素不存在");

	auto copy = item->clone();
	QString error;
	if (!copy->applyProperty(key, value, error))
		return error;

	if (const auto* op = dynamic_cast<const OpeningItem*>(copy.get()))
	{
		const QString checkErr = LayoutValidator::checkOpeningPlacement(
			*m_document, op->wallId(), op->offset(), op->width(), op->height(), op->sill(), op->id()
		);
		if (!checkErr.isEmpty())
			return checkErr;
	}

	return executeCommand(std::make_unique<ReplaceItemCommand>(std::move(copy), QStringLiteral("修改属性")));
}

QString HouseEditorController::duplicateSelected()
{
	if (!m_document || m_selectedId.isEmpty())
		return {};
	const LayoutItem* item = m_document->findItem(m_selectedId);
	if (!item)
		return {};

	if (item->itemType() == QStringLiteral("opening"))
		return QStringLiteral("请使用门/窗工具在墙体上新建");

	auto copy = item->clone();
	const QString newId = LayoutItemFactory::newId(copy->itemType());
	copy->setId(newId);
	copy->translate(0.5, 0.5);
	if (auto* room = dynamic_cast<RoomItem*>(copy.get()))
		room->setName(room->name() + QStringLiteral(" 副本"));

	const QString err = executeCommand(
		std::make_unique<AddItemCommand>(std::move(copy), QStringLiteral("复制元素"))
	);
	if (err.isEmpty())
		setSelectedId(newId);
	return err;
}

QString HouseEditorController::deleteSelected()
{
	if (m_selectedId.isEmpty())
		return {};
	return deleteItem(m_selectedId);
}

QString HouseEditorController::deleteItem(const QString& id)
{
	if (!m_document)
		return QStringLiteral("当前没有打开的房屋");
	const LayoutItem* item = m_document->findItem(id);
	if (!item)
		return QStringLiteral("元素不存在");

	auto batch = std::make_unique<CompositeCommand>(QStringLiteral("删除元素"));
	// Cascade remove hosted openings when deleting a wall.
	if (item->itemType() == QStringLiteral("wall"))
	{
		for (const OpeningItem* op : m_document->openingsOnWall(id))
			batch->addCommand(std::make_unique<RemoveItemCommand>(op->id(), QStringLiteral("删除关联门窗")));
	}
	batch->addCommand(std::make_unique<RemoveItemCommand>(id, QStringLiteral("删除元素")));

	const QString err = executeCommand(std::move(batch));
	if (err.isEmpty() && m_selectedId == id)
		setSelectedId(QString());
	return err;
}

bool HouseEditorController::undo()
{
	if (!m_document)
		return false;
	QString error;
	if (!m_history.undo(*m_document, error))
		return false;
	rebuildCaches();
	scheduleDraft();
	emit documentChanged();
	emit selectionChanged();
	emit stateChanged();
	return true;
}

bool HouseEditorController::redo()
{
	if (!m_document)
		return false;
	QString error;
	if (!m_history.redo(*m_document, error))
		return false;
	rebuildCaches();
	scheduleDraft();
	emit documentChanged();
	emit selectionChanged();
	emit stateChanged();
	return true;
}

QVariantMap HouseEditorController::snapPoint(double x, double y, double snapRadius) const
{
	double sx = LayoutDefaults::snapToGrid(x);
	double sy = LayoutDefaults::snapToGrid(y);
	bool snappedToWall = false;

	if (m_document)
	{
		double bestDist = snapRadius;
		for (const WallItem* wall : m_document->walls())
		{
			const double d1 = std::hypot(x - wall->x(), y - wall->y());
			if (d1 <= bestDist)
			{
				bestDist = d1;
				sx = wall->x();
				sy = wall->y();
				snappedToWall = true;
			}
			const double d2 = std::hypot(x - wall->endX(), y - wall->endY());
			if (d2 <= bestDist)
			{
				bestDist = d2;
				sx = wall->endX();
				sy = wall->endY();
				snappedToWall = true;
			}
		}
		if (!snappedToWall)
		{
			WallProjection proj;
			if (m_document->findNearestWall(x, y, snapRadius * 0.7, &proj))
			{
				sx = LayoutDefaults::snapToGrid(proj.x);
				sy = LayoutDefaults::snapToGrid(proj.y);
				snappedToWall = true;
			}
		}
	}

	QVariantMap res;
	res.insert(QStringLiteral("x"), sx);
	res.insert(QStringLiteral("y"), sy);
	res.insert(QStringLiteral("snappedToWall"), snappedToWall);
	return res;
}

QString HouseEditorController::hitTest(double x, double y) const
{
	if (!m_document)
		return {};

	// Priority: devices -> openings -> walls -> rooms
	for (const DevicePlacementItem* dev : m_document->devices())
	{
		if (dev->containsPoint(x, y, 0.35))
			return dev->id();
	}
	for (const OpeningItem* op : m_document->openings())
	{
		if (op->containsPoint(x, y, 0.32))
			return op->id();
	}
	for (const WallItem* wall : m_document->walls())
	{
		if (wall->containsPoint(x, y, 0.22))
			return wall->id();
	}
	for (const RoomItem* room : m_document->rooms())
	{
		if (room->containsPoint(x, y, 0.0))
			return room->id();
	}
	return {};
}

bool HouseEditorController::canActivateCurrentHouse() const
{
	if (!m_document)
		return false;
	QList<ValidationIssue> issues;
	return LayoutValidator::canUseHouse(*m_document, issues);
}
