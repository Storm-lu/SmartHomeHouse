# API 说明

界面只依赖 `controllers/SmartHomeController.h` 中的门面接口。`app/AppBootstrap.cpp` 创建控制器并以 QML 上下文属性 `homeBackend` 暴露；`qml/Main.qml` 再把它转为 `smartHome`，传给 `ControlPanel.backend`。

## 属性

| 属性 | 类型 | 通知 | 说明 |
| --- | --- | --- | --- |
| `rooms` | `QVariantList` | `stateChanged` | 每项 `{ name, devices: [...] }`；`devices` 与 `devices` 属性的元素格式相同。 |
| `devices` | `QVariantList` | `stateChanged` | 每项 `{ id, name, room, type, on, online, props }`。`props` 的每项包含 `key`、`label`、`value`、`readOnly`，可调属性还可能有 `min`、`max`、`options`。 |
| `scenes` | `QVariantList` | `stateChanged` | 每项 `{ name, enabled, runs, actions: [{ device, key, value }] }`。 |
| `logs` | `QVariantList` | `logsChanged` | 最新的操作日志在前。 |
| `types` | `QVariantList` | 常量 | 可添加的设备类型 `{ key, label }`。 |
| `logFilePath` | `QString` | 常量 | 实际使用的日志文件路径。 |

## 操作接口

所有操作均返回 `QString`：空字符串表示成功，非空字符串是可直接显示给用户的中文错误信息。失败操作通常只追加错误日志并发出 `logsChanged()`，不会修改设备状态。

### 房间与设备

| 方法 | 说明 |
| --- | --- |
| `addRoom(name)` / `removeRoom(name)` | 新增空房间 / 删除房间及其中的设备。 |
| `addDevice(roomName, type, id, name)` | 在指定房间添加设备；类型可以是 `Light`、`AirConditioner`、`Curtain`、`Sensor` 或其可用别名。 |
| `setPower(id, powered)` | 打开或关闭设备。 |
| `setValue(id, key, value)` | 修改可调属性，例如 `brightness`、`colorTemp`、`temp`、`mode`、`open`。值会按量程、枚举和只读标记校验。 |
| `setRoomPower(name, powered)` | 打开或关闭该房间内的全部设备。 |
| `setAllPower(powered)` | 打开或关闭全屋设备。 |
| `toggleRoomLight(name)` / `roomLit(name)` | 切换房间内光源的开关状态 / 查询该房间是否有开启的光源；后者供 `Main.qml` 同步 3D 点光源。 |
| `describe(id)` / `describeRoom(name)` / `describeHome()` | 返回单设备 / 单房间 / 全屋的中文状态文本。 |

### 场景

| 方法 | 说明 |
| --- | --- |
| `addScene(name)` | 添加默认启用的空场景；名称为空或重名时返回错误。 |
| `setSceneEnabled(name, enabled)` | 启用或禁用一个场景。禁用的场景不能执行，运行次数不变。 |
| `addAction(sceneName, deviceId, key, value)` | 为场景添加动作；`on` 动作接受开/关，数值动作按设备属性校验。 |
| `runScene(name)` | 依次执行场景动作并递增运行次数；个别动作失败时仍继续其余动作，最终返回首个错误且记录日志。 |

### 统计、日志与持久化

| 方法 | 说明 |
| --- | --- |
| `statistics()` | 返回“开启设备数 / 各房间开启数 / 场景执行次数”的多行文本。控制器的 `scenes` 变更同样通过 `stateChanged` 通知。 |
| `save(path)` | 将房间、设备、场景写入 JSON 文件；路径为空会报错，父目录不存在时会尝试创建，无法写入会返回原因。 |
| `load(path)` | 读取并完整校验 JSON；校验失败或文件缺失时保持当前状态不变。成功加载会替换当前模型并发出 `stateChanged`、`logsChanged`。 |

## 信号

- `stateChanged()`：成功操作导致房间、设备、场景或运行次数变化时发出。
- `logsChanged()`：新的成功/失败日志追加后发出。

`LogPage.qml` 的统计文本通过监听 `stateChanged` 主动刷新；设备、房间和场景列表由对应的 `NOTIFY stateChanged` 绑定自动更新。

## 日志文件

默认日志路径优先使用 `SMART_HOME_LOG_FILE`，其次依次探测 Qt 的 `AppDataLocation`、`AppLocalDataLocation`、可执行文件目录和当前目录下的 `logs/operations.log`，选择第一个可写位置。日志写入失败不会阻止内存中的主要操作。
