# 架构说明

相关文档：[项目结构说明](project_structure.md) · [API 说明](api.md) · [用户手册](user_manual.md) · [移动端文档入口](../mobile-docs/README.md)。完整的目录树、依赖方向与构建产物说明见项目结构说明；Android 的构建、签名与验证状态见 [Android 构建运行指南](../mobile-docs/ANDROID_BUILD.md) 与 [功能对齐清单](../mobile-docs/PARITY_CHECKLIST.md)。

本文覆盖 Windows 桌面端、Android 移动端与两端共享的核心层。桌面端与 Android 端共用同一套 C++ 领域模型、控制器、持久化、字体、音效与天空效果，但各自拥有独立的应用入口、启动协调、界面和包；Android 端不是桌面窗口的裁剪版本，而是在单窗口中重新实现的竖屏触控界面。

## 目录分工

- `app/`：桌面应用入口、启动引导、字体与系统动效适配，以及两端复用的字体、GUI 音效与天空效果层。
  - `AppBootstrap` 创建 `StartupFlow`；`StartupFlow` 在启动早期注入启动状态、窗口交互桥与系统动效偏好并加载独立的 `Splash` 窗口，再按真实启动阶段先创建 `SkySettings`，随后创建 `SmartHomeController`、`HouseLibraryController`、`HouseEditorController` 与 `SoundManager`，最后注入控制器上下文和主窗口初始属性；等主窗口画出首帧后，以约 320 ms 交叉淡入并发出交接信号。
  - `app/StartupFlow.*`：两个 QQuickWindow 的生命周期、`QQmlApplicationEngine`、真实启动阶段（读取配置 / 注册设备类型 / 载入户型 / 初始化音频 / 构建三维场景 / 就绪）、跳过等待、跨淡交接、焦点保护与设置页重播。
  - `app/UiFonts.*` 与 `app/SystemMotion.h`：启动时通过 `QFontDatabase` 安装 Google Sans Flex 与 Noto Sans SC 并设置应用回退字体；读取 Windows 的“动画效果”辅助功能偏好，向 QML 暴露 `systemAnimationsEnabled`，供 `Theme` 在常规过渡与 100 ms 减弱过渡之间切换。
    - `UiFonts.*` 由桌面端与 Android 端共同调用；`SystemMotion.h` 只在 Windows 桌面端读取系统偏好，Android 端在 `mobile/main.cpp` 中读取系统动画缩放并注入同名的 `systemAnimationsEnabled` 属性。
  - `app/audio/`：基于 `Qt6::Multimedia` 的 `SoundManager`，预加载内嵌在 `:/sounds/` 的真实录音 WAV；UI、设备与场景共 27 个音效 ID（对应 28 个 WAV 文件，亮度刻度复用滑块刻度素材），提供三套轮换轻触音、每声源冷却（常规 60 ms、滑块/亮度刻度 80 ms）、并发声部上限（最多 4 个）、空调风机与窗帘电机的循环渐入/渐出、静音时立即停止全部声音、音量归零时立即终止循环声（之后调高音量不恢复旧循环）、后端关机时的循环清理、音量记忆及无音频设备时的静默降级。提示与反馈类声音仅在用户操作成功后触发，数据载入、界面刷新和动画不发声。素材来源与许可见 `resources/sounds/CREDITS.md`。
  - `app/sky/`：`SkySettings` 持久化流星雨与冬季飘雪偏好（默认值、测试隔离 INI）；`SkyEffectItem` 统一管理时间步、淡入淡出、暂停以及窗口隐藏/最小化时停表；`MeteorShowerItem` 与 `SnowfallItem` 在场景图中用 `QSGGeometry` 批量绘制粒子，不为每个流星或雪花创建 QML 对象。
