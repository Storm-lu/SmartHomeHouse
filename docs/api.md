# API 说明

两端 QML 界面通过上下文属性与 C++ 后端交互。业务对象、持久化、`SoundManager` 与 `SkySettings` 由桌面端 `app/StartupFlow` 或 Android 端 `mobile/main.cpp` 分别装配，QML 可见的对象名称保持兼容；`houseLibrary` 与 `houseEditor` 仅属于 Windows 桌面端，Android 端只使用默认示范户型与 `SmartHomeController`。

## 启动与注入接口

### Windows 桌面端

启动阶段（加载 `Splash` 前）注入的上下文属性：

- `startupState`（`StartupFlow`）：当前启动阶段、进度、跳过与重播状态，供启动页绑定。
- `windowChromeBridge`（`WindowChromeBridge`）：无边框窗口与自定义标题栏的交互桥。
- `systemAnimationsEnabled`（`bool`）：系统是否启用界面动画；`Theme.motionReduced` 据此选择常规或减弱过渡。

主界面阶段（加载 `Main.qml` 前）注入的上下文属性：

- `homeBackend`（`SmartHomeController`）：当前活动房屋的设备、房间、场景与日志控制。
- `houseLibrary`（`HouseLibraryController`）：「我的房屋」列表、增删改查、导入/导出与房屋切换。
- `houseEditor`（`HouseEditorController`）：2D 平面图编辑器会话、命令栈、吸附校验与草稿恢复。

同时，`Main.qml` 根对象带有两个由 `StartupFlow` 创建的初始属性：`soundManager`（`SoundManager`）与 `skySettings`（`SkySettings`）。

### Android 端

`mobile/main.cpp` 设置应用身份并安装共用字体后，直接向 `MobileMain.qml` 的根上下文注入：

- `homeBackend`（`SmartHomeController`）：默认全屋的设备、房间、场景与日志控制，以及配置保存/加载。
- `soundManager`（`SoundManager`）、`skySettings`（`SkySettings`）：两端共用的音频与天空效果服务。
- `mobileStorage`（`MobileStorage`）：`resolvePath(path)` 将相对配置路径解析到 `QStandardPaths::AppDataLocation`，不依赖进程工作目录。
- `startupState`（`MobileStartupFlow`）：单窗口启动叠加层的真实阶段、进度、跳过、重播与交接状态。
- `systemAnimationsEnabled`（`bool`）：Android 系统动画缩放是否大于 `0`；为 `false` 时减弱启动与界面过渡。

`MobileStartupFlow` 暴露与桌面启动页同名的 `status`、`progress`、`version`、`qtVersion` 等启动信息，并提供 `mainWindowVisible`、`active`、`applicationActive` 属性。QML 可调用 `requestSkip()`、`requestReplay()`、`playSplashCue("connect" | "ready")`、`setApplicationActive(active)` 与 `notifySplashPresented()`；`onSceneFrameReady()` 仅由 `main.cpp` 在真实场景首帧后调用。信号包括 `stateChanged`、`activeChanged`、`mainWindowVisibleChanged`、`applicationActiveChanged`、`splashShown`、`handoverStarted` 与 `handoverFinished`。最短展示约 `2600 ms`，交接淡出 `320 ms`，具体状态机见[架构说明](architecture.md)。

---

## 1. `SmartHomeController`（`homeBackend`）

### 属性

| 属性 | 类型 | 通知 | 说明 |
| --- | --- | --- | --- |
| `rooms` | `QVariantList` | `stateChanged` | 每项 `{ name, devices: [...] }`。 |
| `devices` | `QVariantList` | `stateChanged` | 每项 `{ id, name, room, type, on, online, alertActive, alertMessage, participatesInAllOff, mounting, props }`。 |
| `scenes` | `QVariantList` | `stateChanged` | 每项 `{ name, enabled, runs, actions: [{ device, key, value }] }`。 |
| `logs` | `QVariantList` | `logsChanged` | 最新操作日志在前。 |
| `types` | `QVariantList` | 常量 | 8 种可添加设备类型：`Light`、`AirConditioner`、`Curtain`、`Sensor`、`DoorLock`、`CeilingFan`、`SmartTV`、`AirPurifier`。 |
| `logFilePath` | `QString` | 常量 | 实际使用的日志文件路径。 |
| `activeHouseId` | `QString` | `activeHouseChanged` | 当前活动房屋 ID（默认为 `"default"`）。 |
| `activeHouseName` | `QString` | `activeHouseChanged` | 当前活动房屋名称。 |
| `isDefaultHouse` | `bool` | `activeHouseChanged` | 是否处于内置默认示范户型。 |

### 操作接口

除查询房间是否亮灯的 `roomLit(name)` 返回 `bool` 外，其余 `Q_INVOKABLE` 操作均返回 `QString`：空字符串表示成功，非空为中文错误原因。

