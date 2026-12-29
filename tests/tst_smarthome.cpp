#include <QFile>
#include <QFileInfo>
#include <QDir>
#include <QRegularExpression>
#include <QSignalSpy>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QTest>
#include <QVariantList>
#include <QVariantMap>

#include "controllers/SmartHomeController.h"

namespace
{
	QVariantMap findRoom(const SmartHomeController& controller, const QString& name)
	{
		for (const QVariant& value : controller.rooms())
		{
			const QVariantMap room = value.toMap();
			if (room.value(QStringLiteral("name")).toString() == name)
				return room;
		}
		return {};
	}

	QVariantMap findDevice(const SmartHomeController& controller, const QString& id)
	{
		for (const QVariant& value : controller.devices())
		{
			const QVariantMap device = value.toMap();
			if (device.value(QStringLiteral("id")).toString() == id)
				return device;
		}
		return {};
	}

	QVariantMap findScene(const SmartHomeController& controller, const QString& name)
	{
		for (const QVariant& value : controller.scenes())
		{
			const QVariantMap scene = value.toMap();
			if (scene.value(QStringLiteral("name")).toString() == name)
				return scene;
		}
		return {};
	}

	QVariantMap findProperty(const QVariantMap& device, const QString& key)
	{
		for (const QVariant& value : device.value(QStringLiteral("props")).toList())
		{
			const QVariantMap property = value.toMap();
			if (property.value(QStringLiteral("key")).toString() == key)
				return property;
		}
		return {};
	}

	QByteArray readFile(const QString& path)
	{
		QFile file(path);
		if (!file.open(QIODevice::ReadOnly))
			return {};
		return file.readAll();
	}

	bool writeFile(const QString& path, const QByteArray& bytes)
	{
		QFile file(path);
		if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate))
			return false;
		return file.write(bytes) == bytes.size();
	}
}

class TestSmartHomeController : public QObject
{
	Q_OBJECT

private slots:
	void initialState();
	void roomManagement();
	void deviceManagement();
	void powerControls();
	void scenes();
	void saveLoadAndValidation();
	void logsAndSignals();
	void doorLockAndRemoveDevice();
	void ceilingFanDevice();
	void smartTvDevice();
	void airPurifierDevice();
};