- `core/`：领域模型与业务规则（`smarthome_core`，**仅依赖 `Qt6::Core`**，不使用 `QColor` / `QVector3D` / `QPolygonF` / `QUndoStack`）。
  - `core/devices/`：抽象基类 `Device`（含 `MountingType`、`participatesInAllOff()`、`isAlertActive()`、`alertMessage()`、`defaultPoweredOn()` 等多态契约）、8 种派生设备（`Light`、`AirConditioner`、`Curtain`、`DoorLock`、`Sensor`、`CeilingFan`、`SmartTV`、`AirPurifier`）及表驱动 `DeviceFactory`。
  - `core/rooms/Room.*`：房间运行时设备集合、添加/移除设备、整间供电与状态描述。
  - `core/home/Home.*`：全屋运行时设备/房间查找与增删、动作执行与状态描述。
  - `core/scenes/Scene.*`：场景动作、启用状态、执行次数与序列化。
  - `core/logging/LogBook.*`：带时间戳的内存与文件操作日志。
  - `core/layout/`（自定义房屋空间与编辑领域模型）：
    - `LayoutTypes.h`：`LayoutPoint`、`LayoutRect`、`WallProjection`、`WallSegment3D`、`ValidationIssue`、`HouseSummary` 及默认常量。
    - `LayoutItem.*`：抽象空间元素基类，封装 ID/名称/坐标/旋转并声明多态契约。
    - `RoomItem.*` / `WallItem.*` / `OpeningItem.*` / `DevicePlacementItem.*`：具体布局元素子类（`RoomItem` 避免与 `core/rooms/Room.h` 重名）。
    - `LayoutItemFactory.*`：按类型键创建或从 JSON 反序列化具体 `LayoutItem`。
    - `HouseDocument.*`：聚合根，负责共享墙计算、门窗墙体自动分段（`splitWallSegments`）、壁挂设备贴墙位置/朝向解析（`resolveWallDevicePlacement`、`refreshDerivedGeometry`）、`schemaVersion` 校验以及与运行时 `Home`/`Scene` 互转。
    - `LayoutValidator.*`：启用前完整校验与编辑时实时放置校验。
    - `commands/LayoutCommand.*` 与 `commands/CommandHistory.*`：经典命令模式实现撤销/重做栈、相邻拖拽合并与脏状态跟踪。
- `infrastructure/persistence/`：
  - `ConfigStorage.*`：传统全屋配置的单文件 JSON 读写与校验（`Home` + `Scene`，沿用 `smarthome.txt` 所使用的 `SmartHomeHouse` JSON 格式，校验 `format` 与 `version == 1`，无旧格式迁移分支）；它不是 INI 配置。音量、静音与天空偏好由应用层的 `QSettings` 分别保存。
  - `HouseStorage.*`：自定义房屋原子存储（`QSaveFile` 写盘至 `AppDataLocation/houses/*.json`）、`.drafts/` 自动恢复草稿、导入/导出、损坏与高版本文件中文报错保护，以及内置 `default` 只读防护。
- `controllers/`：QML 与领域层之间的外观层（同样仅链接 `Qt6::Core`）。
  - `SmartHomeController.*`：主控制面板外观层，支持内置默认房屋与自定义房屋双槽无损切换。
  - `HouseLibraryController.*`：管理「我的房屋」列表、增删改查、导入/导出、启用前校验及设备状态防抖回写。
  - `HouseEditorController.*`：2D 编辑器控制器，驱动命令栈、草稿定时自动保存、吸附与实时校验。
