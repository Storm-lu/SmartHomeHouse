#include "SmartHomeController.h"

#include "../core/devices/DeviceFactory.h"
#include "../core/devices/base/Device.h"
#include "../core/home/Home.h"
#include "../core/rooms/Room.h"
#include "../infrastructure/persistence/ConfigStorage.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QStandardPaths>
#include <QStringList>
#include <QVariantMap>

namespace
{
	QString defaultLogPath()
	{
		QStringList candidates;
		const QString configuredPath = qEnvironmentVariable("SMART_HOME_LOG_FILE");
		if (!configuredPath.isEmpty())
			candidates.append(configuredPath);

		for (const QString& base : {
			QStandardPaths::writableLocation(QStandardPaths::AppDataLocation),
			QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation),
			QCoreApplication::applicationDirPath()
		})
		{
			if (!base.isEmpty())
				candidates.append(QDir(base).filePath(QStringLiteral("logs/operations.log")));
		}
		candidates.append(QDir::current().filePath(QStringLiteral("logs/operations.log")));

		// AppData or Temp can be read-only in restricted deployments. Pick the
		// first location where the log file can actually be opened instead of
		// dropping every operation log entry.
		for (const QString& candidate : candidates)
		{
			const QFileInfo info(candidate);
			if (!QDir().mkpath(info.absolutePath()))
				continue;
			QFile probe(candidate);
			if (probe.open(QIODevice::WriteOnly | QIODevice::Append))
				return candidate;
		}
		return candidates.constLast();
	}

	QVariantMap deviceToVariant(const Device* device)
	{
		QVariantMap map;
		map.insert(QStringLiteral("id"), device->id());
		map.insert(QStringLiteral("name"), device->name());
		map.insert(QStringLiteral("room"), device->room());
		map.insert(QStringLiteral("type"), device->deviceType());
		map.insert(QStringLiteral("on"), device->powered());
		map.insert(QStringLiteral("online"), device->online());
		map.insert(QStringLiteral("alertActive"), device->isAlertActive());
		map.insert(QStringLiteral("alertMessage"), device->alertMessage());
		map.insert(QStringLiteral("participatesInAllOff"), device->participatesInAllOff());
		map.insert(QStringLiteral("mounting"), Device::mountingTypeKey(device->mountingType()));
		map.insert(QStringLiteral("props"), device->tunableProperties());
		return map;
	}

	QString propertyLabel(const Device* device, const QString& key)
	{
		for (const QVariant& propertyVariant : device->tunableProperties())
		{
			const QVariantMap property = propertyVariant.toMap();
			if (property.value(QStringLiteral("key")).toString() == key)
				return property.value(QStringLiteral("label")).toString();
		}
		return key;
	}
}

SmartHomeController::SmartHomeController(QObject* parent)
	: QObject(parent), m_home(std::make_unique<Home>()), m_log(defaultLogPath())
{
	seedDemo();
}

SmartHomeController::~SmartHomeController() = default;

