#include <QFile>
#include <QTemporaryDir>
#include <QTest>

#include "controllers/HouseEditorController.h"
#include "controllers/HouseLibraryController.h"
#include "controllers/SmartHomeController.h"
#include "core/devices/base/Device.h"
#include "core/devices/DeviceFactory.h"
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

#include <cmath>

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
	void cancelPendingOperation();
	void wallDeviceFacingAndEditing();
	void allDeviceTypesPersistenceAndCompatibility();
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

void TestLayout::cancelPendingOperation()
{
	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString baseDir = tempDir.path();

	SmartHomeController home;
	HouseLibraryController library(&home);
	library.setStorageDirectory(baseDir);
	HouseEditorController editor(&library);
	editor.setStorageDirectory(baseDir);

	// ── A small committed house: one room, one door, one device ────────────
	QCOMPARE(editor.openNewHouse(QStringLiteral("取消测试")), QString());
	QCOMPARE(editor.addRoomRect(0, 0, 5, 4, QStringLiteral("客厅"), QStringLiteral("living")), QString());
	QCOMPARE(editor.addOpeningAt(QStringLiteral("door"), 2.0, 0.0), QString());
	QCOMPARE(editor.addDeviceAt(QStringLiteral("Light"), 2.5, 2.0), QString());
	QCOMPARE(editor.save(), QString());
	QVERIFY(!editor.isDirty());
	QCOMPARE(editor.layout().value(QStringLiteral("rooms")).toList().size(), 1);
	QCOMPARE(editor.layout().value(QStringLiteral("walls")).toList().size(), 4);
	QCOMPARE(editor.layout().value(QStringLiteral("openings")).toList().size(), 1);
	QCOMPARE(editor.layout().value(QStringLiteral("devices")).toList().size(), 1);
	const QVariantMap cleanLayout = editor.layout();
	const QString cleanUndo = editor.undoDescription();
	const bool cleanCanRedo = editor.canRedo();

	// ── 1. A half-drawn room rectangle: preview updates, cancel rolls back ──
	QVERIFY(editor.beginRoomDraft(1.0, 1.0));
	QCOMPARE(editor.pendingOperation(), QStringLiteral("room"));
	QVERIFY(editor.updateRoomDraft(3.0, 3.0));
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("width")).toDouble(), 2.0);
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("depth")).toDouble(), 2.0);
	QVERIFY(editor.pendingGeometry().value(QStringLiteral("valid")).toBool());
	QVERIFY(!editor.isDirty());
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.pendingOperation(), QString());
	QVERIFY(editor.pendingGeometry().isEmpty());
	QVERIFY(!editor.isDirty());
	QCOMPARE(editor.layout(), cleanLayout);
	QCOMPARE(editor.undoDescription(), cleanUndo);
	QCOMPARE(editor.canRedo(), cleanCanRedo);
	// The left button being released after the cancel must create nothing.
	QCOMPARE(editor.commitRoomDraft(), QString());
	QCOMPARE(editor.pendingOperation(), QString());
	QVERIFY(!editor.isDirty());
	QCOMPARE(editor.layout(), cleanLayout);

	// ── 2. Wall chaining: a committed segment survives, the preview does not ─
	editor.setActiveTool(QStringLiteral("wall"));
	// Wall tool with nothing pending returns to select.
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.activeTool(), QStringLiteral("select"));
	QCOMPARE(editor.pendingOperation(), QString());
	// Idle select: cancel does nothing and never deletes/undoes committed data.
	QVERIFY(!editor.cancelPendingOperation());
	QCOMPARE(editor.activeTool(), QStringLiteral("select"));
	QCOMPARE(editor.layout(), cleanLayout);
	QCOMPARE(editor.undoDescription(), cleanUndo);

	editor.setActiveTool(QStringLiteral("wall"));
	QVERIFY(editor.beginWallDraft(0.0, 4.0));
	QCOMPARE(editor.pendingOperation(), QStringLiteral("wall"));
	QVERIFY(editor.updateWallDraft(2.0, 4.0, false));
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("length")).toDouble(), 2.0);
	QCOMPARE(editor.commitWallDraft(), QString());
	// The first segment is now committed; the chain keeps a pending start point.
	QCOMPARE(editor.pendingOperation(), QStringLiteral("wall"));
	QCOMPARE(editor.layout().value(QStringLiteral("walls")).toList().size(), 5);
	QVERIFY(editor.isDirty());
	QCOMPARE(editor.undoDescription(), QStringLiteral("添加墙体"));
	const QVariantMap afterWallCommit = editor.layout();

	// Preview a second, free-angle segment then cancel it.
	QVERIFY(editor.updateWallDraft(4.0, 2.0, true));
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("x2")).toDouble(), 4.0);
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("y2")).toDouble(), 2.0);
	QVERIFY(editor.updateWallDraft(4.0, 2.0, false));
	// Equal horizontal/vertical deltas align horizontally to the anchor.
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("x2")).toDouble(), 4.0);
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("y2")).toDouble(), 4.0);
	QVERIFY(editor.updateWallDraft(2.6, 2.0, false));
	// Vertical delta dominates: the preview locks to the anchor's X column.
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("x2")).toDouble(), 2.0);
	QCOMPARE(editor.pendingGeometry().value(QStringLiteral("y2")).toDouble(), 2.0);
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.pendingOperation(), QString());
	QVERIFY(editor.pendingGeometry().isEmpty());
	QCOMPARE(editor.activeTool(), QStringLiteral("wall"));   // tool stays active
	QCOMPARE(editor.layout(), afterWallCommit);              // placed segment stays
	QCOMPARE(editor.undoDescription(), QStringLiteral("添加墙体"));
	QVERIFY(editor.isDirty());
	// Nothing was pushed by the cancel: one undo removes the committed wall.
	QVERIFY(editor.undo());
	QCOMPARE(editor.layout().value(QStringLiteral("walls")).toList().size(), 4);
	QCOMPARE(editor.undoDescription(), cleanUndo);
	QVERIFY(editor.redo());
	QCOMPARE(editor.layout().value(QStringLiteral("walls")).toList().size(), 5);
	QCOMPARE(editor.undoDescription(), QStringLiteral("添加墙体"));
	// With nothing pending now, cancel leaves the wall tool for the select tool.
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.activeTool(), QStringLiteral("select"));
	QCOMPARE(editor.layout(), afterWallCommit);
	QCOMPARE(editor.undoDescription(), QStringLiteral("添加墙体"));

	// ── 3. Door / window / device previews: one cancel returns to select ────
	for (const QString& tool : { QStringLiteral("door"), QStringLiteral("window"), QStringLiteral("device") })
	{
		editor.setActiveTool(tool);
		QCOMPARE(editor.activeTool(), tool);
		QVERIFY(editor.cancelPendingOperation());
		QCOMPARE(editor.activeTool(), QStringLiteral("select"));
		QCOMPARE(editor.layout(), afterWallCommit);
		QCOMPARE(editor.undoDescription(), QStringLiteral("添加墙体"));
	}

	// Normalise the history to a clean, saved state before object drag tests.
	QCOMPARE(editor.save(), QString());
	const QVariantMap savedLayout = editor.layout();
	QVERIFY(!editor.isDirty());
	const QString savedUndo = editor.undoDescription();
	QVERIFY(!editor.canRedo());

	// ── 4. Dragging an existing device: snap back on cancel ─────────────────
	QCOMPARE(savedLayout.value(QStringLiteral("devices")).toList().size(), 1);
	const QVariantMap deviceBefore = savedLayout.value(QStringLiteral("devices")).toList().first().toMap();
	const QString deviceId = deviceBefore.value(QStringLiteral("id")).toString();
	QCOMPARE(deviceBefore.value(QStringLiteral("x")).toDouble(), 2.5);
	QCOMPARE(deviceBefore.value(QStringLiteral("y")).toDouble(), 2.0);

	QCOMPARE(editor.beginItemDrag(deviceId, 2.5, 2.0), QString());
	QCOMPARE(editor.pendingOperation(), QStringLiteral("move"));
	QCOMPARE(editor.updateItemDrag(4.0, 3.0), QString());
	QCOMPARE(editor.layout().value(QStringLiteral("devices")).toList().first().toMap()
		.value(QStringLiteral("x")).toDouble(), 4.0);
	QCOMPARE(editor.layout().value(QStringLiteral("devices")).toList().first().toMap()
		.value(QStringLiteral("y")).toDouble(), 3.0);
	QVERIFY(!editor.isDirty());                    // preview is not a modification
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.pendingOperation(), QString());
	QCOMPARE(editor.layout(), savedLayout);      // original position restored
	QVERIFY(!editor.isDirty());
	QCOMPARE(editor.undoDescription(), savedUndo);
	QVERIFY(!editor.canRedo());                  // no redo entry left behind
	// Releasing the left button after cancel commits nothing either.
	QCOMPARE(editor.commitItemDrag(), QString());
	QCOMPARE(editor.layout(), savedLayout);
	QVERIFY(!editor.isDirty());

	// Committing a real drag still produces exactly one undoable command.
	QCOMPARE(editor.beginItemDrag(deviceId, 2.5, 2.0), QString());
	QCOMPARE(editor.updateItemDrag(4.0, 3.0), QString());
	QCOMPARE(editor.commitItemDrag(), QString());
	QCOMPARE(editor.pendingOperation(), QString());
	QCOMPARE(editor.layout().value(QStringLiteral("devices")).toList().first().toMap()
		.value(QStringLiteral("x")).toDouble(), 4.0);
	QCOMPARE(editor.layout().value(QStringLiteral("devices")).toList().first().toMap()
		.value(QStringLiteral("y")).toDouble(), 3.0);
	QVERIFY(editor.isDirty());
	QCOMPARE(editor.undoDescription(), QStringLiteral("移动元素"));
	QVERIFY(editor.undo());
	QCOMPARE(editor.layout(), savedLayout);
	QVERIFY(editor.redo());
	QCOMPARE(editor.layout().value(QStringLiteral("devices")).toList().first().toMap()
		.value(QStringLiteral("x")).toDouble(), 4.0);
	QCOMPARE(editor.save(), QString());
	const QVariantMap movedLayout = editor.layout();
	QVERIFY(!editor.isDirty());
	const QString movedUndo = editor.undoDescription();
	QCOMPARE(movedUndo, QStringLiteral("移动元素"));

	// Clicking without a preview or ending where you started adds no command.
	QCOMPARE(editor.beginItemDrag(deviceId, 4.0, 3.0), QString());
	QCOMPARE(editor.commitItemDrag(), QString());
	QVERIFY(!editor.isDirty());
	QCOMPARE(editor.undoDescription(), movedUndo);
	QCOMPARE(editor.beginItemDrag(deviceId, 4.0, 3.0), QString());
	QCOMPARE(editor.updateItemDrag(6.0, 2.0), QString());
	QVERIFY(editor.layout() != movedLayout);
	QCOMPARE(editor.updateItemDrag(4.0, 3.0), QString());
	QCOMPARE(editor.commitItemDrag(), QString());
	QVERIFY(!editor.isDirty());
	QCOMPARE(editor.layout(), movedLayout);
	QCOMPARE(editor.undoDescription(), movedUndo);

	// Grabbing an item away from its centre keeps that offset while dragging.
	QCOMPARE(editor.beginItemDrag(deviceId, 4.3, 3.2), QString());
	QCOMPARE(editor.updateItemDrag(5.3, 3.2), QString());
	const QVariantMap shiftedDevice = editor.layout()
		.value(QStringLiteral("devices")).toList().first().toMap();
	QCOMPARE(shiftedDevice.value(QStringLiteral("x")).toDouble(), 5.0);
	QCOMPARE(shiftedDevice.value(QStringLiteral("y")).toDouble(), 3.0);
	QVERIFY(!editor.isDirty());
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.layout(), movedLayout);
	QVERIFY(!editor.isDirty());

	// ── 5. Dragging a door on its wall: cancel restores wall + offset ───────
	QVERIFY(!editor.isDirty());
	const QVariantMap doorBefore = movedLayout.value(QStringLiteral("openings")).toList().first().toMap();
	const QString doorId = doorBefore.value(QStringLiteral("id")).toString();
	const double doorX = doorBefore.value(QStringLiteral("x")).toDouble();
	const double doorY = doorBefore.value(QStringLiteral("y")).toDouble();
	QCOMPARE(editor.beginItemDrag(doorId, doorX, doorY), QString());
	QCOMPARE(editor.pendingOperation(), QStringLiteral("opening"));
	QCOMPARE(editor.updateItemDrag(doorX + 0.5, doorY), QString());
	const QVariantMap doorPreview = editor.layout().value(QStringLiteral("openings")).toList().first().toMap();
	QVERIFY(qAbs(doorPreview.value(QStringLiteral("offset")).toDouble()
		- doorBefore.value(QStringLiteral("offset")).toDouble()) > 0.01);
	QVERIFY(!editor.isDirty());
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.pendingOperation(), QString());
	QCOMPARE(editor.layout(), movedLayout);
	QVERIFY(!editor.isDirty());
	QCOMPARE(editor.undoDescription(), movedUndo);
	QVERIFY(!editor.canRedo());

	// An off-centre grab moves the door by the pointer delta, not to the pointer.
	QCOMPARE(editor.beginItemDrag(doorId, doorX + 0.2, doorY), QString());
	QCOMPARE(editor.updateItemDrag(doorX + 0.7, doorY), QString());
	QCOMPARE(
		editor.layout().value(QStringLiteral("openings")).toList().first().toMap()
			.value(QStringLiteral("offset")),
		doorPreview.value(QStringLiteral("offset"))
	);
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.layout(), movedLayout);
	QVERIFY(!editor.isDirty());

	// ── 6. Dragging a wall endpoint: cancel restores both endpoints ─────────
	QVariantMap wallBefore;
	for (const QVariant& entry : movedLayout.value(QStringLiteral("walls")).toList())
	{
		const QVariantMap candidate = entry.toMap();
		if (candidate.value(QStringLiteral("startY")).toDouble()
			== candidate.value(QStringLiteral("endY")).toDouble())
		{
			wallBefore = candidate;
			break;
		}
	}
	QVERIFY(!wallBefore.isEmpty());
	const QString wallId = wallBefore.value(QStringLiteral("id")).toString();
	const double endX = wallBefore.value(QStringLiteral("endX")).toDouble();
	const double endY = wallBefore.value(QStringLiteral("endY")).toDouble();
	QCOMPARE(editor.beginWallEndpointDrag(wallId, true), QString());
	QCOMPARE(editor.pendingOperation(), QStringLiteral("endpoint"));
	QCOMPARE(editor.updateItemDrag(endX - 0.5, endY + 0.5), QString());
	auto wallById = [&](const QVariantMap& layout) {
		for (const QVariant& entry : layout.value(QStringLiteral("walls")).toList())
		{
			const QVariantMap map = entry.toMap();
			if (map.value(QStringLiteral("id")).toString() == wallId)
				return map;
		}
		return QVariantMap();
	};
	const QVariantMap wallPreview = wallById(editor.layout());
	QCOMPARE(wallPreview.value(QStringLiteral("endX")).toDouble(), endX - 0.5);
	QCOMPARE(wallPreview.value(QStringLiteral("endY")).toDouble(), endY + 0.5);
	QVERIFY(!editor.isDirty());
	// Too-short preview is rejected without touching the displayed wall.
	QVERIFY(!editor.updateItemDrag(endX - 4.9, endY).isEmpty());
	QCOMPARE(wallById(editor.layout()).value(QStringLiteral("endX")).toDouble(), endX - 0.5);
	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(editor.pendingOperation(), QString());
	// A preview replaces the item in the document list (existing drag commands
	// behave the same), so compare the restored wall by identity.
	QCOMPARE(wallById(editor.layout()), wallBefore);
	QVERIFY(editor.layout() != QVariantMap());
	QVERIFY(!editor.isDirty());
	QCOMPARE(editor.undoDescription(), movedUndo);
	QVERIFY(!editor.canRedo());
	QCOMPARE(editor.commitItemDrag(), QString());
	QCOMPARE(wallById(editor.layout()), wallBefore);

	// A committed endpoint drag is one undoable "调整墙体" command.
	QCOMPARE(editor.beginWallEndpointDrag(wallId, true), QString());
	QCOMPARE(editor.updateItemDrag(endX - 0.5, endY + 0.5), QString());
	QCOMPARE(editor.commitItemDrag(), QString());
	QCOMPARE(editor.pendingOperation(), QString());
	QCOMPARE(wallById(editor.layout()).value(QStringLiteral("endX")).toDouble(), endX - 0.5);
	QVERIFY(editor.isDirty());
	QCOMPARE(editor.undoDescription(), QStringLiteral("调整墙体"));
	QVERIFY(editor.undo());
	QCOMPARE(wallById(editor.layout()), wallBefore);
	QCOMPARE(editor.undoDescription(), movedUndo);
}

