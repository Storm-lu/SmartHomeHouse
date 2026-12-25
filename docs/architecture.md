# 架构说明

## 目录分工

- `app/`：应用入口、启动引导与 GUI 音效层。
  - `AppBootstrap` 创建 `SmartHomeController` 与 `SoundManager`，暴露给 QML。
  - `app/audio/`：基于 `Qt6::Multimedia` 的 `SoundManager` 与 `SoundSynthesizer`（含 12 种音效、节流与无设备静默降级）。
- `core/`：领域模型与业务规则（`smarthome_core`，仅依赖 `Qt6::Core`）。
  - `core/devices/base/Device.*`：设备抽象基类，统一 ID、名称、房间、供电/在线状态、属性描述与动作校验。
  - `core/devices/lighting|climate|curtains|security|sensors/`：`Light`、`AirConditioner`、`Curtain`、`DoorLock`、`Sensor` 五种派生设备。
  - `core/devices/DeviceFactory.*`：按类型关键字创建派生设备，并列出可添加类型。
  - `core/rooms/Room.*`：房间设备集合、添加/移除设备、整间供电与状态描述。
  - `core/home/Home.*`：全屋设备/房间查找与增删、设备动作执行与状态描述。
  - `core/scenes/Scene.*`：场景动作、启用状态、执行次数与序列化。
  - `core/logging/LogBook.*`：带时间戳的内存与文件操作日志。
- `infrastructure/persistence/ConfigStorage.*`：配置文件的 JSON 校验、读写与加载失败原状态保护。
- `controllers/SmartHomeController.*`：QML 与领域层之间的外观层，集中暴露属性、操作接口与 `stateChanged` / `logsChanged` 通知。
- `qml/`：GPU 启动动画、2D/3D 视图、设计令牌、图标库、基础控件、设备卡片与控制面板。
- `tests/tst_smarthome.cpp`：基于 Qt Test 的控制器、5 类设备、删除设备、房间、场景、存储与信号测试。

## QML 模块结构

```text
qml/
├── Main.qml                             # 3D 剖面视图 / 2D 蓝图 / 双向拾取联动 / 视角防遮挡
├── Splash.qml                           # GPU 矢量蓝图启动动画（QtQuick.Shapes，支持跳过与重播）
├── house.js                             # 固定户型墙体、门窗、家具与房间坐标数据
├── theme/
│   ├── Theme.qml                        # 单例设计令牌（色彩、WCAG 对比度、字号、间距、动效）
│   ├── Icons.qml                        # 单例 24×24 SVG 线条图标路径库
│   └── SvgIcon.qml                      # 基于 Shape + PathSvg 的矢量图标组件
└── components/
    ├── common/                          # 驾驶舱通用控件（≥40×40 热区、统一焦点环与 Tooltip）
    │   ├── CockpitButton.qml
    │   ├── CockpitSwitch.qml
    │   ├── CockpitField.qml
    │   ├── CockpitCombo.qml
    │   └── CockpitSlider.qml
    ├── devices/                         # 可复用设备卡片与类型工厂
    │   ├── DeviceCardBase.qml
    │   ├── DeviceCardFactory.qml
    │   ├── LightCard.qml
    │   ├── AcCard.qml
    │   ├── CurtainCard.qml
    │   ├── SensorCard.qml
    │   └── DoorLockCard.qml
    └── controlpanel/                    # 440 px 右侧抽屉与 4 个分页
        ├── ControlPanel.qml
        ├── DevicePage.qml
        ├── ScenePage.qml
        ├── LogPage.qml
        ├── SettingsPage.qml
        ├── RoomPage.qml                 # 嵌入 SettingsPage -> 空间管理
        └── StoragePage.qml              # 嵌入 SettingsPage -> 存储与系统
```

## 关键设计决策

- **无 `QQuickWidget` 开销**：项目本身为纯 Qt Quick + Qt Quick 3D，直接以 `Drawer` 叠加在 `View3D` 之上，抽屉开合时通过 `PerspectiveCamera.x` 与 2D `Transform.Translate` 平滑左移避让，零 FBO 重建开销。
- **单一主题源**：所有颜色、字号（下限 `13 px`）、圆角、间距与动效集中于 `Theme.qml`，错误文字使用专用 `alarmText` 保证全表面对比度 ≥ `4.5:1`。
- **真实数据原则**：统计页与趋势线仅展示后端真实状态与运行时采样，不伪造功耗或随机历史曲线。
- **安全与防呆**：`DoorLock` 与电源开关解耦（“全屋关”不会解锁门锁）；解锁需长按 `0.9 s`；删除房间/设备均需二次确认；批量关灯/全屋关提供 `5 s` 撤销条。