- `qml/`：纯矢量通用双层坡屋顶智能住宅启动画面、默认与自定义 2D/3D 视图、Material 3 风格主题（角色色、状态层、字号行高、动效令牌）、Material Symbols Rounded SVG 图标库（按 DPR 栅格化、固定正方形双向居中）、共享毛玻璃、基础控件、设备卡片与编辑器 UI。
- `mobile/`：Android 专有代码与独立目标 `SmartHomeMobile`。
  - `main.cpp` 在 Android 上先设置 `QT_ANDROID_NO_EXIT_CALL` 以避免 libhwui 退出阶段崩溃，设置应用身份与版本后安装内置字体，再创建 `SmartHomeController`、`SoundManager`、`SkySettings`、`MobileStorage` 与 `MobileStartupFlow`，把 `homeBackend`、`soundManager`、`skySettings`、`mobileStorage`、`startupState` 与 `systemAnimationsEnabled` 注入 QML 并加载 `MobileMain.qml`。
  - `startup/MobileStartupFlow.*` 在**同一个窗口**内协调启动叠加层与主界面：先显示矢量启动画面，按真实阶段更新进度与文案，最短展示 2.6 秒，支持跳过与设置页重播；主场景首帧就绪后以 320 ms 交接到主界面，随后衔接房屋生长动画。它监听应用前后台状态，在离开前台时暂停启动节奏与声音提示，并在恢复后同步。Android 12+ 的启动主题只负责提供深色系统启动底，真正动画由 Qt 叠加层呈现。
  - `storage/MobileStorage.*` 只负责把相对路径解析到 `QStandardPaths::AppDataLocation`，不改变共享的 `ConfigStorage` / `HouseStorage` 格式，也不依赖进程工作目录；Android 应用数据独立于桌面端。
  - `qml/` 实现单窗口竖屏界面：`MobileMain.qml` 负责 3D/2D 视图、标题与摘要、底部抽屉、快捷操作条和启动叠加层；`pages/` 提供 `DevicePage`、`ScenePage`、`LogPage`、`SettingsPage`、`RoomPage`、`StoragePage`；`components/` 提供启动画面、底部导航/抽屉、房间栏、视图工具条、提示条、快捷操作、键盘滚动容器等触控组件。主题、通用基础控件、8 类设备卡与默认户型几何继续复用桌面的 `qml/theme/`、`qml/components/common/`、`qml/components/devices/` 与 `qml/house.js`。
  - Android 只注入 `SmartHomeController` 与共享服务；不创建 `HouseLibraryController` / `HouseEditorController`，也不加载桌面启动、窗口、控制面板、编辑器或自定义房屋 QML。「我的房屋」、户型编辑和自定义户型渲染有意不移植，布局与行为以 [功能对齐清单](../mobile-docs/PARITY_CHECKLIST.md) 为准。
  - `mobile/mobile.cmake` 定义 `SmartHomeMobile` 的源文件、活动 QML 列表、共享资源、`com.stormlu.smarthomehouse` 包名、独立版本 `1.0.0` / `10000`、SDK 36 与 `mobile/android/` 清单/启动主题/自适应图标资源。根 `CMakeLists.txt` 只在 Android kit 下引入它。
- `tests/`：
  - `tst_smarthome.cpp`：控制器、8 类设备、删除设备、房间、场景、存储与信号测试（11 个测试函数；QtTest 报告 13 项通过，另含 2 个初始化/清理 fixture 项）。
  - `tst_layout.cpp`：布局模型、工厂、共享墙、墙体分段、校验、命令模式、原子存储、端到端切换，以及壁挂设备朝向/编辑恢复、8 类设备持久化与旧版兼容测试（10 个测试函数；QtTest 报告 12 项通过，另含 2 个 fixture 项）。
  - `tst_sky.cpp`：流星雨与冬季飘雪的确定性仿真、数量适配、分层、鼠标微风及设置持久化测试（10 个测试函数；QtTest 报告 12 项通过，另含 2 个 fixture 项）。
  - `tst_audio.cpp`：28 个内嵌 WAV 的目录、格式与电平检查，音量/静音持久化、相同音量或静音值重复设置时不重复发信号及无音频设备时的安全降级测试（4 个测试函数；QtTest 报告 6 项通过，另含 2 个 fixture 项）。
  - 以上四个套件仅由桌面构建注册，合计 **35 个测试函数**（QtTest Totals 的 43 项通过中包含 8 个 init/cleanup fixture 项）。Android 端目前没有自动化测试目标，验证依赖 API 36 x86_64 模拟器记录与 2027-01-02 的实体手机验证（HONOR DNN-AN00 的现场/自动化证据及用户另一部手机全部通过的用户报告，见 [功能对齐清单](../mobile-docs/PARITY_CHECKLIST.md)）；真机结果只覆盖参与测试的机型。

