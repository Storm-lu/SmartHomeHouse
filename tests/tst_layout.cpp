#include <QFile>
#include <QTemporaryDir>
#include <QTest>

#include "controllers/HouseEditorController.h"
#include "controllers/HouseLibraryController.h"
#include "controllers/SmartHomeController.h"
#include "core/devices/base/Device.h"
#include "core/home/Home.h"
#include "core/layout/DevicePlacementItem.h"
#include "core/layout/HouseDocument.h"
#include "core/layout/LayoutItemFactory.h"
#include "core/layout/LayoutValidator.h"
#include "core/layout/OpeningItem.h"
#include "core/layout/RoomItem.h"
#include "core/layout/WallItem.h"
#include "core/layout/commands/CommandHistory.h"
#include "core/layout/commands/LayoutCommand.h"
#include "infrastructure/persistence/HouseStorage.h"

namespace
{
	bool writeBytes(const QString& path, const QByteArray& bytes)
	{
		QFile file(path);
		if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate))
			return false;
		return file.write(bytes) == bytes.size();
	}

	std::unique_ptr<HouseDocument> buildSampleHouse()
	{
		auto doc = std::make_unique<HouseDocument>(QStringLiteral("house-1"), QStringLiteral("我的两居室"));
		auto living = std::make_unique<RoomItem>(
			QStringLiteral("r1"), QStringLiteral("客厅"), QStringLiteral("living"), 0.0, 0.0, 5.0, 4.0
		);
		auto walls1 = doc->createNonOverlappingWallsForRoom(*living);
		doc->addItem(std::move(living));
		for (auto& w : walls1)
			doc->addItem(std::move(w));

		auto bedroom = std::make_unique<RoomItem>(
			QStringLiteral("r2"), QStringLiteral("卧室"), QStringLiteral("bedroom"), 5.0, 0.0, 4.0, 4.0
		);
		auto walls2 = doc->createNonOverlappingWallsForRoom(*bedroom);
		doc->addItem(std::move(bedroom));
		for (auto& w : walls2)
			doc->addItem(std::move(w));

		// Attach a door on the first horizontal wall and a window on another.
		const WallItem* firstWall = doc->walls().first();
		doc->addItem(std::make_unique<OpeningItem>(
			QStringLiteral("o1"), QStringLiteral("door"), firstWall->id(), 1.2, 0.9, 2.1, 0.0
		));
		doc->addItem(std::make_unique<OpeningItem>(
			QStringLiteral("o2"), QStringLiteral("window"), firstWall->id(), 2.8, 1.5, 1.2, 0.9
		));

		auto light = std::make_unique<DevicePlacementItem>(
			QStringLiteral("L1"), QStringLiteral("Light"), QStringLiteral("客厅主灯"), QStringLiteral("r1"), 2.5, 2.0
		);
		light->setPowered(true);
		light->setPropertyValue(QStringLiteral("brightness"), 65);
		light->setPropertyValue(QStringLiteral("colorTemp"), 3500);
		doc->addItem(std::move(light));

		Scene homeScene(QStringLiteral("回家"));
		homeScene.addAction(QStringLiteral("L1"), QStringLiteral("on"), QStringLiteral("开"));
		doc->setScenes({ homeScene });
		doc->refreshDerivedGeometry();
		return doc;
	}
}

class TestLayout : public QObject
{
	Q_OBJECT

private slots:
	void factoryAndPolymorphism();
	void sharedWallsAndWallSplitting();
	void validationRules();
	void commandHistoryUndoRedo();
	void storageAtomicAndCorruptionProtection();
	void runtimeHomeBridge();
	void libraryAndEditorSwitching();
};

void TestLayout::factoryAndPolymorphism()
{
	QString error;
	auto room = LayoutItemFactory::create(QStringLiteral("room"), QStringLiteral("r_test"), &error);
	QVERIFY(room != nullptr);
	QCOMPARE(room->itemType(), QStringLiteral("room"));
	auto roomCopy = room->clone();
	QVERIFY(roomCopy != nullptr);
	QCOMPARE(roomCopy->id(), QStringLiteral("r_test"));

	auto invalid = LayoutItemFactory::create(QStringLiteral("spaceship"), QString(), &error);
	QVERIFY(invalid == nullptr);
	QVERIFY(!error.isEmpty());
}