- **房间与设备**：`addRoom(name)`、`removeRoom(name)`、`addDevice(roomName, type, id, name)`、`removeDevice(id)`、`setPower(id, powered)`、`setValue(id, key, value)`、`setRoomPower(name, powered)`、`setAllPower(powered)`、`toggleRoomLight(name)`、`roomLit(name)`、`describe(id)`、`describeRoom(name)`、`describeHome()`。
- **场景与统计**：`addScene(name)`、`setSceneEnabled(name, enabled)`、`addAction(sceneName, deviceId, key, value)`、`runScene(name)`、`statistics()`。
- **原有配置持久化**：`save(path)`、`load(path)`（读写 `smarthome.txt` 所使用的 `SmartHomeHouse` JSON 格式；`ConfigStorage` 会校验 `format` 与 `version == 1`，不提供旧格式迁移）。

信号：`stateChanged()`（设备、房间、场景、统计变化）、`logsChanged()`、`activeHouseChanged()`。

房屋切换由 `HouseLibraryController` 统一驱动；`activateDefaultHouse()`、`activateCustomHouse(...)` 等非 `Q_INVOKABLE` 的 C++ 接口供控制器内部调用，不直接从 QML 调用。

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
| `validateHouseForUse(id)` | 校验房屋是否满足启用条件；空字符串表示可用，否则返回一条中文错误原因。 |
| `validationIssuesForHouse(id)` | 返回用于「我的房屋」列表展示的校验问题列表；文件读取失败时返回一条 `severity = "error"`、`itemType = "file"` 的错误项。 |
| `lastCreatedHouseId()` | 最近一次新建/复制/导入所得房屋的 ID（创建失败时不会更新）。 |
| `reloadIfActive(id)` | 通知列表刷新（`housesChanged`）；若 `id` 是当前活动的自定义房屋，则重新载入该房屋。 |
| `persistActiveCustomState()` | 将当前自定义房屋的实时设备状态与场景写回本地 JSON。 |

信号：`housesChanged()`、`activeHouseChanged()`、`activeLayoutChanged()`。`setStorageDirectory(dir)` 仅用于测试隔离，不属于 QML 接口。

---

## 3. `HouseEditorController`（`houseEditor`）

### 属性

| 属性 | 类型 | 通知 | 说明 |
| --- | --- | --- | --- |
| `active` | `bool` | `activeChanged` | 编辑器会话是否打开。 |
| `houseId` / `houseName` | `QString` | `documentChanged` | 当前编辑的房屋 ID 与名称。 |
| `dirty` | `bool` | `stateChanged` | 相对上次保存/恢复点是否有未保存修改。 |
| `canUndo` / `canRedo` | `bool` | `stateChanged` | 是否可撤销 / 重做。 |
| `undoDescription` / `redoDescription` | `QString` | `stateChanged` | 下一次撤销 / 重做操作的描述。 |
| `activeTool` | `QString` | `toolChanged` | 当前工具：`select`、`room`、`wall`、`door`、`window`、`device`；可由 QML 写入。 |
| `pendingRoomType` / `pendingDeviceType` | `QString` | `toolChanged` | 当前待放置的房间 / 设备类型；可由 QML 写入。 |
| `selectedId` / `selectedItem` | `QString` / `QVariantMap` | `selectionChanged` | 当前选中元素 ID / 属性快照；`selectedId` 可由 QML 写入。 |
| `layout` | `QVariantMap` | `documentChanged` | 实时布局快照，含 3D 自动分段 `wallSegments`。 |
| `validationIssues` | `QVariantList` | `documentChanged` | 实时校验问题列表，每项含严重度、元素信息与中文提示。 |
| `hasDraftRecovery` | `bool` | `draftChanged` | 是否存在可恢复的自动保存草稿。 |
| `roomTypeOptions` / `deviceTypeOptions` | `QVariantList` | 常量 | 可选房间类型 / 设备类型及显示名称。 |
| `pendingOperation` | `QString` | `pendingChanged` | 未提交预览的类型：空串、`room`、`wall`、`move`、`endpoint` 或 `opening`。 |
| `pendingGeometry` | `QVariantMap` | `pendingChanged` | 当前未提交草稿/拖拽预览的几何快照，供 2D 画布叠加绘制。 |

### 主要方法