## QML 模块结构

```text
qml/
├── Main.qml                                  # 默认 3D/2D 视图 + 自定义房屋条件切换 + 窗口未保存拦截
├── Splash.qml                                # 独立无边框 Splash：纯矢量六幕线稿住宅逐一绘制并点亮暖光、状态与进度、点击/按键跳过
├── house.js                                  # 内置默认示范户型几何数据（2D/3D 共用，只读，保持原样）
├── theme/                                    # Theme（角色色、状态层、字体/动效令牌）、单例 Icons、矢量 SvgIcon 与 GlassSurface
└── components/
    ├── common/                               # 驾驶舱通用控件（Material 3 状态、≥40×40 热区、统一焦点环与 Tooltip）
    ├── window/                               # 自绘标题栏：WindowButton / WindowControls / WindowDragArea / WindowChrome
    ├── devices/                              # DeviceCardBase + DeviceCardFactory + 8 类专属设备卡
    ├── controlpanel/                         # 宽 360–440 px 的右侧抽屉（左缘附随 `+` 自定义房屋按钮）
    │   ├── ControlPanel.qml                  # 抽屉外壳、页签栏与 4 个底部页签（设备/场景/日志/设置）
    │   ├── DevicePage.qml                    # 设备分页：摘要、场景快捷、房间芯片、搜索与设备卡片
    │   ├── ScenePage.qml                     # 场景分页：启停、执行、动作明细与新增动作
    │   ├── LogPage.qml                       # 日志分页：统计、房间柱状对比与筛选
    │   ├── SettingsPage.qml                  # 设置分页：空间管理、存储与系统等分区
    │   ├── RoomPage.qml                      # 设置 → 空间管理子页（不是独立底部页签）
    │   └── StoragePage.qml                   # 设置 → 存储与系统子页（不是独立底部页签）
    ├── house/
    │   └── MyHousesDialog.qml                # 「我的房屋」管理弹窗
    ├── editor/
    │   ├── HouseEditorOverlay.qml            # 全屏编辑器外壳（顶栏/快捷键/草稿恢复/退出确认）
    │   ├── EditorPalette.qml                 # 左侧工具栏（选择/房间/墙/门/窗/设备）
    │   ├── EditorCanvas2D.qml                # 顶视 2D 网格吸附画布
    │   └── EditorInspector.qml               # 右侧属性检查器与实时校验问题列表
    └── customhouse/
        ├── CustomHouseScene3D.qml            # 数据驱动 3D 渲染（主界面与编辑器预览共用）
        ├── CustomHousePlan2D.qml             # 主界面自定义房屋 2D 平面图
        └── deviceSymbols.js                  # CustomHousePlan2D 与 EditorCanvas2D 共用的设备 2D 矢量符号绘制函数
```

### Android QML 结构

```text
mobile/qml/
├── MobileMain.qml                            # 单窗口：摘要、3D/2D 视图、底部抽屉、快捷条、启动叠加层
├── scene/
│   ├── HouseScene3D.qml                      # 竖屏 3D 场景与镜头交互
│   └── HousePlan2D.qml                       # 竖屏 2D 平面图与联动
├── pages/                                    # DevicePage / ScenePage / LogPage / SettingsPage / RoomPage / StoragePage
└── components/                               # StartupSplash、BottomNavBar、BottomSheet、RoomChipRow、ViewToolbar、ToastBanner、QuickActionsBar、KeyboardScrollView
```