void TestSmartHomeController::initialState()
{
	SmartHomeController controller;

	QCOMPARE(static_cast<int>(controller.rooms().size()), 8);
	QCOMPARE(static_cast<int>(controller.devices().size()), 14);
	QCOMPARE(static_cast<int>(controller.scenes().size()), 4);
	QCOMPARE(static_cast<int>(controller.types().size()), 8);
	QVERIFY(controller.logs().isEmpty());

	const QVariantMap livingRoom = findRoom(controller, QStringLiteral("客厅"));
	QCOMPARE(static_cast<int>(livingRoom.value(QStringLiteral("devices")).toList().size()), 5);
	QVERIFY(controller.roomLit(QStringLiteral("客厅")));
	QVERIFY(controller.roomLit(QStringLiteral("主卧")));

	int litLights = 0;
	for (const QVariant& value : controller.devices())
	{
		const QVariantMap device = value.toMap();
		const QString type = device.value(QStringLiteral("type")).toString();
		if (type == QStringLiteral("Light"))
		{
			QVERIFY(device.value(QStringLiteral("on")).toBool());
			++litLights;
		}
		else if (type == QStringLiteral("DoorLock"))
		{
			QVERIFY(device.value(QStringLiteral("on")).toBool());
		}
		else
		{
			QVERIFY(!device.value(QStringLiteral("on")).toBool());
		}
	}
	QCOMPARE(litLights, 8);

	const QVariantMap light = findDevice(controller, QStringLiteral("L1"));
	QCOMPARE(findProperty(light, QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 80);
	QCOMPARE(findProperty(light, QStringLiteral("colorTemp")).value(QStringLiteral("value")).toInt(), 4000);

	const QVariantMap airConditioner = findDevice(controller, QStringLiteral("A1"));
	QCOMPARE(findProperty(airConditioner, QStringLiteral("temp")).value(QStringLiteral("value")).toInt(), 26);
	QCOMPARE(findProperty(airConditioner, QStringLiteral("mode")).value(QStringLiteral("value")).toString(), QStringLiteral("制冷"));
	QCOMPARE(findProperty(airConditioner, QStringLiteral("mode")).value(QStringLiteral("options")).toList().size(), 4);

	const QVariantMap curtain = findDevice(controller, QStringLiteral("C1"));
	QCOMPARE(findProperty(curtain, QStringLiteral("open")).value(QStringLiteral("value")).toInt(), 60);

	const QVariantMap sensor = findDevice(controller, QStringLiteral("S1"));
	QVERIFY(findProperty(sensor, QStringLiteral("reading")).value(QStringLiteral("readOnly")).toBool());
	QCOMPARE(findProperty(sensor, QStringLiteral("reading")).value(QStringLiteral("value")).toDouble(), 24.5);
	QCOMPARE(findProperty(sensor, QStringLiteral("sensorType")).value(QStringLiteral("value")).toString(), QStringLiteral("温度"));
	QVERIFY(controller.describe(QStringLiteral("L1")).contains(QStringLiteral("开启")));
	QVERIFY(controller.describe(QStringLiteral("L1")).contains(QStringLiteral("亮度 80")));
	QVERIFY(controller.describe(QStringLiteral("S1")).contains(QStringLiteral("类型 温度")));
	QVERIFY(controller.describe(QStringLiteral("S1")).contains(QStringLiteral("读数 24.5")));
	QVERIFY(controller.describe(QStringLiteral("missing")).contains(QStringLiteral("不存在")));
	QVERIFY(controller.describeRoom(QStringLiteral("客厅")).startsWith(QStringLiteral("【客厅】")));
	QVERIFY(controller.describeHome().contains(QStringLiteral("【阳台】")));
	QVERIFY(controller.statistics().contains(QStringLiteral("开启设备数：9")));
	QVERIFY(controller.statistics().contains(QStringLiteral("场景执行次数：0")));

	QCOMPARE(static_cast<int>(findScene(controller, QStringLiteral("回家")).value(QStringLiteral("actions")).toList().size()), 3);
	QCOMPARE(static_cast<int>(findScene(controller, QStringLiteral("离家")).value(QStringLiteral("actions")).toList().size()), 9);
	QCOMPARE(static_cast<int>(findScene(controller, QStringLiteral("睡眠")).value(QStringLiteral("actions")).toList().size()), 3);
	QCOMPARE(static_cast<int>(findScene(controller, QStringLiteral("观影")).value(QStringLiteral("actions")).toList().size()), 2);
	QVERIFY(controller.logFilePath().endsWith(QStringLiteral("operations.log")));
}

void TestSmartHomeController::roomManagement()
{
	SmartHomeController controller;
	QSignalSpy stateSpy(&controller, &SmartHomeController::stateChanged);
	QSignalSpy logsSpy(&controller, &SmartHomeController::logsChanged);

	QCOMPARE(controller.addRoom(QStringLiteral("书房")), QString());
	QCOMPARE(stateSpy.count(), 1);
	QCOMPARE(logsSpy.count(), 1);
	QVERIFY(!findRoom(controller, QStringLiteral("书房")).isEmpty());
	QVERIFY(findRoom(controller, QStringLiteral("书房")).value(QStringLiteral("devices")).toList().isEmpty());
	QVERIFY(controller.logs().first().toString().endsWith(QStringLiteral("添加房间 书房")));

	QCOMPARE(controller.addRoom(QStringLiteral("书房")), QStringLiteral("房间名为空或已存在"));
	QCOMPARE(controller.addRoom(QStringLiteral("   ")), QStringLiteral("房间名为空或已存在"));
	QCOMPARE(stateSpy.count(), 1);
	QCOMPARE(logsSpy.count(), 3);
	QVERIFY(controller.logs().first().toString().contains(QStringLiteral("错误：房间名为空或已存在")));

	QCOMPARE(controller.removeRoom(QStringLiteral("书房")), QString());
	QVERIFY(findRoom(controller, QStringLiteral("书房")).isEmpty());
	QCOMPARE(static_cast<int>(controller.rooms().size()), 8);
	QCOMPARE(controller.removeRoom(QStringLiteral("书房")), QStringLiteral("房间不存在：书房"));
	QVERIFY(controller.logs().first().toString().contains(QStringLiteral("错误：房间不存在：书房")));
}

void TestSmartHomeController::deviceManagement()
{
	SmartHomeController controller;

	QCOMPARE(controller.addDevice(QStringLiteral("不存在"), QStringLiteral("Light"), QStringLiteral("X"), QStringLiteral("x")),
		QStringLiteral("房间或类型无效"));
	QCOMPARE(controller.addDevice(QStringLiteral("客厅"), QStringLiteral("Unknown"), QStringLiteral("X"), QStringLiteral("x")),
		QStringLiteral("房间或类型无效"));
	QCOMPARE(controller.addDevice(QStringLiteral("客厅"), QStringLiteral("Light"), QString(), QString()),
		QStringLiteral("ID 和名称不能为空"));
	QCOMPARE(controller.addDevice(QStringLiteral("客厅"), QStringLiteral("Light"), QStringLiteral("L1"), QStringLiteral("重名")),
		QStringLiteral("设备 ID 冲突：L1"));

	QCOMPARE(controller.addDevice(QStringLiteral("客厅"), QStringLiteral("Light"), QStringLiteral("L9"), QStringLiteral("落地灯")), QString());
	QCOMPARE(static_cast<int>(controller.devices().size()), 15);
	QVariantMap added = findDevice(controller, QStringLiteral("L9"));
	QCOMPARE(added.value(QStringLiteral("room")).toString(), QStringLiteral("客厅"));
	QCOMPARE(added.value(QStringLiteral("type")).toString(), QStringLiteral("Light"));
	QVERIFY(!added.value(QStringLiteral("on")).toBool());
	QCOMPARE(findProperty(added, QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 80);

	QCOMPARE(controller.setPower(QStringLiteral("L9"), true), QString());
	QVERIFY(findDevice(controller, QStringLiteral("L9")).value(QStringLiteral("on")).toBool());
	QCOMPARE(controller.setPower(QStringLiteral("NOPE"), true), QStringLiteral("设备 ID 不存在：NOPE"));

	QCOMPARE(controller.setValue(QStringLiteral("L9"), QStringLiteral("brightness"), 55), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("L9")), QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 55);
	QCOMPARE(controller.setValue(QStringLiteral("L9"), QStringLiteral("brightness"), 101), QStringLiteral("亮度 应在 0 到 100"));
	QCOMPARE(controller.setValue(QStringLiteral("L9"), QStringLiteral("colorTemp"), 2000), QStringLiteral("色温 应在 2700 到 6500"));
	QCOMPARE(controller.setValue(QStringLiteral("L9"), QStringLiteral("colorTemp"), QStringLiteral("5000")), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("L9")), QStringLiteral("colorTemp")).value(QStringLiteral("value")).toInt(), 5000);
	QCOMPARE(controller.setValue(QStringLiteral("L9"), QStringLiteral("on"), QStringLiteral("错")), QStringLiteral("开关只能填 开 或 关"));
	QCOMPARE(controller.setValue(QStringLiteral("L9"), QStringLiteral("mode"), QStringLiteral("制冷")), QStringLiteral("该属性不可设置"));
	QCOMPARE(controller.setValue(QStringLiteral("missing"), QStringLiteral("brightness"), 10), QStringLiteral("设备 ID 不存在：missing"));

	QCOMPARE(controller.setValue(QStringLiteral("A1"), QStringLiteral("temp"), QStringLiteral("abc")), QStringLiteral("目标温度 应在 16 到 30"));
	QCOMPARE(controller.setValue(QStringLiteral("A1"), QStringLiteral("temp"), QStringLiteral("27")), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("A1")), QStringLiteral("temp")).value(QStringLiteral("value")).toInt(), 27);
	QCOMPARE(controller.setValue(QStringLiteral("A1"), QStringLiteral("mode"), QStringLiteral("制热")), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("A1")), QStringLiteral("mode")).value(QStringLiteral("value")).toString(), QStringLiteral("制热"));
	QCOMPARE(controller.setValue(QStringLiteral("A1"), QStringLiteral("mode"), QStringLiteral("雪花")), QStringLiteral("可选值：制冷/制热/除湿/送风"));

	QCOMPARE(controller.setValue(QStringLiteral("C1"), QStringLiteral("open"), 0), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("C1")), QStringLiteral("open")).value(QStringLiteral("value")).toInt(), 0);
	QCOMPARE(controller.setValue(QStringLiteral("C1"), QStringLiteral("open"), 101), QStringLiteral("开合度 应在 0 到 100"));
	QCOMPARE(controller.setValue(QStringLiteral("S1"), QStringLiteral("reading"), 30), QStringLiteral("该属性不可设置"));
	QCOMPARE(controller.setValue(QStringLiteral("S1"), QStringLiteral("sensorType"), QStringLiteral("湿度")), QStringLiteral("该属性不可设置"));
	QVERIFY(controller.describe(QStringLiteral("S1")).contains(QStringLiteral("读数 24.5")));

	QCOMPARE(controller.setPower(QStringLiteral("L9"), false), QString());
	QVERIFY(!findDevice(controller, QStringLiteral("L9")).value(QStringLiteral("on")).toBool());
}