void TestLayout::sharedWallsAndWallSplitting()
{
	auto doc = buildSampleHouse();
	// 2 adjacent rooms sharing the vertical divider wall -> 4 + 3 = 7 walls, never 8!
	QCOMPARE(doc->rooms().size(), 2);
	QCOMPARE(doc->walls().size(), 7);

	const WallItem* wall = doc->walls().first();
	const QList<WallSegment3D> segments = doc->splitWallSegments(*wall);
	int doorCount = 0;
	int windowCount = 0;
	int wallCount = 0;
	for (const WallSegment3D& seg : segments)
	{
		if (seg.kind == QStringLiteral("door"))
			++doorCount;
		else if (seg.kind == QStringLiteral("window"))
			++windowCount;
		else if (seg.kind == QStringLiteral("wall"))
			++wallCount;
	}
	QCOMPARE(doorCount, 1);
	QCOMPARE(windowCount, 1);
	// Left wall + middle wall + right wall + door lintel + window sill + window lintel = 6
	QCOMPARE(wallCount, 6);
}

void TestLayout::validationRules()
{
	HouseDocument emptyDoc(QStringLiteral("e1"), QStringLiteral("空房屋"));
	QList<ValidationIssue> issues;
	QVERIFY(!LayoutValidator::canUseHouse(emptyDoc, issues));
	QVERIFY(!issues.isEmpty());

	auto doc = buildSampleHouse();
	QVERIFY2(LayoutValidator::canUseHouse(*doc, issues), qPrintable(issues.isEmpty() ? QString() : issues.first().message));

	// Duplicate room name
	doc->addItem(std::make_unique<RoomItem>(
		QStringLiteral("r3"), QStringLiteral("客厅"), QStringLiteral("living"), 10.0, 0.0, 3.0, 3.0
	));
	QVERIFY(!LayoutValidator::canUseHouse(*doc, issues));
	doc->removeItem(QStringLiteral("r3"));

	// Overlapping opening on same wall
	const QString wallId = doc->walls().first()->id();
	const QString overlapErr = LayoutValidator::checkOpeningPlacement(*doc, wallId, 1.5, 0.9, 2.1, 0.0);
	QVERIFY(!overlapErr.isEmpty());

	// Opening past end of wall
	const QString overflowErr = LayoutValidator::checkOpeningPlacement(*doc, wallId, 4.5, 1.0, 2.1, 0.0);
	QVERIFY(!overflowErr.isEmpty());

	// Device outside any room
	doc->addItem(std::make_unique<DevicePlacementItem>(
		QStringLiteral("L_out"), QStringLiteral("Light"), QStringLiteral("屋外灯"), QString(), 20.0, 20.0
	));
	QVERIFY(!LayoutValidator::canUseHouse(*doc, issues));
}

void TestLayout::commandHistoryUndoRedo()
{
	HouseDocument doc(QStringLiteral("h_cmd"), QStringLiteral("命令测试"));
	CommandHistory history;
	QString error;

	QVERIFY(!history.isDirty());
	QVERIFY(history.pushAndExecute(
		std::make_unique<AddItemCommand>(
			std::make_unique<RoomItem>(QStringLiteral("r1"), QStringLiteral("书房"), QStringLiteral("study"), 0, 0, 3, 3),
			QStringLiteral("添加房间")
		),
		doc,
		error
	));
	QCOMPARE(doc.rooms().size(), 1);
	QVERIFY(history.isDirty());

	// Modify and test merge
	auto moved1 = std::make_unique<RoomItem>(QStringLiteral("r1"), QStringLiteral("书房"), QStringLiteral("study"), 1, 0, 3, 3);
	auto moved2 = std::make_unique<RoomItem>(QStringLiteral("r1"), QStringLiteral("书房"), QStringLiteral("study"), 2, 0, 3, 3);
	QVERIFY(history.pushAndExecute(std::make_unique<ReplaceItemCommand>(std::move(moved1), QStringLiteral("移动房间"), true), doc, error));
	QVERIFY(history.pushAndExecute(std::make_unique<ReplaceItemCommand>(std::move(moved2), QStringLiteral("移动房间"), true), doc, error));
	QCOMPARE(history.undoCount(), 2);
	QCOMPARE(doc.findItem(QStringLiteral("r1"))->x(), 2.0);

	QVERIFY(history.undo(doc, error));
	QCOMPARE(doc.findItem(QStringLiteral("r1"))->x(), 0.0);
	QVERIFY(history.redo(doc, error));
	QCOMPARE(doc.findItem(QStringLiteral("r1"))->x(), 2.0);

	history.markClean();
	QVERIFY(!history.isDirty());
	QVERIFY(history.pushAndExecute(std::make_unique<RenameHouseCommand>(QStringLiteral("新名称")), doc, error));
	QCOMPARE(doc.name(), QStringLiteral("新名称"));
	QVERIFY(history.isDirty());
	QVERIFY(history.undo(doc, error));
	QCOMPARE(doc.name(), QStringLiteral("命令测试"));
	QVERIFY(!history.isDirty());
}