Android 的启动界面不是独立窗口，也没有桌面端的窗口控制、拖拽缩放或悬浮毛玻璃面板；它通过系统 `SafeArea`、48 dp 触控目标、键盘滚动容器和前后台同步适配竖屏触控。共享的 `qml/theme/`、`qml/components/common/`、`qml/components/devices/` 与 `qml/house.js` 通过 Android QML 模块的源列表一起编译，桌面端独有的 `qml/Main.qml`、`Splash.qml`、`controlpanel/`、`window/`、`house/`、`editor/` 与 `customhouse/` 不进入手机界面。

## 关键设计决策

- **默认房屋绝对只读**：默认房屋几何（`house.js`）与初始设备（`seedDemo()`）原封不动保留；每次启动固定加载默认房屋；`HouseStorage` 在底层拒绝覆盖或删除 ID 为 `default` 的文件。
- **双槽状态隔离**：`SmartHomeController` 在切去自定义房屋时暂存 `m_defaultHome` / `m_defaultScenes`，切回后无损还原默认房屋状态。
- **无 CSG 墙体门窗切口**：由 `HouseDocument::splitWallSegments` 在 C++ 层将含门窗的墙切分为实墙、窗台下段、过梁上段与门窗扇，QML 仅用 `Repeater3D` 绘制。
- **壁挂设备贴墙朝向**：壁挂设备（空调、温度传感器、电视）在放置与重载时由 `HouseDocument::resolveWallDevicePlacement` 统一解析：位置吸附到墙中线，旋转使设备局部 X 轴沿墙、正面（3D 局部 +Z）朝向房间；共享墙优先按指针所在侧选房间，位于墙中线及已保存布局则用偏好房间/旋转保持原侧。`refreshDerivedGeometry` 在墙体移动、复制、删除与撤销/重做后重新对齐设备并同步房间归属；编辑器在端点拖动预览中记录沿墙偏移，以保证撤销/取消后设备回到原位。
- **实时光源数量上限控制**：`CustomHouseScene3D` 将实时 `PointLight` 限制为最多 8 个（优先分配给当前亮灯房间），其余状态标记采用自发光材质，确保跨 GPU 驱动稳定流畅。
- **内置字体与统一排版**：Google Sans Flex（拉丁字母/数字）与 Noto Sans SC（中文，常规/中等/粗体）随应用打包，启动时安装并设置回退链；主题统一字号、行高与垂直居中，避免依赖目标机器的系统字体。
- **Material 3 状态层与动效令牌**：按钮、页签、开关、芯片等控件复用角色色和悬停/焦点/按下/禁用状态层；页面、抽屉、面板、设备卡与镜头过渡使用统一时长和缓动。`systemAnimationsEnabled` 为假时，主要过渡缩短到 100 ms，以减少位移动效。
- **天空效果的渲染边界**：流星雨和飘雪是纯场景图项，粒子状态由 C++ 固定池管理并在 `QSGGeometry` 中批量提交；窗口不可见、最小化、暂停或效果关闭时停止计时。飘雪在编辑器内暂停，并只对鼠标附近的雪花施加局部速度扰动。
- **音频是可选增强**：28 个 WAV 通过 Qt 资源内嵌，全部 API 在无音频设备时安全降级；状态同步只负责停止空调风机/窗帘电机的循环声，静音时立即停止全部声音、音量归零时立即终止循环声（之后调高音量不恢复旧循环），避免控制台刷新、场景载入或动画误触发提示音。
- **安全与防呆**：`DoorLock` 与电源开关解耦（解锁需按住 `0.9 s` 后松开确认，提前松开或长按被打断会取消，并过滤 QPA 重复按下事件）；删除房间/设备/房屋均需二次确认；批量关灯/全屋关提供 `5 s` 撤销条；编辑器退出有未保存变更时提示 `保存并退出 / 不保存 / 取消`。