void TestLayout::wallDeviceFacingAndEditing()
{
	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString baseDir = tempDir.path();

	SmartHomeController home;
	HouseLibraryController library(&home);
	library.setStorageDirectory(baseDir);
	HouseEditorController editor(&library);
	editor.setStorageDirectory(baseDir);

	QCOMPARE(editor.openNewHouse(QStringLiteral("挂墙设备")), QString());
	QCOMPARE(editor.addRoomRect(0, 0, 5, 4, QStringLiteral("客厅"), QStringLiteral("living")), QString());
	QCOMPARE(editor.addRoomRect(5, 0, 4, 4, QStringLiteral("卧室"), QStringLiteral("bedroom")), QString());

	auto normalizeAngle = [](double angle) {
		double result = std::fmod(angle, 360.0);
		if (result < 0.0)
			result += 360.0;
		return result;
	};
	auto angleClose = [&](double a, double b) {
		double diff = std::fmod(qAbs(a - b), 360.0);
		if (diff > 180.0)
			diff = 360.0 - diff;
		return diff <= 1e-6;
	};
	auto wallById = [](const QVariantMap& layout, const QString& id) {
		for (const QVariant& entry : layout.value(QStringLiteral("walls")).toList())
		{
			const QVariantMap map = entry.toMap();
			if (map.value(QStringLiteral("id")).toString() == id)
				return map;
		}
		return QVariantMap();
	};
	auto deviceById = [](const QVariantMap& layout, const QString& id) {
		for (const QVariant& entry : layout.value(QStringLiteral("devices")).toList())
		{
			const QVariantMap map = entry.toMap();
			if (map.value(QStringLiteral("id")).toString() == id)
				return map;
		}
		return QVariantMap();
	};
	auto expectedFacing = [&](const QVariantMap& wall, double px, double py, double roomCenterX, double roomCenterY) {
		const double angle = wall.value(QStringLiteral("angle")).toDouble();
		const double radians = angle * (3.14159265358979323846 / 180.0);
		const double nx = -std::sin(radians);
		const double ny = std::cos(radians);
		const double dot = (roomCenterX - px) * nx + (roomCenterY - py) * ny;
		return normalizeAngle(dot < -1e-9 ? angle + 180.0 : angle);
	};
	auto wallLength = [](const QVariantMap& wall) {
		const double dx = wall.value(QStringLiteral("endX")).toDouble()
			- wall.value(QStringLiteral("startX")).toDouble();
		const double dy = wall.value(QStringLiteral("endY")).toDouble()
			- wall.value(QStringLiteral("startY")).toDouble();
		return std::hypot(dx, dy);
	};
	auto pointAtWallOffset = [&](const QVariantMap& wall, double offset) {
		const double sx = wall.value(QStringLiteral("startX")).toDouble();
		const double sy = wall.value(QStringLiteral("startY")).toDouble();
		const double ex = wall.value(QStringLiteral("endX")).toDouble();
		const double ey = wall.value(QStringLiteral("endY")).toDouble();
		const double len = wallLength(wall);
		const double t = qBound(0.0, offset / len, 1.0);
		return QPointF(sx + (ex - sx) * t, sy + (ey - sy) * t);
	};
	auto wallOffsetOfPoint = [&](const QVariantMap& wall, double px, double py) {
		const double sx = wall.value(QStringLiteral("startX")).toDouble();
		const double sy = wall.value(QStringLiteral("startY")).toDouble();
		const double dx = wall.value(QStringLiteral("endX")).toDouble() - sx;
		const double dy = wall.value(QStringLiteral("endY")).toDouble() - sy;
		const double lenSq = dx * dx + dy * dy;
		if (lenSq <= 1e-12)
			return 0.0;
		const double t = ((px - sx) * dx + (py - sy) * dy) / lenSq;
		return qBound(0.0, t, 1.0) * std::sqrt(lenSq);
	};
	auto roomIdByName = [](const QVariantMap& layout, const QString& name) {
		for (const QVariant& entry : layout.value(QStringLiteral("rooms")).toList())
		{
			const QVariantMap map = entry.toMap();
			if (map.value(QStringLiteral("name")).toString() == name)
				return map.value(QStringLiteral("id")).toString();
		}
		return QString();
	};

	const QVariantMap layout = editor.layout();
	const QString livingId = roomIdByName(layout, QStringLiteral("客厅"));
	const QString bedroomId = roomIdByName(layout, QStringLiteral("卧室"));
	QVERIFY(!livingId.isEmpty());
	QVERIFY(!bedroomId.isEmpty());

	QVariantMap topWall;
	QVariantMap sharedWall;
	for (const QVariant& entry : layout.value(QStringLiteral("walls")).toList())
	{
		const QVariantMap wall = entry.toMap();
		const double sx = wall.value(QStringLiteral("startX")).toDouble();
		const double sy = wall.value(QStringLiteral("startY")).toDouble();
		const double ex = wall.value(QStringLiteral("endX")).toDouble();
		const double ey = wall.value(QStringLiteral("endY")).toDouble();
		if (qAbs(sy) < 1e-9 && qAbs(ey) < 1e-9
			&& qMin(sx, ex) <= 2.5 + 1e-9 && qMax(sx, ex) >= 2.5 - 1e-9
			&& qMax(sx, ex) <= 5.01)
		{
			topWall = wall;
		}
		if (qAbs(sx - 5.0) < 1e-9 && qAbs(ex - 5.0) < 1e-9
			&& qMin(sy, ey) <= 2.0 + 1e-9 && qMax(sy, ey) >= 2.0 - 1e-9)
		{
			sharedWall = wall;
		}
	}
	QVERIFY(!topWall.isEmpty());
	QVERIFY(!sharedWall.isEmpty());
	const QString topWallId = topWall.value(QStringLiteral("id")).toString();
	const QString sharedWallId = sharedWall.value(QStringLiteral("id")).toString();
	const double topExpected = expectedFacing(topWall, 2.5, 0.0, 2.5, 2.0);
	const double sharedLeftExpected = expectedFacing(sharedWall, 5.0, 2.0, 2.5, 2.0);
	const double sharedRightExpected = expectedFacing(sharedWall, 5.0, 2.0, 7.0, 2.0);
	QVERIFY(!angleClose(sharedLeftExpected, sharedRightExpected));

	// ── Preview: centerline snap, facing, and side-of-wall room choice ──────
	QVariantMap preview = editor.previewDeviceAt(QStringLiteral("SmartTV"), 2.5, 0.1);
	QVERIFY(preview.value(QStringLiteral("valid")).toBool());
	QCOMPARE(preview.value(QStringLiteral("x")).toDouble(), 2.5);
	QCOMPARE(preview.value(QStringLiteral("y")).toDouble(), 0.0);
	QCOMPARE(preview.value(QStringLiteral("roomId")).toString(), livingId);
	QCOMPARE(preview.value(QStringLiteral("attachedToId")).toString(), topWallId);
	QVERIFY2(angleClose(preview.value(QStringLiteral("rotation")).toDouble(), topExpected),
		qPrintable(QStringLiteral("top preview rotation %1 expected %2")
			.arg(preview.value(QStringLiteral("rotation")).toDouble()).arg(topExpected)));
	// Pointing at the outer side of the wall must not fall back to the room
	// merely because the snapped centerline point lies on the room boundary.
	QVERIFY(!editor.previewDeviceAt(QStringLiteral("SmartTV"), 2.5, -0.1)
		.value(QStringLiteral("valid")).toBool());

	preview = editor.previewDeviceAt(QStringLiteral("SmartTV"), 4.9, 2.0);
	QVERIFY(preview.value(QStringLiteral("valid")).toBool());
	QCOMPARE(preview.value(QStringLiteral("x")).toDouble(), 5.0);
	QCOMPARE(preview.value(QStringLiteral("y")).toDouble(), 2.0);
	QCOMPARE(preview.value(QStringLiteral("roomId")).toString(), livingId);
	QCOMPARE(preview.value(QStringLiteral("attachedToId")).toString(), sharedWallId);
	QVERIFY(angleClose(preview.value(QStringLiteral("rotation")).toDouble(), sharedLeftExpected));

	preview = editor.previewDeviceAt(QStringLiteral("SmartTV"), 5.1, 2.0);
	QVERIFY(preview.value(QStringLiteral("valid")).toBool());
	QCOMPARE(preview.value(QStringLiteral("x")).toDouble(), 5.0);
	QCOMPARE(preview.value(QStringLiteral("roomId")).toString(), bedroomId);
	QCOMPARE(preview.value(QStringLiteral("attachedToId")).toString(), sharedWallId);
	QVERIFY(angleClose(preview.value(QStringLiteral("rotation")).toDouble(), sharedRightExpected));

	// ── Placement: devices stored with wall alignment and stored rotation ───
	QCOMPARE(editor.addDeviceAt(QStringLiteral("SmartTV"), 2.5, 0.1), QString());
	const QString topTvId = editor.selectedId();
	QVariantMap topTv = deviceById(editor.layout(), topTvId);
	QVERIFY(!topTv.isEmpty());
	QCOMPARE(topTv.value(QStringLiteral("x")).toDouble(), 2.5);
	QCOMPARE(topTv.value(QStringLiteral("y")).toDouble(), 0.0);
	QCOMPARE(topTv.value(QStringLiteral("roomId")).toString(), livingId);
	QCOMPARE(topTv.value(QStringLiteral("attachedToId")).toString(), topWallId);
	QVERIFY(angleClose(topTv.value(QStringLiteral("rotation")).toDouble(), topExpected));

	QCOMPARE(editor.addDeviceAt(QStringLiteral("SmartTV"), 4.9, 2.0), QString());
	const QString leftTvId = editor.selectedId();
	QVariantMap leftTv = deviceById(editor.layout(), leftTvId);
	QCOMPARE(leftTv.value(QStringLiteral("x")).toDouble(), 5.0);
	QCOMPARE(leftTv.value(QStringLiteral("y")).toDouble(), 2.0);
	QCOMPARE(leftTv.value(QStringLiteral("roomId")).toString(), livingId);
	QVERIFY(angleClose(leftTv.value(QStringLiteral("rotation")).toDouble(), sharedLeftExpected));

	QCOMPARE(editor.addDeviceAt(QStringLiteral("SmartTV"), 5.1, 2.0), QString());
	const QString rightTvId = editor.selectedId();
	QVariantMap rightTv = deviceById(editor.layout(), rightTvId);
	QCOMPARE(rightTv.value(QStringLiteral("x")).toDouble(), 5.0);
	QCOMPARE(rightTv.value(QStringLiteral("roomId")).toString(), bedroomId);
	QVERIFY(angleClose(rightTv.value(QStringLiteral("rotation")).toDouble(), sharedRightExpected));
	QVERIFY(!angleClose(rightTv.value(QStringLiteral("rotation")).toDouble(),
		leftTv.value(QStringLiteral("rotation")).toDouble()));

	// ── Copy / delete / undo keep a wall device's wall, room and facing ─────
	editor.setSelectedId(leftTvId);
	QCOMPARE(editor.duplicateSelected(), QString());
	const QString duplicateId = editor.selectedId();
	QVERIFY(duplicateId != leftTvId);
	QVariantMap duplicate = deviceById(editor.layout(), duplicateId);
	QVERIFY(!duplicate.isEmpty());
	QCOMPARE(duplicate.value(QStringLiteral("attachedToId")).toString(), sharedWallId);
	QCOMPARE(duplicate.value(QStringLiteral("roomId")).toString(), livingId);
	QCOMPARE(duplicate.value(QStringLiteral("x")).toDouble(), 5.0);
	QCOMPARE(duplicate.value(QStringLiteral("y")).toDouble(), 2.5);
	QVERIFY(angleClose(duplicate.value(QStringLiteral("rotation")).toDouble(), sharedLeftExpected));

	QCOMPARE(editor.deleteItem(duplicateId), QString());
	QVERIFY(deviceById(editor.layout(), duplicateId).isEmpty());
	QVERIFY(editor.undo());
	duplicate = deviceById(editor.layout(), duplicateId);
	QVERIFY(!duplicate.isEmpty());
	QCOMPARE(duplicate.value(QStringLiteral("attachedToId")).toString(), sharedWallId);
	QCOMPARE(duplicate.value(QStringLiteral("roomId")).toString(), livingId);
	QCOMPARE(duplicate.value(QStringLiteral("y")).toDouble(), 2.5);
	QVERIFY(angleClose(duplicate.value(QStringLiteral("rotation")).toDouble(), sharedLeftExpected));

	QCOMPARE(editor.deleteItem(leftTvId), QString());
	QVERIFY(deviceById(editor.layout(), leftTvId).isEmpty());
	QVERIFY(editor.undo());
	leftTv = deviceById(editor.layout(), leftTvId);
	QVERIFY(!leftTv.isEmpty());
	QCOMPARE(leftTv.value(QStringLiteral("attachedToId")).toString(), sharedWallId);
	QCOMPARE(leftTv.value(QStringLiteral("roomId")).toString(), livingId);
	QVERIFY(angleClose(leftTv.value(QStringLiteral("rotation")).toDouble(), sharedLeftExpected));

	// ── Endpoint drag: wall device follows the wall and faces the room ──────
	const QVariantMap wallBefore = wallById(editor.layout(), topWallId);
	topTv = deviceById(editor.layout(), topTvId);
	const double endX = wallBefore.value(QStringLiteral("endX")).toDouble();
	const double endY = wallBefore.value(QStringLiteral("endY")).toDouble();
	const double newEndY = endY + 0.5;
	const double wallOffsetBefore = wallOffsetOfPoint(
		wallBefore,
		topTv.value(QStringLiteral("x")).toDouble(),
		topTv.value(QStringLiteral("y")).toDouble()
	);
	const bool dirtyBeforeDrag = editor.isDirty();

	QCOMPARE(editor.beginWallEndpointDrag(topWallId, true), QString());
	QCOMPARE(editor.updateItemDrag(endX, newEndY), QString());
	const QVariantMap draggedWall = wallById(editor.layout(), topWallId);
	QVERIFY(!draggedWall.isEmpty());
	const QPointF expectedMoved = pointAtWallOffset(draggedWall, wallOffsetBefore);
	const double newExpected = expectedFacing(
		draggedWall, expectedMoved.x(), expectedMoved.y(), 2.5, 2.0
	);
	QVariantMap previewTv = deviceById(editor.layout(), topTvId);
	QVERIFY(qAbs(previewTv.value(QStringLiteral("x")).toDouble() - expectedMoved.x()) < 1e-9);
	QVERIFY(qAbs(previewTv.value(QStringLiteral("y")).toDouble() - expectedMoved.y()) < 1e-9);
	QCOMPARE(previewTv.value(QStringLiteral("roomId")).toString(), livingId);
	QCOMPARE(previewTv.value(QStringLiteral("attachedToId")).toString(), topWallId);
	QVERIFY(angleClose(previewTv.value(QStringLiteral("rotation")).toDouble(), newExpected));
	QVERIFY(!angleClose(previewTv.value(QStringLiteral("rotation")).toDouble(),
		topTv.value(QStringLiteral("rotation")).toDouble()));
	QCOMPARE(editor.isDirty(), dirtyBeforeDrag);

	QVERIFY(editor.cancelPendingOperation());
	QCOMPARE(wallById(editor.layout(), topWallId), wallBefore);
	previewTv = deviceById(editor.layout(), topTvId);
	QCOMPARE(previewTv.value(QStringLiteral("x")).toDouble(), 2.5);
	QCOMPARE(previewTv.value(QStringLiteral("y")).toDouble(), 0.0);
	QCOMPARE(previewTv.value(QStringLiteral("roomId")).toString(), livingId);
	QCOMPARE(previewTv.value(QStringLiteral("attachedToId")).toString(), topWallId);
	QVERIFY(angleClose(previewTv.value(QStringLiteral("rotation")).toDouble(),
		topTv.value(QStringLiteral("rotation")).toDouble()));
	QCOMPARE(editor.isDirty(), dirtyBeforeDrag);

	QCOMPARE(editor.beginWallEndpointDrag(topWallId, true), QString());
	QCOMPARE(editor.updateItemDrag(endX, newEndY), QString());
	QCOMPARE(editor.commitItemDrag(), QString());
	const QVariantMap movedTv = deviceById(editor.layout(), topTvId);
	QVERIFY(qAbs(movedTv.value(QStringLiteral("x")).toDouble() - expectedMoved.x()) < 1e-9);
	QVERIFY(qAbs(movedTv.value(QStringLiteral("y")).toDouble() - expectedMoved.y()) < 1e-9);
	QCOMPARE(movedTv.value(QStringLiteral("roomId")).toString(), livingId);
	QVERIFY(angleClose(movedTv.value(QStringLiteral("rotation")).toDouble(), newExpected));

	QVERIFY(editor.undo());
	QCOMPARE(wallById(editor.layout(), topWallId), wallBefore);
	previewTv = deviceById(editor.layout(), topTvId);
	QCOMPARE(previewTv.value(QStringLiteral("x")).toDouble(), 2.5);
	QCOMPARE(previewTv.value(QStringLiteral("y")).toDouble(), 0.0);
	QCOMPARE(previewTv.value(QStringLiteral("roomId")).toString(), livingId);
	QCOMPARE(previewTv.value(QStringLiteral("attachedToId")).toString(), topWallId);
	QVERIFY(angleClose(previewTv.value(QStringLiteral("rotation")).toDouble(),
		topTv.value(QStringLiteral("rotation")).toDouble()));

	QVERIFY(editor.redo());
	previewTv = deviceById(editor.layout(), topTvId);
	QVERIFY(qAbs(previewTv.value(QStringLiteral("x")).toDouble() - expectedMoved.x()) < 1e-9);
	QVERIFY(qAbs(previewTv.value(QStringLiteral("y")).toDouble() - expectedMoved.y()) < 1e-9);
	QVERIFY(angleClose(previewTv.value(QStringLiteral("rotation")).toDouble(), newExpected));
	QVERIFY(editor.undo());

	// ── Deleting / restoring the wall keeps the device's facing intact ──────
	const double rotationBeforeDelete = deviceById(editor.layout(), topTvId)
		.value(QStringLiteral("rotation")).toDouble();
	QCOMPARE(editor.deleteItem(topWallId), QString());
	QVERIFY(wallById(editor.layout(), topWallId).isEmpty());
	QVariantMap tvAfterDelete = deviceById(editor.layout(), topTvId);
	QVERIFY(!tvAfterDelete.isEmpty());
	QCOMPARE(tvAfterDelete.value(QStringLiteral("attachedToId")).toString(), topWallId);
	QVERIFY(angleClose(tvAfterDelete.value(QStringLiteral("rotation")).toDouble(), rotationBeforeDelete));
	QVERIFY(editor.undo());
	QCOMPARE(wallById(editor.layout(), topWallId), wallBefore);
	tvAfterDelete = deviceById(editor.layout(), topTvId);
	QVERIFY(!tvAfterDelete.isEmpty());
	QVERIFY(angleClose(tvAfterDelete.value(QStringLiteral("rotation")).toDouble(), rotationBeforeDelete));
	QCOMPARE(tvAfterDelete.value(QStringLiteral("x")).toDouble(), 2.5);
	QCOMPARE(tvAfterDelete.value(QStringLiteral("y")).toDouble(), 0.0);
}