- **生命周期**：`openHouse(id)`、`openNewHouse(name)`、`closeEditor()`、`restoreDraft()`、`discardDraft()`、`save()`、`renameHouse(newName)`。
- **绘制与编辑（全部经 `CommandHistory` 支持撤销/重做）**：`addRoomRect(x, y, w, d, name, type)`、`addWallSegment(x1, y1, x2, y2)`、`addOpeningAt(kind, x, y)`、`addDeviceAt(deviceType, x, y)`、`moveItemTo(id, x, y, merge)`、`moveWallEndpoint(wallId, isEnd, x, y, merge)`、`slideOpeningTo(openingId, x, y, merge)`、`nudgeSelected(dx, dy)`、`updateProperty(id, key, value)`、`duplicateSelected()`、`deleteSelected()`、`deleteItem(id)`。
- **未提交草稿与拖拽预览**：先调用 `begin*`/`update*` 更新预览，再调用 `commit*` 提交为命令；预览期间不改写撤销栈，`pendingGeometry` 与 `pendingChanged` 随预览同步更新。

| 方法 | 返回值 | 说明 |
| --- | --- | --- |
| `beginRoomDraft(x, y)` / `updateRoomDraft(x, y)` | `bool` | 开始 / 更新矩形房间草稿；`update` 仅在房间草稿进行中返回 `true`。 |
| `commitRoomDraft()` | `QString` | 提交矩形房间草稿；无房间草稿时返回空串（不执行操作），否则返回添加房间的错误结果。 |
| `beginWallDraft(x, y)` / `updateWallDraft(x, y, freeAngle = false)` | `bool` | 开始 / 更新墙段草稿；`freeAngle` 为 `false` 时约束为水平或垂直。 |
| `commitWallDraft()` | `QString` | 提交当前墙段草稿；成功后以吸附后的终点作为下一段起点，支持链式画墙。 |
| `beginItemDrag(id, x, y)` / `beginWallEndpointDrag(wallId, isEnd)` | `QString` | 捕获元素或墙端点的拖动前快照；空串成功，非空为错误原因。 |
| `updateItemDrag(x, y)` | `QString` | 移动草稿中的元素、门窗或墙端点并校验；无效位置返回错误说明。 |
| `commitItemDrag()` | `QString` | 将有效预览提交为移动/调整墙体的可撤销命令；未移动或拖动后还原时不产生历史记录。 |
| `cancelPendingOperation()` | `bool` | 放弃当前未提交预览并恢复原元素，不影响已提交编辑；若没有预览但当前不是选择工具，则退出到 `select`。有处理时返回 `true`。 |

- **历史与辅助**：`undo()` / `redo()` 返回 `bool`；`snapPoint(x, y, radius = 0.25)`、`previewOpeningAt(kind, x, y, ignoreId = "")`、`previewDeviceAt(deviceType, x, y, preferredRoomId = "", preferredRotation = -1.0)` 返回 `QVariantMap`；`hitTest(x, y)` 返回命中的元素 ID（无命中为空串）；`canActivateCurrentHouse()` 返回 `bool`。
- `previewDeviceAt(...)` 返回 `{ valid, reason, x, y, rotation, roomId, roomName, attachedToId, mounting }`。壁挂设备（空调、温度传感器、电视）吸附到 0.75 m 内最近墙体：`x` / `y` 为墙中线投影点，`rotation` 保证设备局部 X 轴沿墙、正面（3D 局部 +Z）朝向房间；共享墙优先按指针所在侧选择房间，指针位于墙中线或重新载入时通过 `preferredRoomId` / `preferredRotation` 保持原有房间侧。
- **信号**：`statusMessage(message, isError)`、`activeChanged()`、`documentChanged()`、`stateChanged()`、`toolChanged()`、`selectionChanged()`、`draftChanged()`、`pendingChanged()`。

`setStorageDirectory(dir)` 仅用于测试隔离；`cancelPendingOperation()` 在无未完成操作且已处于 `select` 时返回 `false`。

---

## 4. `SoundManager`（`soundManager`）

`SoundManager` 通过 `QML_NAMED_ELEMENT(SoundManager)` 暴露给 QML，但不能在 QML 中直接实例化；实例由 `StartupFlow` 或 `mobile/main.cpp` 创建，桌面端作为主窗口初始属性注入，Android 端作为根上下文属性注入。音效枚举以 `SoundManager.Click`、`SoundManager.AcFan` 等形式访问。

### 属性

| 属性 | 类型 | 通知 | 说明 |
| --- | --- | --- | --- |
| `volume` | `qreal` | `volumeChanged` | 主音量，写入值会钳制在 `0.0`–`1.0` 并持久化，默认约 `0.80`。 |
| `muted` | `bool` | `mutedChanged` | 静音开关，默认 `false`；开启后立即停止正在播放的单次音与循环音并持久化。 |
| `available` | `bool` | 常量 | 是否存在可用的音频输出；不可用时所有播放调用安全地忽略。 |

### 音效 ID

`SoundId` 共 27 个，对应 28 个内嵌 WAV（部分录音在多个场景复用）：

