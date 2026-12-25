#include "HouseLibraryController.h"

#include "SmartHomeController.h"
#include "../core/home/Home.h"
#include "../core/layout/DevicePlacementItem.h"
#include "../core/layout/LayoutValidator.h"
#include "../core/layout/OpeningItem.h"
#include "../core/layout/RoomItem.h"
#include "../core/layout/WallItem.h"
#include "../infrastructure/persistence/HouseStorage.h"

#include <QDateTime>
#include <QUrl>
#include <QUuid>

namespace
{
	QString formatDisplayTime(const QString& iso)
	{
		const QDateTime dt = QDateTime::fromString(iso, Qt::ISODate);
		if (dt.isValid())
			return dt.toString(QStringLiteral("yyyy-MM-dd HH:mm"));
		return iso;
	}
}

HouseLibraryController::HouseLibraryController(
	SmartHomeController* smartHomeController,
	QObject* parent
)
	: QObject(parent)
	, m_smartHome(smartHomeController)
{
	m_persistTimer.setSingleShot(true);
	m_persistTimer.setInterval(400);
	connect(&m_persistTimer, &QTimer::timeout, this, &HouseLibraryController::persistActiveCustomState);

	if (m_smartHome)
		connect(m_smartHome, &SmartHomeController::stateChanged, this, &HouseLibraryController::onSmartHomeStateChanged);
}

HouseLibraryController::~HouseLibraryController()
{
	persistActiveCustomState();
}

void HouseLibraryController::setStorageDirectory(const QString& dir)
{
	m_storageDir = dir.trimmed();
	emit housesChanged();
}

QString HouseLibraryController::housesDirectory() const
{
	return m_storageDir.isEmpty() ? HouseStorage::defaultHousesDirectory() : m_storageDir;
}

QString HouseLibraryController::normalizeFilePath(const QString& pathOrUrl)
{
	const QString trimmed = pathOrUrl.trimmed();
	if (trimmed.startsWith(QStringLiteral("file:///"), Qt::CaseInsensitive)
		|| trimmed.startsWith(QStringLiteral("file://"), Qt::CaseInsensitive))
	{
		return QUrl(trimmed).toLocalFile();
	}
	return trimmed;
}

QVariantList HouseLibraryController::issuesToVariantList(const QList<ValidationIssue>& issues)
{
	QVariantList result;
	for (const ValidationIssue& issue : issues)
	{
		QVariantMap map;
		map.insert(QStringLiteral("severity"),
			issue.severity == ValidationIssue::Severity::Error ? QStringLiteral("error") : QStringLiteral("warning"));
		map.insert(QStringLiteral("itemId"), issue.itemId);
		map.insert(QStringLiteral("itemType"), issue.itemType);
		map.insert(QStringLiteral("message"), issue.message);
		result.append(map);
	}
	return result;
}