void TestLayout::allDeviceTypesPersistenceAndCompatibility()
{
	struct DeviceState
	{
		QString type;
		bool powered = true;
		QVariantMap properties;
	};
	struct Placement
	{
		QString type;
		double x = 0.0;
		double y = 0.0;
	};

	QTemporaryDir tempDir;
	QVERIFY(tempDir.isValid());
	const QString baseDir = tempDir.path();

	SmartHomeController home;
	HouseLibraryController library(&home);
	library.setStorageDirectory(baseDir);
	HouseEditorController editor(&library);
	editor.setStorageDirectory(baseDir);

	auto deviceById = [](const QVariantMap& layout, const QString& id) {
		for (const QVariant& value : layout.value(QStringLiteral("devices")).toList())
		{
			const QVariantMap device = value.toMap();
			if (device.value(QStringLiteral("id")).toString() == id)
				return device;
		}
		return QVariantMap();
	};
	auto propertyValue = [](const Device* device, const QString& key) {
		for (const QVariant& property : device->tunableProperties())
		{
			const QVariantMap map = property.toMap();
			if (map.value(QStringLiteral("key")).toString() == key)
				return map.value(QStringLiteral("value"));
		}
		return QVariant();
	};
	auto sameValue = [](const QVariant& actual, const QVariant& expected) {
		if (expected.typeId() == QMetaType::QString)
			return actual.toString() == expected.toString();
		return qAbs(actual.toDouble() - expected.toDouble()) < 1e-9;
	};

	const QStringList expectedTypes{
		QStringLiteral("Light"),
		QStringLiteral("AirConditioner"),
		QStringLiteral("Curtain"),
		QStringLiteral("Sensor"),
		QStringLiteral("DoorLock"),
		QStringLiteral("CeilingFan"),
		QStringLiteral("SmartTV"),
		QStringLiteral("AirPurifier")
	};
	const QStringList supportedTypes = DeviceFactory::supportedTypes();
	QCOMPARE(static_cast<int>(supportedTypes.size()), 8);
	for (const QString& type : expectedTypes)
		QVERIFY2(supportedTypes.contains(type), qPrintable(type));

	QCOMPARE(editor.openNewHouse(QStringLiteral("全设备住宅")), QString());
	const QString houseId = editor.houseId();
	QVERIFY(!houseId.isEmpty());
	QCOMPARE(editor.addRoomRect(0.0, 0.0, 8.0, 6.0, QStringLiteral("客厅"), QStringLiteral("living")), QString());
	QCOMPARE(editor.addOpeningAt(QStringLiteral("window"), 2.5, 0.0), QString());
	QCOMPARE(editor.addOpeningAt(QStringLiteral("door"), 5.5, 0.0), QString());

	const QList<Placement> placements{
		{ QStringLiteral("Light"), 2.0, 3.0 },
		{ QStringLiteral("AirConditioner"), 2.0, 0.1 },
		{ QStringLiteral("Curtain"), 2.5, 0.1 },
		{ QStringLiteral("Sensor"), 4.0, 0.1 },
		{ QStringLiteral("DoorLock"), 5.5, 0.1 },
		{ QStringLiteral("CeilingFan"), 4.0, 3.0 },
		{ QStringLiteral("SmartTV"), 6.5, 0.1 },
		{ QStringLiteral("AirPurifier"), 6.5, 4.5 }
	};
	QHash<QString, QString> idByType;
	for (const Placement& placement : placements)
	{
		QCOMPARE(editor.addDeviceAt(placement.type, placement.x, placement.y), QString());
		const QString id = editor.selectedId();
		QVERIFY2(!id.isEmpty(), qPrintable(placement.type));
		idByType.insert(placement.type, id);
		const QVariantMap placed = deviceById(editor.layout(), id);
		QCOMPARE(placed.value(QStringLiteral("deviceType")).toString(), placement.type);
		QVERIFY2(!placed.value(QStringLiteral("roomId")).toString().isEmpty(), qPrintable(placement.type));
	}
	QCOMPARE(static_cast<int>(editor.layout().value(QStringLiteral("devices")).toList().size()), 8);

	// Every device can be copied and deleted without touching the original.
	for (const QString& type : expectedTypes)
	{
		const QString originalId = idByType.value(type);
		const QVariantMap before = deviceById(editor.layout(), originalId);
		QVERIFY2(!before.isEmpty(), qPrintable(type));
		editor.setSelectedId(originalId);
		QCOMPARE(editor.duplicateSelected(), QString());
		const QString copyId = editor.selectedId();
		QVERIFY(copyId != originalId);
		const QVariantMap copy = deviceById(editor.layout(), copyId);
		QVERIFY2(!copy.isEmpty(), qPrintable(type));
		QCOMPARE(copy.value(QStringLiteral("deviceType")).toString(), type);
		QCOMPARE(editor.deleteItem(copyId), QString());
		QVERIFY(deviceById(editor.layout(), copyId).isEmpty());
		QCOMPARE(deviceById(editor.layout(), originalId), before);
	}

	const QList<DeviceState> states{
		{ QStringLiteral("Light"), false, QVariantMap{
			{ QStringLiteral("brightness"), QVariant(73) },
			{ QStringLiteral("colorTemp"), QVariant(4200) } } },
		{ QStringLiteral("AirConditioner"), true, QVariantMap{
			{ QStringLiteral("temp"), QVariant(22) },
			{ QStringLiteral("mode"), QVariant(QStringLiteral("制热")) } } },
		{ QStringLiteral("Curtain"), true, QVariantMap{
			{ QStringLiteral("open"), QVariant(64) } } },
		{ QStringLiteral("Sensor"), true, QVariantMap() },
		{ QStringLiteral("DoorLock"), false, QVariantMap{
			{ QStringLiteral("locked"), QVariant(QStringLiteral("已解锁")) },
			{ QStringLiteral("armed"), QVariant(QStringLiteral("布防")) } } },
		{ QStringLiteral("CeilingFan"), true, QVariantMap{
			{ QStringLiteral("speed"), QVariant(3) } } },
		{ QStringLiteral("SmartTV"), true, QVariantMap{
			{ QStringLiteral("volume"), QVariant(44) },
			{ QStringLiteral("source"), QVariant(QStringLiteral("TV")) } } },
		{ QStringLiteral("AirPurifier"), true, QVariantMap{
			{ QStringLiteral("mode"), QVariant(QStringLiteral("睡眠")) } } }
	};
	QCOMPARE(static_cast<int>(states.size()), 8);

	QCOMPARE(editor.save(), QString());
	editor.closeEditor();
	QCOMPARE(library.selectHouse(houseId), QString());
	QCOMPARE(home.activeHouseId(), houseId);
	QCOMPARE(static_cast<int>(home.devices().size()), 8);
	QVERIFY(home.activeHome() != nullptr);
	for (const DeviceState& state : states)
	{
		const QString id = idByType.value(state.type);
		QVERIFY2(home.activeHome()->findDevice(id) != nullptr, qPrintable(state.type));
		QCOMPARE(home.setValue(id, QStringLiteral("on"), state.powered), QString());
		for (auto it = state.properties.constBegin(); it != state.properties.constEnd(); ++it)
		{
			const QString error = home.setValue(id, it.key(), it.value());
			QVERIFY2(error.isEmpty(), qPrintable(state.type + QStringLiteral(".") + it.key() + QStringLiteral(": ") + error));
		}
	}
	for (const DeviceState& state : states)
	{
		const Device* runtime = home.activeHome()->findDevice(idByType.value(state.type));
		QVERIFY2(runtime != nullptr, qPrintable(state.type));
		QCOMPARE(runtime->powered(), state.powered);
		for (auto it = state.properties.constBegin(); it != state.properties.constEnd(); ++it)
		{
			QVERIFY2(
				sameValue(propertyValue(runtime, it.key()), it.value()),
				qPrintable(state.type + QStringLiteral(".") + it.key())
			);
		}
	}

	library.persistActiveCustomState();
	QString error;
	std::unique_ptr<HouseDocument> persisted;
	QVERIFY2(HouseStorage::loadHouse(houseId, persisted, error, baseDir), qPrintable(error));
	QCOMPARE(persisted->schemaVersion(), 1);
	QCOMPARE(static_cast<int>(persisted->devices().size()), 8);
	for (const DeviceState& state : states)
	{
		const QString id = idByType.value(state.type);
		const auto* placed = dynamic_cast<const DevicePlacementItem*>(persisted->findItem(id));
		QVERIFY2(placed != nullptr, qPrintable(state.type));
		QCOMPARE(placed->deviceType(), state.type);
		QCOMPARE(placed->powered(), state.powered);
		for (auto it = state.properties.constBegin(); it != state.properties.constEnd(); ++it)
		{
			QVERIFY2(
				sameValue(placed->properties().value(it.key()), it.value()),
				qPrintable(state.type + QStringLiteral(".") + it.key())
			);
		}
	}

	// Switching to the demo house and back must restore the saved custom house.
	QCOMPARE(library.selectHouse(QStringLiteral("default")), QString());
	QCOMPARE(home.activeHouseId(), QStringLiteral("default"));
	QCOMPARE(static_cast<int>(home.devices().size()), 14);
	QCOMPARE(library.selectHouse(houseId), QString());
	QCOMPARE(home.activeHouseId(), houseId);
	QCOMPARE(static_cast<int>(home.devices().size()), 8);
	QCOMPARE(
		static_cast<int>(library.activeLayout().value(QStringLiteral("devices")).toList().size()),
		8
	);
	for (const DeviceState& state : states)
	{
		const QString id = idByType.value(state.type);
		const Device* runtime = home.activeHome() ? home.activeHome()->findDevice(id) : nullptr;
		QVERIFY2(runtime != nullptr, qPrintable(state.type));
		QCOMPARE(runtime->powered(), state.powered);
		for (auto it = state.properties.constBegin(); it != state.properties.constEnd(); ++it)
		{
			QVERIFY2(
				sameValue(propertyValue(runtime, it.key()), it.value()),
				qPrintable(state.type + QStringLiteral(".") + it.key())
			);
		}
	}

	// A fresh controller pair simulates restarting the application.
	SmartHomeController restartedHome;
	HouseLibraryController restartedLibrary(&restartedHome);
	restartedLibrary.setStorageDirectory(baseDir);
	QCOMPARE(restartedLibrary.selectHouse(houseId), QString());
	QCOMPARE(restartedHome.activeHouseId(), houseId);
	QCOMPARE(static_cast<int>(restartedHome.devices().size()), 8);
	for (const DeviceState& state : states)
	{
		const QString id = idByType.value(state.type);
		const Device* runtime = restartedHome.activeHome()
			? restartedHome.activeHome()->findDevice(id) : nullptr;
		QVERIFY2(runtime != nullptr, qPrintable(state.type));
		QCOMPARE(runtime->powered(), state.powered);
		for (auto it = state.properties.constBegin(); it != state.properties.constEnd(); ++it)
		{
			QVERIFY2(
				sameValue(propertyValue(runtime, it.key()), it.value()),
				qPrintable(state.type + QStringLiteral(".") + it.key())
			);
		}
	}

	// A schemaVersion 1 house that only contains the original five device types
	// must still load, validate and run.
	const QByteArray legacyJson = QByteArray(R"JSON({
		"schemaVersion": 1,
		"id": "legacy-house",
		"name": "旧版五类设备",
		"createdAt": "2024-01-01T00:00:00",
		"updatedAt": "2024-01-01T00:00:00",
		"rooms": [
			{ "id": "legacy-room", "name": "旧居", "type": "living", "x": 0, "y": 0, "width": 6, "depth": 5, "floor": "#d9c7a3" }
		],
		"walls": [
			{ "id": "w1", "start": [0, 0], "end": [6, 0], "thickness": 0.2, "height": 2.8 },
			{ "id": "w2", "start": [6, 0], "end": [6, 5], "thickness": 0.2, "height": 2.8 },
			{ "id": "w3", "start": [6, 5], "end": [0, 5], "thickness": 0.2, "height": 2.8 },
			{ "id": "w4", "start": [0, 5], "end": [0, 0], "thickness": 0.2, "height": 2.8 }
		],
		"openings": [
			{ "id": "win1", "wallId": "w1", "type": "window", "offset": 2.4, "width": 1.2, "height": 1.2, "sill": 0.9, "name": "旧窗" },
			{ "id": "door1", "wallId": "w1", "type": "door", "offset": 4.5, "width": 0.9, "height": 2.1, "sill": 0.0, "name": "旧门" }
		],
		"devices": [
			{ "id": "legacy-light", "name": "旧灯", "type": "Light", "roomId": "legacy-room", "x": 2.0, "y": 2.0, "rotation": 0, "powered": false, "properties": { "brightness": 55, "colorTemp": 3000 } },
			{ "id": "legacy-ac", "name": "旧空调", "type": "AirConditioner", "roomId": "legacy-room", "x": 2.0, "y": 0.0, "rotation": 0, "powered": true, "attachedToId": "w1", "properties": { "temp": 26, "mode": "制热" } },
			{ "id": "legacy-curtain", "name": "旧窗帘", "type": "Curtain", "roomId": "legacy-room", "x": 3.0, "y": 0.0, "rotation": 0, "powered": true, "attachedToId": "win1", "properties": { "open": 35 } },
			{ "id": "legacy-sensor", "name": "旧传感器", "type": "Sensor", "roomId": "legacy-room", "x": 4.0, "y": 0.0, "rotation": 0, "powered": true, "attachedToId": "w1", "properties": {} },
			{ "id": "legacy-lock", "name": "旧门锁", "type": "DoorLock", "roomId": "legacy-room", "x": 4.95, "y": 0.0, "rotation": 0, "powered": true, "attachedToId": "door1", "properties": { "locked": "已解锁", "armed": "布防" } }
		]
	})JSON");
	const QString legacyPath = HouseStorage::filePathForHouse(QStringLiteral("legacy-house"), baseDir);
	QVERIFY(writeBytes(legacyPath, legacyJson));

	std::unique_ptr<HouseDocument> legacy;
	QVERIFY2(HouseStorage::loadFromFile(legacyPath, legacy, error), qPrintable(error));
	QCOMPARE(legacy->schemaVersion(), 1);
	QCOMPARE(static_cast<int>(legacy->rooms().size()), 1);
	QCOMPARE(static_cast<int>(legacy->openings().size()), 2);
	QCOMPARE(static_cast<int>(legacy->devices().size()), 5);

	const auto* legacyLight = dynamic_cast<const DevicePlacementItem*>(legacy->findItem(QStringLiteral("legacy-light")));
	QVERIFY(legacyLight != nullptr);
	QCOMPARE(legacyLight->deviceType(), QStringLiteral("Light"));
	QVERIFY(!legacyLight->powered());
	QCOMPARE(legacyLight->properties().value(QStringLiteral("brightness")).toInt(), 55);
	QCOMPARE(legacyLight->properties().value(QStringLiteral("colorTemp")).toInt(), 3000);
	const auto* legacyAc = dynamic_cast<const DevicePlacementItem*>(legacy->findItem(QStringLiteral("legacy-ac")));
	QVERIFY(legacyAc != nullptr);
	QVERIFY(legacyAc->powered());
	QCOMPARE(legacyAc->properties().value(QStringLiteral("temp")).toInt(), 26);
	QCOMPARE(legacyAc->properties().value(QStringLiteral("mode")).toString(), QStringLiteral("制热"));
	const auto* legacyCurtain = dynamic_cast<const DevicePlacementItem*>(legacy->findItem(QStringLiteral("legacy-curtain")));
	QVERIFY(legacyCurtain != nullptr);
	QVERIFY(legacyCurtain->powered());
	QCOMPARE(legacyCurtain->attachedToId(), QStringLiteral("win1"));
	QCOMPARE(legacyCurtain->properties().value(QStringLiteral("open")).toInt(), 35);
	QVERIFY(qAbs(legacyCurtain->x() - 3.0) < 1e-9);
	QVERIFY(qAbs(legacyCurtain->y()) < 1e-9);
	const auto* legacySensor = dynamic_cast<const DevicePlacementItem*>(legacy->findItem(QStringLiteral("legacy-sensor")));
	QVERIFY(legacySensor != nullptr);
	QVERIFY(legacySensor->powered());
	QCOMPARE(legacySensor->attachedToId(), QStringLiteral("w1"));
	QVERIFY(qAbs(legacySensor->x() - 4.0) < 1e-9);
	QVERIFY(qAbs(legacySensor->y()) < 1e-9);
	const auto* legacyLock = dynamic_cast<const DevicePlacementItem*>(legacy->findItem(QStringLiteral("legacy-lock")));
	QVERIFY(legacyLock != nullptr);
	QVERIFY(legacyLock->powered());
	QCOMPARE(legacyLock->attachedToId(), QStringLiteral("door1"));
	QCOMPARE(legacyLock->properties().value(QStringLiteral("locked")).toString(), QStringLiteral("已解锁"));
	QCOMPARE(legacyLock->properties().value(QStringLiteral("armed")).toString(), QStringLiteral("布防"));
	QVERIFY(qAbs(legacyLock->x() - 4.95) < 1e-9);
	QVERIFY(qAbs(legacyLock->y()) < 1e-9);

	QCOMPARE(library.selectHouse(QStringLiteral("legacy-house")), QString());
	QCOMPARE(home.activeHouseId(), QStringLiteral("legacy-house"));
	QCOMPARE(static_cast<int>(home.devices().size()), 5);
	const Device* legacyRuntime = home.activeHome()
		? home.activeHome()->findDevice(QStringLiteral("legacy-light")) : nullptr;
	QVERIFY(legacyRuntime != nullptr);
	QVERIFY(!legacyRuntime->powered());
	QCOMPARE(propertyValue(legacyRuntime, QStringLiteral("brightness")).toInt(), 55);
}

QTEST_GUILESS_MAIN(TestLayout)
#include "tst_layout.moc"