void TestSmartHomeController::powerControls()
{
	SmartHomeController controller;

	QCOMPARE(controller.setRoomPower(QStringLiteral("不存在"), false), QStringLiteral("房间不存在：不存在"));
	QCOMPARE(controller.setRoomPower(QStringLiteral("客厅"), false), QString());
	for (const QVariant& value : findRoom(controller, QStringLiteral("客厅")).value(QStringLiteral("devices")).toList())
		QVERIFY(!value.toMap().value(QStringLiteral("on")).toBool());
	QVERIFY(!controller.roomLit(QStringLiteral("客厅")));
	QVERIFY(controller.roomLit(QStringLiteral("主卧")));

	QCOMPARE(controller.setRoomPower(QStringLiteral("客厅"), true), QString());
	for (const QVariant& value : findRoom(controller, QStringLiteral("客厅")).value(QStringLiteral("devices")).toList())
		QVERIFY(value.toMap().value(QStringLiteral("on")).toBool());

	QCOMPARE(controller.toggleRoomLight(QString()), QStringLiteral("请先选择房间"));
	QCOMPARE(controller.toggleRoomLight(QStringLiteral("不存在")), QStringLiteral("房间不存在：不存在"));
	QCOMPARE(controller.toggleRoomLight(QStringLiteral("客厅")), QString());
	QVERIFY(!controller.roomLit(QStringLiteral("客厅")));
	for (const QVariant& value : findRoom(controller, QStringLiteral("客厅")).value(QStringLiteral("devices")).toList())
	{
		const QVariantMap device = value.toMap();
		if (device.value(QStringLiteral("type")).toString() == QStringLiteral("Light"))
			QVERIFY(!device.value(QStringLiteral("on")).toBool());
		else
			QVERIFY(device.value(QStringLiteral("on")).toBool());
	}
	QCOMPARE(controller.toggleRoomLight(QStringLiteral("客厅")), QString());
	QVERIFY(controller.roomLit(QStringLiteral("客厅")));

	QCOMPARE(controller.setAllPower(false), QString());
	for (const QVariant& value : controller.devices())
		QVERIFY(!value.toMap().value(QStringLiteral("on")).toBool());
	QVERIFY(controller.statistics().contains(QStringLiteral("开启设备数：0")));

	QCOMPARE(controller.setAllPower(true), QString());
	for (const QVariant& value : controller.devices())
		QVERIFY(value.toMap().value(QStringLiteral("on")).toBool());
	QVERIFY(controller.statistics().contains(QStringLiteral("开启设备数：14")));
	QVERIFY(controller.statistics().contains(QStringLiteral("客厅 5/5")));
	QVERIFY(controller.logs().first().toString().endsWith(QStringLiteral("全屋开启")));
}