void SmartHomeController::seedDemo()
{
	const QStringList roomNames{
		QStringLiteral("客厅"),
		QStringLiteral("主卧"),
		QStringLiteral("卧室1"),
		QStringLiteral("卧室2"),
		QStringLiteral("餐厅"),
		QStringLiteral("厨房"),
		QStringLiteral("卫生间"),
		QStringLiteral("阳台")
	};

	for (const QString& roomName : roomNames)
		m_home->addRoom(roomName);

	for (int index = 0; index < roomNames.size(); ++index)
	{
		const QString& roomName = roomNames.at(index);
		m_home->addDevice(
			roomName,
			QStringLiteral("Light"),
			QStringLiteral("L") + QString::number(index + 1),
			roomName + QStringLiteral("灯")
		);
	}

	m_home->addDevice(QStringLiteral("客厅"), QStringLiteral("AirConditioner"), QStringLiteral("A1"), QStringLiteral("空调"));
	m_home->addDevice(QStringLiteral("客厅"), QStringLiteral("Curtain"), QStringLiteral("C1"), QStringLiteral("窗帘"));
	m_home->addDevice(QStringLiteral("客厅"), QStringLiteral("Sensor"), QStringLiteral("S1"), QStringLiteral("传感器"));
	m_home->addDevice(QStringLiteral("客厅"), QStringLiteral("DoorLock"), QStringLiteral("D1"), QStringLiteral("入户门锁"));
	m_home->addDevice(QStringLiteral("主卧"), QStringLiteral("AirConditioner"), QStringLiteral("A2"), QStringLiteral("空调"));
	m_home->addDevice(QStringLiteral("主卧"), QStringLiteral("Curtain"), QStringLiteral("C2"), QStringLiteral("窗帘"));

	// The demo starts with every room's lights switched on and the front door lock active.
	for (Room* room : m_home->rooms())
	{
		for (Device* device : room->devices())
		{
			if (device->isLightSource() || device->deviceType() == QStringLiteral("DoorLock"))
				device->setPowered(true);
		}
	}

	Scene comingHome(QStringLiteral("回家"));
	comingHome.addAction(QStringLiteral("L1"), QStringLiteral("on"), QStringLiteral("开"));
	comingHome.addAction(QStringLiteral("A1"), QStringLiteral("on"), QStringLiteral("开"));
	comingHome.addAction(QStringLiteral("C1"), QStringLiteral("open"), 80);
	m_scenes.append(comingHome);

	Scene leaving(QStringLiteral("离家"));
	for (int index = 0; index < roomNames.size(); ++index)
		leaving.addAction(QStringLiteral("L") + QString::number(index + 1), QStringLiteral("on"), QStringLiteral("关"));
	leaving.addAction(QStringLiteral("A1"), QStringLiteral("on"), QStringLiteral("关"));
	m_scenes.append(leaving);

	Scene sleeping(QStringLiteral("睡眠"));
	sleeping.addAction(QStringLiteral("L1"), QStringLiteral("on"), QStringLiteral("关"));
	sleeping.addAction(QStringLiteral("C2"), QStringLiteral("open"), 0);
	sleeping.addAction(QStringLiteral("A2"), QStringLiteral("temp"), 27);
	m_scenes.append(sleeping);

	Scene movie(QStringLiteral("观影"));
	movie.addAction(QStringLiteral("L1"), QStringLiteral("brightness"), 20);
	movie.addAction(QStringLiteral("C1"), QStringLiteral("open"), 0);
	m_scenes.append(movie);
}

QVariantList SmartHomeController::rooms() const
{
	QVariantList result;
	for (const Room* room : m_home->rooms())
	{
		QVariantList deviceList;
		for (const Device* device : room->devices())
			deviceList.append(deviceToVariant(device));

		QVariantMap roomMap;
		roomMap.insert(QStringLiteral("name"), room->name());
		roomMap.insert(QStringLiteral("devices"), deviceList);
		result.append(roomMap);
	}
	return result;
}

QVariantList SmartHomeController::devices() const
{
	QVariantList result;
	for (const Room* room : m_home->rooms())
	{
		for (const Device* device : room->devices())
			result.append(deviceToVariant(device));
	}
	return result;
}

QVariantList SmartHomeController::scenes() const
{
	QVariantList result;
	for (const Scene& scene : m_scenes)
		result.append(scene.toVariant());
	return result;
}

QVariantList SmartHomeController::logs() const
{
	QVariantList result;
	const QStringList& entries = m_log.entries();
	result.reserve(entries.size());
	for (const QString& entry : entries)
		result.append(entry);
	return result;
}

QVariantList SmartHomeController::types() const
{
	QVariantList result;
	for (const QString& type : DeviceFactory::supportedTypes())
	{
		QVariantMap map;
		map.insert(QStringLiteral("key"), type);
		map.insert(QStringLiteral("label"), DeviceFactory::displayName(type));
		result.append(map);
	}
	return result;
}

QString SmartHomeController::logFilePath() const
{
	return m_log.filePath();
}

QString SmartHomeController::activeHouseId() const
{
	return m_activeHouseId;
}

QString SmartHomeController::activeHouseName() const
{
	return m_activeHouseName;
}

bool SmartHomeController::isDefaultHouse() const
{
	return m_activeHouseId == QStringLiteral("default");
}

const Home* SmartHomeController::activeHome() const
{
	return m_home.get();
}

const QList<Scene>& SmartHomeController::activeScenes() const
{
	return m_scenes;
}