void TestLayout::storageAtomicAndCorruptionProtection()
{
	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString baseDir = tempDir.path();
	QString error;

	// Default house is read-only
	HouseDocument defaultDoc(QStringLiteral("default"), QStringLiteral("默认"));
	QVERIFY(!HouseStorage::saveHouse(defaultDoc, error, baseDir));
	QVERIFY(!HouseStorage::deleteHouse(QStringLiteral("default"), error, baseDir));

	// Round-trip save and load
	auto doc = buildSampleHouse();
	QVERIFY2(HouseStorage::saveHouse(*doc, error, baseDir), qPrintable(error));

	std::unique_ptr<HouseDocument> loaded;
	QVERIFY2(HouseStorage::loadHouse(doc->id(), loaded, error, baseDir), qPrintable(error));
	QCOMPARE(loaded->name(), doc->name());
	QCOMPARE(loaded->rooms().size(), 2);
	QCOMPARE(loaded->walls().size(), 7);
	QCOMPARE(loaded->openings().size(), 2);
	QCOMPARE(loaded->devices().size(), 1);
	QCOMPARE(loaded->scenes().size(), 1);

	const auto* light = dynamic_cast<const DevicePlacementItem*>(loaded->findItem(QStringLiteral("L1")));
	QVERIFY(light != nullptr);
	QVERIFY(light->powered());
	QCOMPARE(light->properties().value(QStringLiteral("brightness")).toInt(), 65);

	// Corrupted file must not crash and must report clear Chinese error
	const QString corruptPath = tempDir.filePath(QStringLiteral("corrupt.json"));
	QVERIFY(writeBytes(corruptPath, "{ invalid json"));
	std::unique_ptr<HouseDocument> badDoc;
	QVERIFY(!HouseStorage::loadFromFile(corruptPath, badDoc, error));
	QVERIFY(error.contains(QStringLiteral("JSON")));

	// Newer schemaVersion must fail cleanly
	const QString newerPath = tempDir.filePath(QStringLiteral("newer.json"));
	QVERIFY(writeBytes(newerPath, R"({"schemaVersion": 99, "id":"x", "name":"未来房屋", "rooms":[], "walls":[], "openings":[], "devices":[]})"));
	QVERIFY(!HouseStorage::loadFromFile(newerPath, badDoc, error));
	QVERIFY(error.contains(QStringLiteral("更新版本")));

	// listHouses skips errors safely while exposing valid ones
	const QList<HouseSummary> list = HouseStorage::listHouses(baseDir);
	QCOMPARE(list.size(), 3);
	QCOMPARE(list.first().id, doc->id());
	QVERIFY(list.first().valid);
	QVERIFY(!list.last().valid);

	// Recovery draft round-trip
	QVERIFY(HouseStorage::saveDraft(*doc, error, baseDir));
	QVERIFY(HouseStorage::hasDraft(doc->id(), baseDir));
	std::unique_ptr<HouseDocument> draftDoc;
	QVERIFY(HouseStorage::loadDraft(doc->id(), draftDoc, error, baseDir));
	QCOMPARE(draftDoc->name(), doc->name());
	HouseStorage::removeDraft(doc->id(), baseDir);
	QVERIFY(!HouseStorage::hasDraft(doc->id(), baseDir));
}