void TestSmartHomeController::scenes()
{
	SmartHomeController controller;

	QCOMPARE(controller.addScene(QStringLiteral("阅读")), QString());
	QCOMPARE(controller.addScene(QStringLiteral("阅读")), QStringLiteral("场景名为空或已存在"));
	QCOMPARE(controller.addScene(QStringLiteral("   ")), QStringLiteral("场景名为空或已存在"));
	QCOMPARE(controller.addAction(QStringLiteral("不存在"), QStringLiteral("L1"), QStringLiteral("on"), QStringLiteral("开")),
		QStringLiteral("场景不存在"));
	QCOMPARE(controller.addAction(QStringLiteral("阅读"), QStringLiteral("X"), QStringLiteral("on"), QStringLiteral("开")),
		QStringLiteral("设备 ID 不存在：X"));
	QCOMPARE(controller.addAction(QStringLiteral("阅读"), QStringLiteral("L1"), QStringLiteral("brightness"), 999),
		QStringLiteral("亮度 应在 0 到 100"));
	QCOMPARE(controller.addAction(QStringLiteral("阅读"), QStringLiteral("S1"), QStringLiteral("reading"), 30),
		QStringLiteral("该属性不可设置"));
	QCOMPARE(controller.addAction(QStringLiteral("阅读"), QStringLiteral("L1"), QStringLiteral("brightness"), QStringLiteral("30")), QString());
	QCOMPARE(controller.addAction(QStringLiteral("阅读"), QStringLiteral("C1"), QStringLiteral("open"), QStringLiteral("80")), QString());
	QCOMPARE(controller.addAction(QStringLiteral("阅读"), QStringLiteral("L1"), QStringLiteral("on"), true), QString());
	QCOMPARE(static_cast<int>(findScene(controller, QStringLiteral("阅读")).value(QStringLiteral("actions")).toList().size()), 3);

	QCOMPARE(controller.setSceneEnabled(QStringLiteral("未知"), false), QStringLiteral("场景不存在：未知"));
	QCOMPARE(controller.setSceneEnabled(QStringLiteral("阅读"), false), QString());
	QVERIFY(!findScene(controller, QStringLiteral("阅读")).value(QStringLiteral("enabled")).toBool());
	QCOMPARE(controller.runScene(QStringLiteral("阅读")), QStringLiteral("场景不存在或已禁用"));
	QCOMPARE(findScene(controller, QStringLiteral("阅读")).value(QStringLiteral("runs")).toInt(), 0);
	QVERIFY(findDevice(controller, QStringLiteral("L1")).value(QStringLiteral("on")).toBool());
	QCOMPARE(controller.setSceneEnabled(QStringLiteral("阅读"), true), QString());

	// L1 is already on, so the first action is valid but does not change power.
	// The restore power is checked after switching it off first.
	QCOMPARE(controller.setValue(QStringLiteral("L1"), QStringLiteral("brightness"), 90), QString());
	QCOMPARE(controller.setValue(QStringLiteral("C1"), QStringLiteral("open"), 20), QString());
	QCOMPARE(controller.setPower(QStringLiteral("L1"), false), QString());
	QCOMPARE(controller.runScene(QStringLiteral("阅读")), QString());
	const QVariantMap light = findDevice(controller, QStringLiteral("L1"));
	QVERIFY(light.value(QStringLiteral("on")).toBool());
	QCOMPARE(findProperty(light, QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 30);
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("C1")), QStringLiteral("open")).value(QStringLiteral("value")).toInt(), 80);
	QCOMPARE(findScene(controller, QStringLiteral("阅读")).value(QStringLiteral("runs")).toInt(), 1);
	QCOMPARE(controller.runScene(QStringLiteral("阅读")), QString());
	QCOMPARE(findScene(controller, QStringLiteral("阅读")).value(QStringLiteral("runs")).toInt(), 2);
	QVERIFY(controller.logs().first().toString().endsWith(QStringLiteral("执行场景 阅读")));

	QCOMPARE(controller.runScene(QStringLiteral("观影")), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("L1")), QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 20);
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("C1")), QStringLiteral("open")).value(QStringLiteral("value")).toInt(), 0);
	QCOMPARE(findScene(controller, QStringLiteral("观影")).value(QStringLiteral("runs")).toInt(), 1);
	QVERIFY(controller.statistics().contains(QStringLiteral("场景执行次数：3")));

	// Removing a device referenced by a custom scene models a broken scene:
	// other actions still run, the failure is logged and the run is counted.
	QCOMPARE(controller.addAction(QStringLiteral("阅读"), QStringLiteral("L7"), QStringLiteral("on"), QStringLiteral("关")), QString());
	QCOMPARE(controller.removeRoom(QStringLiteral("卫生间")), QString());
	const QString partialError = controller.runScene(QStringLiteral("阅读"));
	QCOMPARE(partialError, QStringLiteral("设备 ID 不存在：L7"));
	QCOMPARE(findScene(controller, QStringLiteral("阅读")).value(QStringLiteral("runs")).toInt(), 3);
	QVERIFY(controller.logs().first().toString().endsWith(QStringLiteral("执行场景 阅读")));
	QStringList logLines;
	for (const QVariant& value : controller.logs())
		logLines.append(value.toString());
	QVERIFY(logLines.join(QStringLiteral("\n")).contains(QStringLiteral("错误：场景 阅读 动作失败：L7 on = 关")));
}