QVariantMap HouseLibraryController::buildLayoutSnapshot(const HouseDocument& doc)
{
	const LayoutRect bounds = doc.bounds();
	QVariantMap boundsMap;
	boundsMap.insert(QStringLiteral("x"), bounds.x);
	boundsMap.insert(QStringLiteral("y"), bounds.y);
	boundsMap.insert(QStringLiteral("width"), bounds.width);
	boundsMap.insert(QStringLiteral("depth"), bounds.depth);
	boundsMap.insert(QStringLiteral("centerX"), bounds.centerX());
	boundsMap.insert(QStringLiteral("centerY"), bounds.centerY());

	QVariantList roomList;
	for (const RoomItem* room : doc.rooms())
		roomList.append(room->toVariantMap());

	QVariantList wallList;
	QVariantList segmentList;
	for (const WallItem* wall : doc.walls())
	{
		wallList.append(wall->toVariantMap());
		const QList<WallSegment3D> segs = doc.splitWallSegments(*wall);
		for (const WallSegment3D& seg : segs)
		{
			QVariantMap sm;
			sm.insert(QStringLiteral("wallId"), wall->id());
			sm.insert(QStringLiteral("startX"), seg.startX);
			sm.insert(QStringLiteral("startY"), seg.startY);
			sm.insert(QStringLiteral("endX"), seg.endX);
			sm.insert(QStringLiteral("endY"), seg.endY);
			sm.insert(QStringLiteral("bottom"), seg.bottom);
			sm.insert(QStringLiteral("top"), seg.top);
			sm.insert(QStringLiteral("thickness"), seg.thickness);
			sm.insert(QStringLiteral("kind"), seg.kind);
			sm.insert(QStringLiteral("openingId"), seg.openingId);
			segmentList.append(sm);
		}
	}

	QVariantList openingList;
	for (const OpeningItem* op : doc.openings())
		openingList.append(op->toVariantMap());

	QVariantList deviceList;
	for (const DevicePlacementItem* dev : doc.devices())
	{
		QVariantMap dm = dev->toVariantMap();
		if (const auto* room = dynamic_cast<const RoomItem*>(doc.findItem(dev->roomId())))
			dm.insert(QStringLiteral("roomName"), room->name());
		else
			dm.insert(QStringLiteral("roomName"), QString());
		deviceList.append(dm);
	}

	QVariantMap snapshot;
	snapshot.insert(QStringLiteral("id"), doc.id());
	snapshot.insert(QStringLiteral("name"), doc.name());
	snapshot.insert(QStringLiteral("bounds"), boundsMap);
	snapshot.insert(QStringLiteral("rooms"), roomList);
	snapshot.insert(QStringLiteral("walls"), wallList);
	snapshot.insert(QStringLiteral("wallSegments"), segmentList);
	snapshot.insert(QStringLiteral("openings"), openingList);
	snapshot.insert(QStringLiteral("devices"), deviceList);
	return snapshot;
}

QVariantList HouseLibraryController::houses() const
{
	QVariantList result;

	// Always list the built-in read-only default house first.
	QVariantMap defaultEntry;
	defaultEntry.insert(QStringLiteral("id"), QStringLiteral("default"));
	defaultEntry.insert(QStringLiteral("name"), QStringLiteral("默认示范户型"));
	defaultEntry.insert(QStringLiteral("builtIn"), true);
	defaultEntry.insert(QStringLiteral("updatedAt"), QStringLiteral("内置只读"));
	defaultEntry.insert(QStringLiteral("roomCount"), 8);
	defaultEntry.insert(QStringLiteral("deviceCount"), 14);
	defaultEntry.insert(QStringLiteral("valid"), true);
	defaultEntry.insert(QStringLiteral("errorMessage"), QString());
	defaultEntry.insert(QStringLiteral("active"), isDefaultHouse());
	result.append(defaultEntry);

	const QList<HouseSummary> saved = HouseStorage::listHouses(m_storageDir);
	for (const HouseSummary& s : saved)
	{
		QVariantMap entry;
		entry.insert(QStringLiteral("id"), s.id);
		entry.insert(QStringLiteral("name"), s.name);
		entry.insert(QStringLiteral("builtIn"), false);
		entry.insert(QStringLiteral("updatedAt"), formatDisplayTime(s.updatedAt));
		entry.insert(QStringLiteral("filePath"), s.filePath);
		entry.insert(QStringLiteral("roomCount"), s.roomCount);
		entry.insert(QStringLiteral("deviceCount"), s.deviceCount);
		entry.insert(QStringLiteral("valid"), s.valid);
		entry.insert(QStringLiteral("errorMessage"), s.errorMessage);
		entry.insert(QStringLiteral("active"), activeHouseId() == s.id);
		result.append(entry);
	}
	return result;
}

QString HouseLibraryController::activeHouseId() const
{
	return m_smartHome ? m_smartHome->activeHouseId() : QStringLiteral("default");
}

QString HouseLibraryController::activeHouseName() const
{
	return m_smartHome ? m_smartHome->activeHouseName() : QStringLiteral("默认示范户型");
}

bool HouseLibraryController::isDefaultHouse() const
{
	return activeHouseId() == QStringLiteral("default");
}

