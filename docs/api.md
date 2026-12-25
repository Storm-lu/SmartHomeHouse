# API 说明

界面通过 `app/AppBootstrap.cpp` 注入的 3 个 QML 上下文属性与 C++ 后端交互：
- `homeBackend`（`SmartHomeController`）：当前活动房屋的设备、房间、场景与日志控制。
- `houseLibrary`（`HouseLibraryController`）：「我的房屋」列表、增删改查、导入/导出与房屋切换。
- `houseEditor`（`HouseEditorController`）：2D 平面图编辑器会话、命令栈、吸附校验与草稿恢复。

---

## 1. `SmartHomeController`（`homeBackend`）

### 属性

| 属性 | 类型 | 通知 | 说明 |
| --- | --- | --- | --- |
| `rooms` | `QVariantList` | `stateChanged` | 每项 `{ name, devices: [...] }`。 |
| `devices` | `QVariantList` | `stateChanged` | 每项 `{ id, name, room, type, on, online, props }`。 |
| `scenes` | `QVariantList` | `stateChanged` | 每项 `{ name, enabled, runs, actions: [{ device, key, value }] }`。 |
| `logs` | `QVariantList` | `logsChanged` | 最新操作日志在前。 |
| `types` | `QVariantList` | 常量 | 5 种可添加设备类型：`Light`、`AirConditioner`、`Curtain`、`Sensor`、`DoorLock`。 |
| `logFilePath` | `QString` | 常量 | 实际使用的日志文件路径。 |
| `activeHouseId` | `QString` | `activeHouseChanged` | 当前活动房屋 ID（默认为 `"default"`）。 |
| `activeHouseName` | `QString` | `activeHouseChanged` | 当前活动房屋名称。 |
| `isDefaultHouse` | `bool` | `activeHouseChanged` | 是否处于内置默认示范户型。 |

### 操作接口

所有操作均返回 `QString`：空字符串表示成功，非空为中文错误原因。

- **房间与设备**：`addRoom(name)`、`removeRoom(name)`、`addDevice(roomName, type, id, name)`、`removeDevice(id)`、`setPower(id, powered)`、`setValue(id, key, value)`、`setRoomPower(name, powered)`、`setAllPower(powered)`、`toggleRoomLight(name)`、`roomLit(name)`、`describe(id)`、`describeRoom(name)`、`describeHome()`。
- **场景与统计**：`addScene(name)`、`setSceneEnabled(name, enabled)`、`addAction(sceneName, deviceId, key, value)`、`runScene(name)`、`statistics()`。
- **原有配置持久化**：`save(path)`、`load(path)`（保留旧 `SmartHomeHouse` JSON 格式 100% 兼容）。

---

## 2. `HouseLibraryController`（`houseLibrary`）

### 属性

| 属性 | 类型 | 通知 | 说明 |
| --- | --- | --- | --- |
| `houses` | `QVariantList` | `housesChanged` | 首项恒为内置默认房屋，其后为本地已保存房屋摘要（含 `id`, `name`, `builtIn`, `updatedAt`, `roomCount`, `deviceCount`, `valid`, `errorMessage`, `active`）。 |
| `activeHouseId` / `activeHouseName` / `isDefaultHouse` | 同 `homeBackend` | `activeHouseChanged` | 当前激活房屋状态。 |
| `activeLayout` | `QVariantMap` | `activeLayoutChanged` | 当前自定义房屋的渲染快照（`bounds`, `rooms`, `walls`, `wallSegments`, `openings`, `devices`）。 |
| `housesDirectory` | `QString` | 常量 | 本地存储目录（默认为 `QStandardPaths::AppDataLocation + "/houses"`）。 |

### 主要方法

| 方法 | 说明 |
| --- | --- |
| `refresh()` | 重新扫描本地 `houses/` 目录刷新列表。 |
| `createBlankHouse(name)` | 创建并原子保存空白房屋。 |
| `renameHouse(id, newName)` | 重命名自定义房屋（拒绝修改 `default`）。 |
| `duplicateHouse(id)` | 复制自定义房屋生成新 UUID 副本。 |
| `deleteHouse(id)` | 删除自定义房屋及其草稿（若当前正在使用则自动切回默认房屋）。 |
| `importHouse(pathOrUrl)` / `exportHouse(id, destPathOrUrl)` | 导入（ID 冲突时自动重生成）/ 导出 `.json`。 |
| `selectHouse(id)` | 校验并切换全屋至指定房屋；切回 `"default"` 时无损还原默认房屋状态。 |
| `persistActiveCustomState()` | 将当前自定义房屋的实时设备状态与场景写回本地 JSON。 |

---

## 3. `HouseEditorController`（`houseEditor`）

### 属性

- 会话状态：`active`、`houseId`、`houseName`、`dirty`、`hasDraftRecovery`。
- 撤销/重做：`canUndo`、`canRedo`、`undoDescription`、`redoDescription`。
- 工具与选中：`activeTool`（`select`/`room`/`wall`/`door`/`window`/`device`）、`pendingRoomType`、`pendingDeviceType`、`selectedId`、`selectedItem`。
- 实时数据：`layout`（含 `wallSegments` 3D 自动分段）、`validationIssues`、`roomTypeOptions`、`deviceTypeOptions`。

### 主要方法

- **生命周期**：`openHouse(id)`、`openNewHouse(name)`、`closeEditor()`、`restoreDraft()`、`discardDraft()`、`save()`、`renameHouse(newName)`。
- **绘制与编辑（全部经 `CommandHistory` 支持撤销/重做）**：`addRoomRect(x, y, w, d, name, type)`、`addWallSegment(x1, y1, x2, y2)`、`addOpeningAt(kind, x, y)`、`addDeviceAt(deviceType, x, y)`、`moveItemTo(id, x, y, merge)`、`moveWallEndpoint(wallId, isEnd, x, y, merge)`、`slideOpeningTo(openingId, x, y, merge)`、`nudgeSelected(dx, dy)`、`updateProperty(id, key, value)`、`duplicateSelected()`、`deleteSelected()`、`deleteItem(id)`。
- **历史与辅助**：`undo()`、`redo()`、`snapPoint(x, y, radius)`、`previewOpeningAt(...)`、`previewDeviceAt(...)`、`hitTest(x, y)`、`canActivateCurrentHouse()`。
- **信号**：`statusMessage(message, isError)`、`activeChanged()`、`documentChanged()`、`stateChanged()`、`toolChanged()`、`selectionChanged()`、`draftChanged()`。