void TestSmartHomeController::saveLoadAndValidation()
{
	SmartHomeController controller;
	QTemporaryDir directory(QDir::current().filePath(QStringLiteral("tst_smarthome-XXXXXX")));
	QVERIFY(directory.isValid());
	const QString path = directory.filePath(QStringLiteral("smarthome.txt"));

	QCOMPARE(controller.save(path), QString());
	QVERIFY(QFile::exists(path));
	const QByteArray saved = readFile(path);
	QVERIFY(saved.contains("SmartHomeHouse"));
	QVERIFY(saved.contains("\"id\": \"L1\""));
	QVERIFY(saved.contains("\"brightness\": 80"));
	QCOMPARE(controller.save(QString()), QStringLiteral("保存路径不能为空"));
	QVERIFY(controller.load(directory.filePath(QStringLiteral("missing.txt"))).startsWith(QStringLiteral("文件不存在：")));

	// Change the live model, then load the earlier snapshot; every collection
	// and device property must come back from the file.
	QCOMPARE(controller.addRoom(QStringLiteral("书房")), QString());
	QCOMPARE(controller.setValue(QStringLiteral("L1"), QStringLiteral("brightness"), 33), QString());
	QCOMPARE(controller.setValue(QStringLiteral("A1"), QStringLiteral("mode"), QStringLiteral("送风")), QString());
	QCOMPARE(controller.setPower(QStringLiteral("L2"), false), QString());
	QCOMPARE(controller.setSceneEnabled(QStringLiteral("观影"), false), QString());
	QCOMPARE(controller.load(path), QString());
	QVERIFY(findRoom(controller, QStringLiteral("书房")).isEmpty());
	QCOMPARE(static_cast<int>(controller.rooms().size()), 8);
	QCOMPARE(static_cast<int>(controller.devices().size()), 14);
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("L1")), QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 80);
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("A1")), QStringLiteral("mode")).value(QStringLiteral("value")).toString(), QStringLiteral("制冷"));
	QVERIFY(findDevice(controller, QStringLiteral("L2")).value(QStringLiteral("on")).toBool());
	QVERIFY(findScene(controller, QStringLiteral("观影")).value(QStringLiteral("enabled")).toBool());
	QVERIFY(controller.logs().first().toString().endsWith(QStringLiteral("加载 ") + path));

	// Malformed or conflicting files must not partially replace the model.
	QCOMPARE(controller.setValue(QStringLiteral("L1"), QStringLiteral("brightness"), 42), QString());
	const QString badPath = directory.filePath(QStringLiteral("bad.txt"));
	QVERIFY(writeFile(badPath, "{ this is not json"));
	const QString badError = controller.load(badPath);
	QVERIFY2(badError.startsWith(QStringLiteral("文件格式错误：")), qPrintable(badError));
	QCOMPARE(static_cast<int>(controller.rooms().size()), 8);
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("L1")), QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 42);

	QVERIFY(saved.contains("\"id\": \"L2\""));
	QByteArray duplicate = saved;
	duplicate.replace("\"id\": \"L2\"", "\"id\": \"L1\"");
	const QString duplicatePath = directory.filePath(QStringLiteral("duplicate.txt"));
	QVERIFY(writeFile(duplicatePath, duplicate));
	const QString duplicateError = controller.load(duplicatePath);
	QVERIFY2(duplicateError.contains(QStringLiteral("设备 ID 冲突：L1")), qPrintable(duplicateError));
	QCOMPARE(static_cast<int>(controller.devices().size()), 14);
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("L1")), QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 42);

	QByteArray outOfRange = saved;
	QVERIFY(outOfRange.contains("\"brightness\": 80"));
	outOfRange.replace("\"brightness\": 80", "\"brightness\": 999");
	const QString rangePath = directory.filePath(QStringLiteral("range.txt"));
	QVERIFY(writeFile(rangePath, outOfRange));
	QCOMPARE(controller.load(rangePath), QStringLiteral("加载失败：L1 亮度 应在 0 到 100"));

	QByteArray missingReference = saved;
	QVERIFY(missingReference.contains("\"device\": \"L1\""));
	missingReference.replace("\"device\": \"L1\"", "\"device\": \"L99\"");
	const QString missingReferencePath = directory.filePath(QStringLiteral("missing-device.txt"));
	QVERIFY(writeFile(missingReferencePath, missingReference));
	QCOMPARE(controller.load(missingReferencePath), QString());
	QCOMPARE(static_cast<int>(controller.devices().size()), 14);
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("L1")), QStringLiteral("brightness")).value(QStringLiteral("value")).toInt(), 80);
	QCOMPARE(controller.runScene(QStringLiteral("回家")), QStringLiteral("设备 ID 不存在：L99"));
}