QVariantMap HouseLibraryController::activeLayout() const
{
	return m_activeLayout;
}

QString HouseLibraryController::lastCreatedHouseId() const
{
	return m_lastCreatedId;
}

void HouseLibraryController::refresh()
{
	emit housesChanged();
}

QString HouseLibraryController::createBlankHouse(const QString& name)
{
	const QString trimmed = name.trimmed().isEmpty() ? QStringLiteral("我的新家") : name.trimmed();
	auto doc = HouseDocument::createBlank(trimmed);
	QString error;
	if (!HouseStorage::saveHouse(*doc, error, m_storageDir))
		return error;
	m_lastCreatedId = doc->id();
	emit housesChanged();
	return {};
}

QString HouseLibraryController::renameHouse(const QString& id, const QString& newName)
{
	if (id == QStringLiteral("default"))
		return QStringLiteral("内置默认房屋为只读，无法重命名");
	const QString trimmed = newName.trimmed();
	if (trimmed.isEmpty())
		return QStringLiteral("房屋名称不能为空");

	std::unique_ptr<HouseDocument> doc;
	QString error;
	if (!HouseStorage::loadHouse(id, doc, error, m_storageDir))
		return error;

	doc->setName(trimmed);
	doc->touchUpdatedAt();
	if (!HouseStorage::saveHouse(*doc, error, m_storageDir))
		return error;

	if (activeHouseId() == id && m_activeCustomDoc)
	{
		m_activeCustomDoc->setName(trimmed);
		m_activeLayout = buildLayoutSnapshot(*m_activeCustomDoc);
		emit activeLayoutChanged();
		emit activeHouseChanged();
	}
	emit housesChanged();
	return {};
}

QString HouseLibraryController::duplicateHouse(const QString& id)
{
	if (id == QStringLiteral("default"))
		return QStringLiteral("暂不支持直接复制内置默认房屋，请新建空白房屋");

	std::unique_ptr<HouseDocument> doc;
	QString error;
	if (!HouseStorage::loadHouse(id, doc, error, m_storageDir))
		return error;

	doc->setId(QUuid::createUuid().toString(QUuid::WithoutBraces));
	doc->setName(doc->name() + QStringLiteral(" 副本"));
	doc->touchUpdatedAt();
	if (!HouseStorage::saveHouse(*doc, error, m_storageDir))
		return error;

	m_lastCreatedId = doc->id();
	emit housesChanged();
	return {};
}

QString HouseLibraryController::deleteHouse(const QString& id)
{
	if (id == QStringLiteral("default"))
		return QStringLiteral("内置默认房屋无法删除");

	QString error;
	if (!HouseStorage::deleteHouse(id, error, m_storageDir))
		return error;

	if (activeHouseId() == id)
	{
		m_activeCustomDoc.reset();
		m_activeLayout.clear();
		if (m_smartHome)
		{
			m_suppressSync = true;
			m_smartHome->activateDefaultHouse();
			m_suppressSync = false;
		}
		emit activeLayoutChanged();
		emit activeHouseChanged();
	}
	emit housesChanged();
	return {};
}

QString HouseLibraryController::importHouse(const QString& filePathOrUrl)
{
	const QString path = normalizeFilePath(filePathOrUrl);
	if (path.isEmpty())
		return QStringLiteral("请选择要导入的 JSON 文件");

	std::unique_ptr<HouseDocument> imported;
	QString error;
	if (!HouseStorage::importHouse(path, imported, error, m_storageDir))
		return error;

	m_lastCreatedId = imported->id();
	emit housesChanged();
	return {};
}

QString HouseLibraryController::exportHouse(const QString& id, const QString& destPathOrUrl)
{
	if (id == QStringLiteral("default"))
		return QStringLiteral("内置默认房屋无需导出");
	const QString dest = normalizeFilePath(destPathOrUrl);
	if (dest.isEmpty())
		return QStringLiteral("导出路径不能为空");

	QString error;
	if (!HouseStorage::exportHouse(id, dest, error, m_storageDir))
		return error;
	return {};
}

