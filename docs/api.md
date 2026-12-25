# API 说明

界面只依赖 `controllers/SmartHomeController.h` 中的门面接口。`app/AppBootstrap.cpp` 创建控制器并以 QML 上下文属性 `homeBackend` 暴露；`qml/Main.qml` 再将其传给 `ControlPanel.backend`。

## 属性

| 属性 | 类型 | 通知 | 说明 |
| --- | --- | --- | --- |
| `rooms` | `QVariantList` | `stateChanged` | 每项 `{ name, devices: [...] }`。 |
| `devices` | `QVariantList` | `stateChanged` | 每项 `{ id, name, room, type, on, online, props }`。`props` 每项含 `key`、`label`、`value`、`readOnly`，并按类型带 `min`/`max` 或 `options`。 |
| `scenes` | `QVariantList` | `stateChanged` | 每项 `{ name, enabled, runs, actions: [{ device, key, value }] }`。 |
| `logs` | `QVariantList` | `logsChanged` | 最新操作日志在前。 |
| `types` | `QVariantList` | 常量 | 5 种可添加设备类型：`Light`、`AirConditioner`、`Curtain`、`Sensor`、`DoorLock`。 |
| `logFilePath` | `QString` | 常量 | 实际使用的日志文件路径。 |

## 操作接口

所有操作均返回 `QString`：空字符串表示成功，非空字符串为可直接展示的中文错误原因。失败时只记录错误日志并发出 `logsChanged()`，不修改设备状态。

### 房间与设备

| 方法 | 说明 |
| --- | --- |
| `addRoom(name)` / `removeRoom(name)` | 新增空房间 / 删除房间及其中的全部设备。 |
| `addDevice(roomName, type, id, name)` | 添加设备；类型支持 `Light`、`AirConditioner`、`Curtain`、`Sensor`、`DoorLock` 及常见别名。 |
| `removeDevice(id)` | 按唯一 ID 删除单台设备；不存在或为空时返回错误。 |
| `setPower(id, powered)` | 开启或关闭设备（对 `DoorLock` 仅切换安防模块电源，不会解锁门锁）。 |
| `setValue(id, key, value)` | 设置设备属性：`brightness`、`colorTemp`、`temp`、`mode`、`open`、`locked`（`已上锁`/`已解锁`）、`armed`（`布防`/`撤防`）。 |
| `setRoomPower(name, powered)` / `setAllPower(powered)` | 批量开关房间 / 全屋设备。 |
| `toggleRoomLight(name)` / `roomLit(name)` | 切换房间内光源开关 / 查询房间是否有亮灯。 |
| `describe(id)` / `describeRoom(name)` / `describeHome()` | 返回单设备 / 单房间 / 全屋中文状态摘要。 |

### 场景、统计与持久化

| 方法 | 说明 |
| --- | --- |
| `addScene(name)` / `setSceneEnabled(name, enabled)` | 创建自定义场景 / 启用或禁用场景。 |
| `addAction(sceneName, deviceId, key, value)` | 校验并向场景追加动作。 |
| `runScene(name)` | 执行场景全部动作并累加执行次数；单动作失败不阻断其余动作，返回首个错误。 |
| `statistics()` | 返回开启设备数、各房间开启数与场景执行总次数。 |
| `save(path)` / `load(path)` | 将房间、设备（含 `DoorLock`）与场景保存/加载为 JSON；加载校验失败时保留原状态。 |

## 信号

- `stateChanged()`：成功操作导致房间、设备、场景或运行次数变化时发出。
- `logsChanged()`：新的成功或错误日志追加后发出。