void TestSmartHomeController::logsAndSignals()
{
	SmartHomeController controller;
	QSignalSpy stateSpy(&controller, &SmartHomeController::stateChanged);
	QSignalSpy logsSpy(&controller, &SmartHomeController::logsChanged);

	QVERIFY(controller.logs().isEmpty());
	QCOMPARE(controller.addRoom(QStringLiteral("书房")), QString());
	QCOMPARE(controller.logs().size(), 1);
	QCOMPARE(stateSpy.count(), 1);
	QCOMPARE(logsSpy.count(), 1);
	const QString newest = controller.logs().first().toString();
	QVERIFY(newest.endsWith(QStringLiteral("添加房间 书房")));
	QVERIFY(newest.contains(QRegularExpression(QStringLiteral("^\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2}  "))));

	QCOMPARE(controller.setPower(QStringLiteral("NOPE"), true), QStringLiteral("设备 ID 不存在：NOPE"));
	QCOMPARE(controller.logs().size(), 2);
	QCOMPARE(stateSpy.count(), 1);
	QCOMPARE(logsSpy.count(), 2);
	QVERIFY(controller.logs().first().toString().contains(QStringLiteral("错误：设备 ID 不存在：NOPE")));

	const QString logPath = controller.logFilePath();
	QVERIFY(!logPath.isEmpty());
	QVERIFY(QFileInfo::exists(logPath));
	const QByteArray onDisk = readFile(logPath);
	QVERIFY(onDisk.contains("添加房间 书房"));
	QVERIFY(onDisk.contains("错误：设备 ID 不存在：NOPE"));
}