void TestLayout::runtimeHomeBridge()
{
	auto doc = buildSampleHouse();
	QString error;
	auto home = doc->buildRuntimeHome(&error);
	QVERIFY2(home != nullptr, qPrintable(error));
	QCOMPARE(home->rooms().size(), 2);
	QCOMPARE(home->deviceCount(), 1);
	Device* light = home->findDevice(QStringLiteral("L1"));
	QVERIFY(light != nullptr);
	QVERIFY(light->powered());

	QVERIFY(home->applyDeviceAction(QStringLiteral("L1"), QStringLiteral("brightness"), 20, &error));
	doc->syncDeviceStatesFromHome(*home);
	const auto* placed = dynamic_cast<const DevicePlacementItem*>(doc->findItem(QStringLiteral("L1")));
	QVERIFY(placed != nullptr);
	QCOMPARE(placed->properties().value(QStringLiteral("brightness")).toInt(), 20);
}

void TestLayout::libraryAndEditorSwitching()
{
	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString baseDir = tempDir.path();

	SmartHomeController home;
	HouseLibraryController library(&home);
	library.setStorageDirectory(baseDir);
	HouseEditorController editor(&library);
	editor.setStorageDirectory(baseDir);

	// Change default house state slightly to prove switching preserves it.
	QCOMPARE(home.setValue(QStringLiteral("L1"), QStringLiteral("brightness"), 37), QString());
	QVERIFY(library.isDefaultHouse());
	QCOMPARE(static_cast<int>(home.rooms().size()), 8);

	// Create and design a 2-room custom house via editor commands.
	QCOMPARE(editor.openNewHouse(QStringLiteral("我的两居")), QString());
	const QString customId = editor.houseId();
	QCOMPARE(editor.addRoomRect(0, 0, 5, 4, QStringLiteral("客厅"), QStringLiteral("living")), QString());
	QCOMPARE(editor.addRoomRect(5, 0, 4, 4, QStringLiteral("卧室"), QStringLiteral("bedroom")), QString());
	QCOMPARE(editor.layout().value(QStringLiteral("walls")).toList().size(), 7);

	QCOMPARE(editor.addOpeningAt(QStringLiteral("door"), 2.0, 0.0), QString());
	QCOMPARE(editor.addOpeningAt(QStringLiteral("window"), 7.0, 0.0), QString());
	QCOMPARE(editor.addDeviceAt(QStringLiteral("Light"), 2.5, 2.0), QString());
	QVERIFY(editor.canActivateCurrentHouse());
	QCOMPARE(editor.save(), QString());
	editor.closeEditor();

	// Switch live app to custom house and modify its device state.
	QCOMPARE(library.selectHouse(customId), QString());
	QVERIFY(!library.isDefaultHouse());
	QCOMPARE(static_cast<int>(home.rooms().size()), 2);
	QCOMPARE(static_cast<int>(home.devices().size()), 1);
	const QString customLightId = home.devices().first().toMap().value(QStringLiteral("id")).toString();
	QCOMPARE(home.setValue(customLightId, QStringLiteral("brightness"), 25), QString());
	library.persistActiveCustomState();

	// Switch back to default: original 8 rooms, 14 devices, and L1=37 restored!
	QCOMPARE(library.selectHouse(QStringLiteral("default")), QString());
	QVERIFY(library.isDefaultHouse());
	QCOMPARE(static_cast<int>(home.rooms().size()), 8);
	QCOMPARE(static_cast<int>(home.devices().size()), 14);
	QCOMPARE(home.describe(QStringLiteral("L1")).contains(QStringLiteral("亮度 37")), true);

	// Simulated restart: always starts on default, custom house reloads identically.
	SmartHomeController home2;
	HouseLibraryController library2(&home2);
	library2.setStorageDirectory(baseDir);
	QVERIFY(library2.isDefaultHouse());
	QCOMPARE(library2.selectHouse(customId), QString());
	QCOMPARE(static_cast<int>(home2.rooms().size()), 2);
	QCOMPARE(static_cast<int>(library2.activeLayout().value(QStringLiteral("openings")).toList().size()), 2);
	QVERIFY(home2.describe(customLightId).contains(QStringLiteral("亮度 25")));
}

QTEST_GUILESS_MAIN(TestLayout)
#include "tst_layout.moc"