QString HouseLibraryController::validateHouseForUse(const QString& id) const
{
	if (id == QStringLiteral("default"))
		return {};

	std::unique_ptr<HouseDocument> doc;
	QString error;
	if (!HouseStorage::loadHouse(id, doc, error, m_storageDir))
		return error;

	QList<ValidationIssue> issues;
	if (!LayoutValidator::canUseHouse(*doc, issues))
	{
		for (const ValidationIssue& issue : issues)
		{
			if (issue.severity == ValidationIssue::Severity::Error)
				return issue.message;
		}
	}
	return {};
}

QVariantList HouseLibraryController::validationIssuesForHouse(const QString& id) const
{
	if (id == QStringLiteral("default"))
		return {};

	std::unique_ptr<HouseDocument> doc;
	QString error;
	if (!HouseStorage::loadHouse(id, doc, error, m_storageDir))
	{
		QVariantMap err;
		err.insert(QStringLiteral("severity"), QStringLiteral("error"));
		err.insert(QStringLiteral("itemId"), QString());
		err.insert(QStringLiteral("itemType"), QStringLiteral("file"));
		err.insert(QStringLiteral("message"), error);
		return { err };
	}

	return issuesToVariantList(LayoutValidator::validate(*doc));
}

QString HouseLibraryController::selectHouse(const QString& id)
{
	persistActiveCustomState();

	if (id == QStringLiteral("default"))
	{
		m_activeCustomDoc.reset();
		m_activeLayout.clear();
		if (m_smartHome)
		{
			m_suppressSync = true;
			m_smartHome->activateDefaultHouse();
			m_suppressSync = false;
		}
		emit activeLayoutChanged();
		emit activeHouseChanged();
		emit housesChanged();
		return {};
	}

	std::unique_ptr<HouseDocument> doc;
	QString error;
	if (!HouseStorage::loadHouse(id, doc, error, m_storageDir))
		return error;

	QList<ValidationIssue> issues;
	if (!LayoutValidator::canUseHouse(*doc, issues))
	{
		for (const ValidationIssue& issue : issues)
		{
			if (issue.severity == ValidationIssue::Severity::Error)
				return QStringLiteral("房屋尚未完善，无法启用：") + issue.message;
		}
	}

	auto runtimeHome = doc->buildRuntimeHome(&error);
	if (!runtimeHome)
		return error.isEmpty() ? QStringLiteral("无法构建房屋运行时模型") : error;

	const QList<Scene> scenes = doc->scenes();
	m_activeCustomDoc = std::move(doc);
	m_activeLayout = buildLayoutSnapshot(*m_activeCustomDoc);

	if (m_smartHome)
	{
		m_suppressSync = true;
		const QString err = m_smartHome->activateCustomHouse(
			m_activeCustomDoc->id(),
			m_activeCustomDoc->name(),
			std::move(runtimeHome),
			scenes
		);
		m_suppressSync = false;
		if (!err.isEmpty())
			return err;
	}

	emit activeLayoutChanged();
	emit activeHouseChanged();
	emit housesChanged();
	return {};
}

void HouseLibraryController::reloadIfActive(const QString& id)
{
	emit housesChanged();
	if (id == activeHouseId() && id != QStringLiteral("default"))
		selectHouse(id);
}

void HouseLibraryController::onSmartHomeStateChanged()
{
	if (m_suppressSync || isDefaultHouse() || !m_activeCustomDoc)
		return;
	m_persistTimer.start();
}

void HouseLibraryController::persistActiveCustomState()
{
	m_persistTimer.stop();
	if (isDefaultHouse() || !m_activeCustomDoc || !m_smartHome || !m_smartHome->activeHome())
		return;

	m_activeCustomDoc->syncDeviceStatesFromHome(*m_smartHome->activeHome());
	m_activeCustomDoc->setScenes(m_smartHome->activeScenes());
	QString error;
	HouseStorage::saveHouse(*m_activeCustomDoc, error, m_storageDir);
}
