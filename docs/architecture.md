# 架构说明

完整的目录树、依赖方向与构建产物说明见 [项目结构说明](project_structure.md)。

## 目录分工

- `app/`：应用入口、启动引导与 GUI 音效层。
  - `AppBootstrap` 创建 `StartupFlow`；`StartupFlow` 先加载独立的 `Splash` 窗口，再按真实启动阶段创建 `SmartHomeController`、`HouseLibraryController`、`HouseEditorController`、`SkySettings` 与 `SoundManager`，注入 QML 上下文与初始属性；等主窗口画出首帧后，以约 320 ms 交叉淡入并发出交接信号。
  - `app/StartupFlow.*`：两个 QQuickWindow 的生命周期、`QQmlApplicationEngine`、真实启动阶段（读取配置 / 注册设备类型 / 载入户型 / 初始化音频 / 构建三维场景 / 就绪）、跳过等待、跨淡交接、焦点保护与设置页重播。
  - `app/audio/`：基于 `Qt6::Multimedia` 的 `SoundManager`，预加载内嵌在 `:/sounds/` 的真实录音 WAV；UI、设备与场景共 27 个音效 ID（对应 28 个 WAV 文件，亮度刻度复用滑块刻度素材），提供三套轮换轻触音、每声源冷却与 80 ms 滑块节流、并发声部上限、空调风机与窗帘电机的循环渐入/渐出、静音或音量归零立即终止、后端关机时的循环清理、音量记忆及无音频设备时的静默降级。节目类声音仅在用户操作成功后触发，数据载入、界面刷新和动画不发声。素材来源与许可见 `resources/sounds/CREDITS.md`。
- `core/`：领域模型与业务规则（`smarthome_core`，**仅依赖 `Qt6::Core`**，不使用 `QColor` / `QVector3D` / `QPolygonF` / `QUndoStack`）。
  - `core/devices/`：抽象基类 `Device`、5 种派生设备（`Light`、`AirConditioner`、`Curtain`、`DoorLock`、`Sensor`）及 `DeviceFactory`。
  - `core/rooms/Room.*`：房间运行时设备集合、添加/移除设备、整间供电与状态描述。
  - `core/home/Home.*`：全屋运行时设备/房间查找与增删、动作执行与状态描述。
  - `core/scenes/Scene.*`：场景动作、启用状态、执行次数与序列化。
  - `core/logging/LogBook.*`：带时间戳的内存与文件操作日志。
  - `core/layout/`（自定义房屋空间与编辑领域模型）：
    - `LayoutTypes.h`：`LayoutPoint`、`LayoutRect`、`WallProjection`、`WallSegment3D`、`ValidationIssue`、`HouseSummary` 及默认常量。
    - `LayoutItem.*`：抽象空间元素基类，封装 ID/名称/坐标/旋转并声明多态契约。
    - `RoomItem.*` / `WallItem.*` / `OpeningItem.*` / `DevicePlacementItem.*`：具体布局元素子类（`RoomItem` 避免与 `core/rooms/Room.h` 重名）。
    - `LayoutItemFactory.*`：按类型键创建或从 JSON 反序列化具体 `LayoutItem`。
    - `HouseDocument.*`：聚合根，负责共享墙计算、门窗墙体自动分段（`splitWallSegments`）、`schemaVersion` 校验以及与运行时 `Home`/`Scene` 互转。
    - `LayoutValidator.*`：启用前完整校验与编辑时实时放置校验。
    - `commands/LayoutCommand.*` 与 `commands/CommandHistory.*`：经典命令模式实现撤销/重做栈、相邻拖拽合并与脏状态跟踪。
- `infrastructure/persistence/`：
  - `ConfigStorage.*`：原有默认配置/单文件 JSON 读写与校验（100% 兼容旧格式）。
  - `HouseStorage.*`：自定义房屋原子存储（`QSaveFile` 写盘至 `AppDataLocation/houses/*.json`）、`.drafts/` 自动恢复草稿、导入/导出、损坏与高版本文件中文报错保护，以及内置 `default` 只读防护。