bool SmartHomeController::activateDefaultHouse()
{
	if (m_activeHouseId == QStringLiteral("default"))
		return true;

	if (m_defaultHome)
	{
		m_home = std::move(m_defaultHome);
		m_scenes = m_defaultScenes;
		m_defaultScenes.clear();
	}
	m_activeHouseId = QStringLiteral("default");
	m_activeHouseName = QStringLiteral("默认示范户型");
	m_log.append(QStringLiteral("切换至默认示范户型"));
	emit activeHouseChanged();
	emit stateChanged();
	emit logsChanged();
	return true;
}

QString SmartHomeController::activateCustomHouse(
	const QString& houseId,
	const QString& houseName,
	std::unique_ptr<Home> home,
	const QList<Scene>& scenes
)
{
	if (!home)
		return fail(QStringLiteral("自定义房屋数据无效"));
	if (houseId.trimmed().isEmpty() || houseId == QStringLiteral("default"))
		return fail(QStringLiteral("自定义房屋 ID 无效"));

	if (m_activeHouseId == QStringLiteral("default"))
	{
		m_defaultHome = std::move(m_home);
		m_defaultScenes = m_scenes;
	}

	m_home = std::move(home);
	m_scenes = scenes;
	m_activeHouseId = houseId.trimmed();
	m_activeHouseName = houseName.trimmed().isEmpty() ? QStringLiteral("自定义房屋") : houseName.trimmed();
	m_log.append(QStringLiteral("切换至自定义房屋「%1」").arg(m_activeHouseName));
	emit activeHouseChanged();
	emit stateChanged();
	emit logsChanged();
	return {};
}

QString SmartHomeController::commit(const QString& message)
{
	m_log.append(message);
	emit stateChanged();
	emit logsChanged();
	return {};
}

QString SmartHomeController::fail(const QString& error)
{
	m_log.append(QStringLiteral("错误：") + error);
	emit logsChanged();
	return error;
}

Scene* SmartHomeController::findScene(const QString& name)
{
	const QString target = name.trimmed();
	for (Scene& scene : m_scenes)
	{
		if (scene.name() == target)
			return &scene;
	}
	return nullptr;
}

QString SmartHomeController::addRoom(const QString& name)
{
	QString error;
	if (!m_home->addRoom(name, &error))
		return fail(error);
	return commit(QStringLiteral("添加房间 ") + name.trimmed());
}

QString SmartHomeController::removeRoom(const QString& name)
{
	QString error;
	if (!m_home->removeRoom(name, &error))
		return fail(error);
	return commit(QStringLiteral("删除房间 ") + name.trimmed());
}

QString SmartHomeController::addDevice(
	const QString& roomName,
	const QString& type,
	const QString& id,
	const QString& name
)
{
	QString error;
	if (!m_home->addDevice(roomName, type, id, name, &error))
		return fail(error);
	return commit(QStringLiteral("添加设备 ") + id.trimmed());
}

QString SmartHomeController::removeDevice(const QString& id)
{
	QString error;
	if (!m_home->removeDevice(id, &error))
		return fail(error);
	return commit(QStringLiteral("删除设备 ") + id.trimmed());
}

QString SmartHomeController::setPower(const QString& id, bool powered)
{
	QString error;
	if (!m_home->setDevicePower(id, powered, &error))
		return fail(error);
	return commit(id.trimmed() + (powered ? QStringLiteral(" 开启") : QStringLiteral(" 关闭")));
}

QString SmartHomeController::setValue(const QString& id, const QString& key, const QVariant& value)
{
	Device* device = m_home->findDevice(id);
	if (!device)
		return fail(QStringLiteral("设备 ID 不存在：") + id);

	QString error;
	if (!device->applyAction(key, value, error))
		return fail(error);
	return commit(
		device->id() + QStringLiteral(" ") + propertyLabel(device, key)
		+ QStringLiteral(" = ") + value.toString()
	);
}

QString SmartHomeController::setRoomPower(const QString& name, bool powered)
{
	QString error;
	if (!m_home->setRoomPower(name, powered, &error))
		return fail(error);
	return commit(name.trimmed() + (powered ? QStringLiteral(" 全部开启") : QStringLiteral(" 全部关闭")));
}

QString SmartHomeController::setAllPower(bool powered)
{
	QString error;
	if (!m_home->setAllPower(powered, &error))
		return fail(error);
	return commit(powered ? QStringLiteral("全屋开启") : QStringLiteral("全屋关闭"));
}