- 界面：`Click`、`TabSwitch`、`SliderTick`、`BrightnessTick`、`EditorPlace`、`EditorUndo`、`DrawerOpen`、`DrawerClose`、`ViewSwitch`、`SceneOn`、`SceneOff`、`Success`、`Error`。
- 设备：`LightOn`、`LightOff`、`AcBeep`、`AcFan`、`CurtainMotor`、`DoorLock`、`DoorUnlock`、`KeypadArm`、`KeypadDisarm`、`Relay`。
- 场景：`SceneHome`、`SceneAway`、`SceneSleep`、`SceneMovie`。

### 操作接口

| 方法 | 说明 |
| --- | --- |
| `play(SoundId id)` | 按分类增益播放单次音。同一音效 ID 默认限制 `60 ms` 冷却（滑块刻度为 `80 ms`），最多同时 `4` 个有效声部；静音、音量为 `0` 或无音频输出时忽略。 |
| `stop(SoundId id)` | 停止对应单次音；若传入循环音 ID，则立即终止循环并取消延迟启动。 |
| `startLoop(SoundId id, int durationMs = 0, int delayMs = 0)` | 仅 `AcFan` 与 `CurtainMotor` 为循环音，其他 ID 会退化为 `play(id)`。`delayMs > 0` 时延迟开始；`durationMs == 0` 表示持续循环，正值会在该时长后淡出结束。静音、音量为 `0` 或不可用时不会开始。 |
| `stopLoop(SoundId id)` | 对循环音取消延迟启动并淡出停止；对非循环音无效果。 |
| `syncLoopState(SoundId id, bool shouldPlay)` | 用于设备状态同步：`shouldPlay` 为 `false` 时淡出停止该循环；为 `true` 时不主动启动，避免界面重绑或状态恢复时误响。 |
| `setVolume(qreal volume)` | 设置并持久化主音量，自动钳制到 `0.0`–`1.0`；降至 `0` 会立即停止所有正在播放及待启动的循环音，之后调高音量不会恢复旧循环。 |
| `setMuted(bool muted)` | 设置并持久化静音状态；开启时立即停止所有循环与单次音。 |

播放时会优先尝试从可执行文件同目录的 `sounds/<相对路径>` 读取同名 WAV 覆盖内嵌资源，若文件不存在或不可读则回退到 `qrc:/sounds/`。音量与静音通过 `QSettings` 复用应用设置保存。

---

## 5. `SkySettings`（`skySettings`）

`SkySettings` 同样由 `StartupFlow` 或 `mobile/main.cpp` 创建，桌面端作为 `Main.qml` 初始属性、Android 端作为根上下文属性注入；不能在 QML 中直接创建。它只持久化天空效果偏好，不负责渲染。

| 属性 | 类型 | 通知 | 说明 |
| --- | --- | --- | --- |
| `meteorShowerEnabled` | `bool` | `meteorShowerEnabledChanged` | 夜间流星雨开关，默认开启，写入后立即持久化。 |
| `snowfallEnabled` | `bool` | `snowfallEnabledChanged` | 冬季飘雪开关；首次运行且尚无保存值时，仅在 12 月至次年 2 月默认开启，其余月份默认关闭；用户手动修改后始终以保存值为准。 |

---

## 6. 天空效果 QML 类型

以下类型由 `app/sky/` 注册，供桌面 `Main.qml` 与 Android `MobileMain.qml` 中的 2D/3D 场景使用；它们只操作场景图节点，不依赖控制器。

### `SkyEffectItem`

`SkyEffectItem` 是天空效果项的公共基类（`QML_ANONYMOUS`），封装活跃状态、暂停状态、淡入淡出时长与效果透明度。

| 属性/方法 | 类型 | 说明 |
| --- | --- | --- |
| `active` | `bool` | 效果是否加入渲染；改变后会启动淡入或淡出。 |
| `paused` | `bool` | 为 `true` 时停止粒子/流星更新并保留当前场景图状态。 |
| `fadeDuration` | `int` | 淡入淡出时长（毫秒），默认 `600 ms`。 |
| `effectOpacity` | `qreal`（只读） | 当前淡入淡出透明度，范围 `0.0`–`1.0`。 |
| `advance(qreal seconds)` | 函数 | 手动推进淡入淡出计时，主要用于确定性测试。 |

### `MeteorShowerItem`

夜间流星雨渲染项。`meteorCount` 为只读属性，表示当前活跃流星数；同时活跃的流星最多 `3` 颗，通常每 `2`–`6 s` 随机出现一颗，并会每隔约 `48`–`72 s` 触发一次三颗连发的流星雨爆发。随机种子可注入，便于测试。

### `SnowfallItem`

冬季飘雪渲染项。`flakeCount` 为只读属性，表示当前雪花数，最多约 `300` 片（1920×1080 下约 `200` 片）。`pointerMoved(qreal x, qreal y)` 让靠近指针的雪花产生扰动，`clearPointer()` 清除该扰动；随机种子可注入，便于测试。
