# 架构说明

## 目录分工

- `app/`：应用入口与启动生命周期；`AppBootstrap` 创建 `SmartHomeController`，并以 `homeBackend` 暴露给 QML。
- `core/`：领域模型与业务规则。
  - `core/devices/base/Device.*`：设备抽象基类，统一 ID、名称、所属房间、供电状态、属性校验和描述。
  - `core/devices/lighting|climate|curtains|sensors/`：`Light`、`AirConditioner`、`Curtain`、`Sensor` 四种派生设备。
  - `core/devices/DeviceFactory.*`：按类型关键字创建派生设备，并列出可添加的类型。
  - `core/rooms/Room.*`：房间设备集合、整间供电和房间状态描述。
  - `core/home/Home.*`：全屋设备查找、房间增删、设备动作执行和状态描述。
  - `core/scenes/Scene.*`：场景动作、启用状态、执行次数和 `QVariantMap` 序列化。
  - `core/logging/LogBook.*`：带时间戳的内存操作日志。
- `infrastructure/persistence/ConfigStorage.*`：配置文件的 JSON 校验、读写和加载失败时的原状态保护。
- `controllers/SmartHomeController.*`：QML 与领域层之间的外观层，集中提供属性、操作接口和 `stateChanged` / `logsChanged` 通知。
- `qml/`：启动动画、3D 户型视图和界面组件。
- `tests/tst_smarthome.cpp`：基于 Qt Test 的控制器、设备、房间、场景、存储和信号测试。

## 控制面板

控制面板位于 `qml/components/controlpanel/`，采用一个根组件加五个独立页面的拆分，便于单独维护。

```
qml/components/controlpanel/
├── ControlPanel.qml  # 右侧 Drawer、标题栏、TabBar、StackLayout、提示信息和底部快捷按钮
├── DevicePage.qml    # 搜索、设备卡片、属性控件、添加设备
├── RoomPage.qml      # 房间卡片、整间开关/查询/删除、添加房间、全屋报告
├── ScenePage.qml     # 预置场景启停/执行、添加场景、添加动作
├── LogPage.qml       # 实时统计与操作日志
└── StoragePage.qml   # 配置路径、保存/加载、退出程序
```

- `ControlPanel.qml` 使用 `Drawer { edge: Qt.RightEdge; width: 430; modal: false; dim: false }`，打开时仍能看到并操作左侧 3D 户型。
- `Main.qml` 引入 `components/controlpanel`，把原来的右上角入口替换为 `☰ 控制面板`；所有页面统一通过 `root.backend` 调用 `SmartHomeController`，错误或“✓ 操作成功”显示在底部提示区。
- `Main.qml` 新增 `smartHome: homeBackend`、`syncLamps()` 和 `Connections { target: win.smartHome; function onStateChanged() { win.syncLamps() } }`。每次控制器状态变化时，按房间调用 `roomLit()` 重算 `lamps`，从而让 3D 点光源跟随面板里的设备状态。
- `currentRoom` 由户型视图底部的房间选择传入；抽屉底部据此显示“某房间 开/关灯”，并调用 `toggleRoomLight()`。原悬浮在场景上方的开关已由抽屉底部的一排按钮接管。
- `LogPage.qml` 监听控制器的 `stateChanged` 并重新获取 `statistics()`，避免统计数据停留在首次显示的旧值；日志文本本身由 `logs` 属性绑定实时刷新。
- `RoomPage.qml` 使用单列卡片布局适配 430 逻辑像素的抽屉宽度；每个房间一行标题和一行四个操作按钮，避免窄容器中文字被挤掉。
- QML 文件使用 `pragma ComponentBehavior: Bound` 和 `required property`，让 Repeater/ListView 委托中的外部引用静态可查，`qmllint` 无警告。

## 数据流

1. 用户操作某个面板控件，调用 `SmartHomeController` 的 `Q_INVOKABLE` 方法。
2. 控制器调用 `Home` / `Room` / `Device` / `Scene` 执行实际校验和状态变更。
3. 成功时追加一条日志，发出 `stateChanged()` 与 `logsChanged()`；失败时只写入错误日志并发 `logsChanged()`，不改变设备状态。
4. QML 重新求值 `devices`、`rooms`、`scenes`、`logs` 和统计等绑定；`Main.qml` 同步重算 3D 场景的 `lamps`。
5. 保存/加载通过 `ConfigStorage` 处理 JSON；加载先在临时对象上完成验证，失败不会破坏当前状态。