QString SmartHomeController::toggleRoomLight(const QString& name)
{
	if (name.trimmed().isEmpty())
		return fail(QStringLiteral("请先选择房间"));

	Room* room = m_home->findRoom(name);
	if (!room)
		return fail(QStringLiteral("房间不存在：") + name);

	const bool turnOn = !room->hasActiveLight();
	QString error;
	if (!room->setLightPower(turnOn, &error))
		return fail(error);
	return commit(room->name() + (turnOn ? QStringLiteral(" 开灯") : QStringLiteral(" 关灯")));
}

bool SmartHomeController::roomLit(const QString& name) const
{
	return m_home->hasActiveLight(name);
}

QString SmartHomeController::addScene(const QString& name)
{
	const QString trimmed = name.trimmed();
	if (trimmed.isEmpty() || findScene(trimmed))
		return fail(QStringLiteral("场景名为空或已存在"));

	m_scenes.append(Scene(trimmed));
	return commit(QStringLiteral("添加场景 ") + trimmed);
}

QString SmartHomeController::setSceneEnabled(const QString& name, bool enabled)
{
	Scene* scene = findScene(name);
	if (!scene)
		return fail(QStringLiteral("场景不存在：") + name);

	scene->setEnabled(enabled);
	return commit(scene->name() + (enabled ? QStringLiteral(" 已启用") : QStringLiteral(" 已禁用")));
}

QString SmartHomeController::addAction(
	const QString& sceneName,
	const QString& deviceId,
	const QString& key,
	const QVariant& value
)
{
	Scene* scene = findScene(sceneName);
	if (!scene)
		return fail(QStringLiteral("场景不存在"));

	Device* device = m_home->findDevice(deviceId);
	if (!device)
		return fail(QStringLiteral("设备 ID 不存在：") + deviceId);

	QString error;
	if (!device->validateAction(key, value, error))
		return fail(error);

	scene->addAction(device->id(), key, value);
	return commit(QStringLiteral("场景 ") + scene->name() + QStringLiteral(" 添加动作 ") + device->id());
}

QString SmartHomeController::runScene(const QString& name)
{
	Scene* scene = findScene(name);
	if (!scene || !scene->enabled())
		return fail(QStringLiteral("场景不存在或已禁用"));

	QStringList actionEntries;
	QString error;
	const bool succeeded = scene->execute(*m_home, actionEntries, error);
	for (const QString& entry : actionEntries)
		m_log.append(entry);
	m_log.append(QStringLiteral("执行场景 ") + scene->name());
	emit stateChanged();
	emit logsChanged();
	return succeeded ? QString() : error;
}

QString SmartHomeController::save(const QString& path)
{
	const QString target = path.trimmed();
	QString error;
	if (!ConfigStorage::save(*m_home, m_scenes, target, error))
		return fail(error);
	return commit(QStringLiteral("保存 ") + target);
}

QString SmartHomeController::load(const QString& path)
{
	const QString target = path.trimmed();
	std::unique_ptr<Home> loadedHome;
	QList<Scene> loadedScenes;
	QString error;
	if (!ConfigStorage::load(target, loadedHome, loadedScenes, error))
		return fail(error);

	m_home = std::move(loadedHome);
	m_scenes = loadedScenes;
	return commit(QStringLiteral("加载 ") + target);
}

QString SmartHomeController::describe(const QString& id) const
{
	const Device* device = m_home->findDevice(id);
	if (!device)
		return QStringLiteral("设备 ID 不存在：") + id;
	return device->describe();
}

QString SmartHomeController::describeRoom(const QString& name) const
{
	return m_home->describeRoom(name);
}

QString SmartHomeController::describeHome() const
{
	return m_home->describeHome();
}

QString SmartHomeController::statistics() const
{
	QStringList roomStatistics;
	for (const Room* room : m_home->rooms())
	{
		roomStatistics.append(
			QStringLiteral("%1 %2/%3").arg(room->name()).arg(room->activeDeviceCount()).arg(room->deviceCount())
		);
	}

	int sceneRuns = 0;
	for (const Scene& scene : m_scenes)
		sceneRuns += scene.runCount();

	return QStringLiteral("开启设备数：%1\n各房间：%2\n场景执行次数：%3")
		.arg(m_home->activeDeviceCount())
		.arg(roomStatistics.join(QStringLiteral("，")))
		.arg(sceneRuns);
}