void TestSmartHomeController::doorLockAndRemoveDevice()
{
	SmartHomeController controller;
	const QVariantMap lock = findDevice(controller, QStringLiteral("D1"));
	QVERIFY(!lock.isEmpty());
	QCOMPARE(lock.value(QStringLiteral("type")).toString(), QStringLiteral("DoorLock"));
	QCOMPARE(findProperty(lock, QStringLiteral("locked")).value(QStringLiteral("value")).toString(), QStringLiteral("已上锁"));
	QCOMPARE(findProperty(lock, QStringLiteral("armed")).value(QStringLiteral("value")).toString(), QStringLiteral("布防"));

	// Turning all power off must not unlock the front door.
	QCOMPARE(controller.setAllPower(false), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("D1")), QStringLiteral("locked")).value(QStringLiteral("value")).toString(),
		QStringLiteral("已上锁"));

	QCOMPARE(controller.setValue(QStringLiteral("D1"), QStringLiteral("locked"), QStringLiteral("已解锁")), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("D1")), QStringLiteral("locked")).value(QStringLiteral("value")).toString(),
		QStringLiteral("已解锁"));
	QCOMPARE(controller.setValue(QStringLiteral("D1"), QStringLiteral("armed"), QStringLiteral("撤防")), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("D1")), QStringLiteral("armed")).value(QStringLiteral("value")).toString(),
		QStringLiteral("撤防"));
	QCOMPARE(controller.setValue(QStringLiteral("D1"), QStringLiteral("locked"), QStringLiteral("随便")),
		QStringLiteral("可选值：已上锁/已解锁"));

	// Persistence round-trip for DoorLock.
	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString cfgPath = tempDir.filePath(QStringLiteral("lock.json"));
	QCOMPARE(controller.save(cfgPath), QString());
	QCOMPARE(controller.setValue(QStringLiteral("D1"), QStringLiteral("locked"), QStringLiteral("已上锁")), QString());
	QCOMPARE(controller.load(cfgPath), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("D1")), QStringLiteral("locked")).value(QStringLiteral("value")).toString(),
		QStringLiteral("已解锁"));

	// removeDevice validation and success.
	QCOMPARE(controller.removeDevice(QStringLiteral("  ")), QStringLiteral("设备 ID 不能为空"));
	QCOMPARE(controller.removeDevice(QStringLiteral("NOPE")), QStringLiteral("设备 ID 不存在：NOPE"));
	const int beforeCount = static_cast<int>(controller.devices().size());
	QCOMPARE(controller.removeDevice(QStringLiteral("D1")), QString());
	QCOMPARE(static_cast<int>(controller.devices().size()), beforeCount - 1);
	QVERIFY(findDevice(controller, QStringLiteral("D1")).isEmpty());

	// Add a new DoorLock using lowercase alias.
	QCOMPARE(controller.addDevice(QStringLiteral("客厅"), QStringLiteral("lock"), QStringLiteral("D2"), QStringLiteral("阳台门锁")), QString());
	QCOMPARE(findDevice(controller, QStringLiteral("D2")).value(QStringLiteral("type")).toString(), QStringLiteral("DoorLock"));
}

void TestSmartHomeController::ceilingFanDevice()
{
	SmartHomeController controller;
	QCOMPARE(controller.addDevice(QStringLiteral("客厅"), QStringLiteral("fan"), QStringLiteral("F1"), QStringLiteral("客厅吊扇")), QString());
	QVariantMap fan = findDevice(controller, QStringLiteral("F1"));
	QVERIFY(!fan.isEmpty());
	QCOMPARE(fan.value(QStringLiteral("type")).toString(), QStringLiteral("CeilingFan"));
	QCOMPARE(fan.value(QStringLiteral("mounting")).toString(), QStringLiteral("ceiling"));
	QCOMPARE(findProperty(fan, QStringLiteral("speed")).value(QStringLiteral("value")).toInt(), 2);

	QCOMPARE(controller.setPower(QStringLiteral("F1"), true), QString());
	QCOMPARE(controller.setValue(QStringLiteral("F1"), QStringLiteral("speed"), 3), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("F1")), QStringLiteral("speed")).value(QStringLiteral("value")).toInt(), 3);
	QCOMPARE(controller.setValue(QStringLiteral("F1"), QStringLiteral("speed"), 4), QStringLiteral("风速档位 应在 1 到 3"));
	QCOMPARE(controller.setValue(QStringLiteral("F1"), QStringLiteral("speed"), 0), QStringLiteral("风速档位 应在 1 到 3"));
	QVERIFY(controller.describe(QStringLiteral("F1")).contains(QStringLiteral("3 档")));

	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString cfgPath = tempDir.filePath(QStringLiteral("fan.json"));
	QCOMPARE(controller.save(cfgPath), QString());
	QCOMPARE(controller.setValue(QStringLiteral("F1"), QStringLiteral("speed"), 1), QString());
	QCOMPARE(controller.load(cfgPath), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("F1")), QStringLiteral("speed")).value(QStringLiteral("value")).toInt(), 3);
}