- `controllers/`：QML 与领域层之间的外观层（同样仅链接 `Qt6::Core`）。
  - `SmartHomeController.*`：主控制面板外观层，支持内置默认房屋与自定义房屋双槽无损切换。
  - `HouseLibraryController.*`：管理「我的房屋」列表、增删改查、导入/导出、启用前校验及设备状态防抖回写。
  - `HouseEditorController.*`：2D 编辑器控制器，驱动命令栈、草稿定时自动保存、吸附与实时校验。
- `qml/`：工业 CAD 风格“蓝图 → 实景”启动画面、默认与自定义 2D/3D 视图、设计令牌、图标库、基础控件、设备卡片、控制面板与编辑器 UI。
- `tests/`：
  - `tst_smarthome.cpp`：控制器、5 类设备、删除设备、房间、场景、存储与信号测试（10 项通过）。
  - `tst_layout.cpp`：布局模型、工厂、共享墙、墙体分段、校验、命令模式、原子存储与端到端切换测试（10 项通过）。

## QML 模块结构

```text
qml/
├── Main.qml                                  # 默认 3D/2D 视图 + 自定义房屋条件切换 + 窗口未保存拦截
├── Splash.qml                                # 独立无边框 Splash：淡入、蓝图→实景擦除、状态与进度、点击/按键跳过
├── house.js                                  # 内置默认示范户型几何数据（只读，保持原样）
├── theme/                                    # 单例 Theme / Icons 与矢量 SvgIcon
└── components/
    ├── common/                               # 驾驶舱通用控件（≥40×40 热区、统一焦点环与 Tooltip）
    ├── devices/                              # DeviceCardBase + DeviceCardFactory + 5 类专属设备卡
    ├── controlpanel/                         # 440 px 右侧抽屉（左缘附随 `+` 自定义房屋按钮）与 4 个分页
    ├── house/
    │   └── MyHousesDialog.qml                # 「我的房屋」管理弹窗
    ├── editor/
    │   ├── HouseEditorOverlay.qml            # 全屏编辑器外壳（顶栏/快捷键/草稿恢复/退出确认）
    │   ├── EditorPalette.qml                 # 左侧工具栏（选择/房间/墙/门/窗/设备）
    │   ├── EditorCanvas2D.qml                # 顶视 2D 网格吸附画布
    │   └── EditorInspector.qml               # 右侧属性检查器与实时校验问题列表
    └── customhouse/
        ├── CustomHouseScene3D.qml            # 数据驱动 3D 渲染（主界面与编辑器预览共用）
        └── CustomHousePlan2D.qml             # 主界面自定义房屋 2D 平面图
```

## 关键设计决策

- **默认房屋绝对只读**：默认房屋几何（`house.js`）与初始设备（`seedDemo()`）原封不动保留；每次启动固定加载默认房屋；`HouseStorage` 在底层拒绝覆盖或删除 ID 为 `default` 的文件。
- **双槽状态隔离**：`SmartHomeController` 在切去自定义房屋时暂存 `m_defaultHome` / `m_defaultScenes`，切回后无损还原默认房屋状态。
- **无 CSG 墙体门窗切口**：由 `HouseDocument::splitWallSegments` 在 C++ 层将含门窗的墙切分为实墙、窗台下段、过梁上段与门窗扇，QML 仅用 `Repeater3D` 绘制。
- **实时光源数量上限控制**：`CustomHouseScene3D` 将实时 `PointLight` 限制为最多 8 个（优先分配给当前亮灯房间），其余状态标记采用自发光材质，确保跨 GPU 驱动稳定流畅。
- **安全与防呆**：`DoorLock` 与电源开关解耦（解锁需长按 `0.9 s`）；删除房间/设备/房屋均需二次确认；批量关灯/全屋关提供 `5 s` 撤销条；编辑器退出有未保存变更时提示 `保存并退出 / 不保存 / 取消`。