void TestSmartHomeController::smartTvDevice()
{
	SmartHomeController controller;
	QCOMPARE(controller.addDevice(QStringLiteral("客厅"), QStringLiteral("tv"), QStringLiteral("TV1"), QStringLiteral("客厅电视")), QString());
	QVariantMap tv = findDevice(controller, QStringLiteral("TV1"));
	QVERIFY(!tv.isEmpty());
	QCOMPARE(tv.value(QStringLiteral("type")).toString(), QStringLiteral("SmartTV"));
	QCOMPARE(tv.value(QStringLiteral("mounting")).toString(), QStringLiteral("wall"));
	QCOMPARE(findProperty(tv, QStringLiteral("volume")).value(QStringLiteral("value")).toInt(), 40);
	QCOMPARE(findProperty(tv, QStringLiteral("source")).value(QStringLiteral("value")).toString(), QStringLiteral("HDMI1"));

	QCOMPARE(controller.setPower(QStringLiteral("TV1"), true), QString());
	QCOMPARE(controller.setValue(QStringLiteral("TV1"), QStringLiteral("volume"), 75), QString());
	QCOMPARE(controller.setValue(QStringLiteral("TV1"), QStringLiteral("volume"), 101), QStringLiteral("音量 应在 0 到 100"));
	QCOMPARE(controller.setValue(QStringLiteral("TV1"), QStringLiteral("source"), QStringLiteral("投屏")), QString());
	QCOMPARE(controller.setValue(QStringLiteral("TV1"), QStringLiteral("source"), QStringLiteral("VGA")), QStringLiteral("可选值：HDMI1/HDMI2/TV/投屏"));
	QVERIFY(controller.describe(QStringLiteral("TV1")).contains(QStringLiteral("投屏")));

	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString cfgPath = tempDir.filePath(QStringLiteral("tv.json"));
	QCOMPARE(controller.save(cfgPath), QString());
	QCOMPARE(controller.setValue(QStringLiteral("TV1"), QStringLiteral("source"), QStringLiteral("TV")), QString());
	QCOMPARE(controller.load(cfgPath), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("TV1")), QStringLiteral("source")).value(QStringLiteral("value")).toString(), QStringLiteral("投屏"));
}

void TestSmartHomeController::airPurifierDevice()
{
	SmartHomeController controller;
	QCOMPARE(controller.addDevice(QStringLiteral("客厅"), QStringLiteral("purifier"), QStringLiteral("AP1"), QStringLiteral("空气净化器")), QString());
	QVariantMap ap = findDevice(controller, QStringLiteral("AP1"));
	QVERIFY(!ap.isEmpty());
	QCOMPARE(ap.value(QStringLiteral("type")).toString(), QStringLiteral("AirPurifier"));
	QCOMPARE(ap.value(QStringLiteral("mounting")).toString(), QStringLiteral("floor"));
	QCOMPARE(findProperty(ap, QStringLiteral("pm25")).value(QStringLiteral("value")).toInt(), 42);

	QCOMPARE(controller.setPower(QStringLiteral("AP1"), true), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("AP1")), QStringLiteral("pm25")).value(QStringLiteral("value")).toInt(), 14);
	QCOMPARE(controller.setValue(QStringLiteral("AP1"), QStringLiteral("mode"), QStringLiteral("强力")), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("AP1")), QStringLiteral("pm25")).value(QStringLiteral("value")).toInt(), 6);
	QCOMPARE(controller.setValue(QStringLiteral("AP1"), QStringLiteral("mode"), QStringLiteral("狂暴")), QStringLiteral("可选值：自动/睡眠/强力"));
	QCOMPARE(controller.setValue(QStringLiteral("AP1"), QStringLiteral("pm25"), 1), QStringLiteral("该属性不可设置"));
	QVERIFY(controller.describe(QStringLiteral("AP1")).contains(QStringLiteral("强力")));

	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString cfgPath = tempDir.filePath(QStringLiteral("ap.json"));
	QCOMPARE(controller.save(cfgPath), QString());
	QCOMPARE(controller.setValue(QStringLiteral("AP1"), QStringLiteral("mode"), QStringLiteral("睡眠")), QString());
	QCOMPARE(controller.load(cfgPath), QString());
	QCOMPARE(findProperty(findDevice(controller, QStringLiteral("AP1")), QStringLiteral("mode")).value(QStringLiteral("value")).toString(), QStringLiteral("强力"));
}

QTEST_GUILESS_MAIN(TestSmartHomeController)
#include "tst_smarthome.moc"
