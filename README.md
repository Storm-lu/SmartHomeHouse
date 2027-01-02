# SmartHomeHouse

基于 Qt 6 的全屋智能控制系统课程项目，包含共用 C++ 领域核心的 Windows 桌面端和 Android 移动端。桌面端采用 Qt Quick / Qt Quick 3D，拥有统一的暗色“控制驾驶舱”设计系统、内置字体、Material 3 控件状态与动效，搭配工业 CAD 风格的纯矢量六幕启动画面（由线稿住宅逐步点亮为暖光家宅）、2D/3D 双向联动数字孪生视图、右侧抽屉式控制面板，以及**支持用户设计 2D 平面图并自动生成 3D 房屋的自定义户型编辑器**。Android 端使用同一默认户型与设计语言，针对竖屏触控重新组织界面，拥有独立包名、独立数据与独立版本号。

<p align="center">
  <img src="resources/icons/app.png" width="128" alt="SmartHomeHouse 应用图标">
</p>

## 宣传视频

<p align="center">
  <a href="https://www.youtube.com/watch?v=iTBZC49IHZs">
    <img src="https://i.ytimg.com/vi/iTBZC49IHZs/maxresdefault.jpg" alt="SmartHomeHouse 宣传视频（YouTube）" width="100%">
  </a>
</p>

点击封面或[在 YouTube 观看 SmartHomeHouse 宣传视频](https://www.youtube.com/watch?v=iTBZC49IHZs)（1080p，时长 2 分 55 秒）。也可以访问[交互式宣传网页](https://storm-lu.github.io/SmartHomeHouse/media/)，在浏览器中体验房间与场景的示意交互。

## 文档导航

| 想了解什么 | 文档入口 | 说明 |
| --- | --- | --- |
| 两个应用的最新版本、目录与构建入口 | 当前 README | 下载与校验、仓库总览、构建命令、发布包制作与验证记录 |
| Windows 桌面端与 Android 移动端的安装与使用 | [用户手册](docs/user_manual.md) | 两端安装与启动、桌面窗口与快捷操作、Android 竖屏交互、控制面板、音效、天空效果 |
| Windows、Android 与共享核心的代码布局 | [项目结构说明](docs/project_structure.md) | 目录职责、依赖边界、关键数据流、常见改动落点与 Git 边界 |
| 整体分层与实现决策 | [架构说明](docs/architecture.md) | 装配流程、共享业务层、桌面 QML 模块与 Android 单窗口架构 |
| QML 可见的 C++ 接口 | [API 说明](docs/api.md) | 桌面端与 Android 的上下文属性、控制器、启动流程、音效与天空效果 |
| Android 端现状与文档入口 | [移动端文档](mobile-docs/README.md) | 版本、验证范围、验证证据与文档地图 |
| Android 端构建、签名与安装 | [Android 构建运行指南](mobile-docs/ANDROID_BUILD.md) | Qt / SDK / NDK 环境、可复现命令、APK 签名、adb 安装与模拟器说明 |
| Android 端功能范围 | [桌面到 Android 功能对齐清单](mobile-docs/PARITY_CHECKLIST.md) | 已实现功能、验证标记与有意不移植的桌面功能 |
| Android 端界面证据 | [运行截图](mobile-docs/screenshots/step4/) | 启动、重播、自适应尺寸与减弱动效记录 |
| 第三方素材与许可 | [音效素材说明](resources/sounds/CREDITS.md) · [图标说明](resources/icons/material/README.md) · [字体许可](resources/fonts/NotoSansSC-OFL.txt) | WAV、Material Symbols Rounded 与内置字体的来源及许可 |

文档按范围维护：`docs/` 使用中文，覆盖 Windows 桌面端、Android 移动端与两端共享的领域、持久化和服务；`mobile-docs/` 使用英文，侧重 Android 的构建、验证与功能对齐资料，并链接回中文总览。当前桌面端面向 Windows，Android 端面向 arm64-v8a 设备，二者分别构建与发布。公开文档只保留已入库的内容，课程报告草稿、内部代理记录与逐步骤交接文件由 `.gitignore` 排除，不属于发布文档。代码是行为与接口的唯一事实来源，文档如有出入请以源码为准并同步修正文档。

## 下载与安装（Windows x64）

在 [GitHub Releases](https://github.com/Storm-lu/SmartHomeHouse/releases/tag/v1.1.1) 下载 [SmartHomeHouse-Setup-1.1.1-x64.exe](https://github.com/Storm-lu/SmartHomeHouse/releases/download/v1.1.1/SmartHomeHouse-Setup-1.1.1-x64.exe)（约 59.2 MiB）。该版本在 v1.1.0 基础上新增吊扇、智能电视、空气净化器三类设备，改进壁挂设备朝向与户型兼容性，并带来纯矢量启动画面、图标与界面细节优化。

- 支持 Windows 10 / 11 x64；安装包已内置 Qt 与 MSVC C++ 运行库，**目标电脑无需安装 Qt、Visual Studio 或 VC 可再发行组件**。
- 按当前用户安装（默认 `%LOCALAPPDATA%\Programs\SmartHomeHouse`），无需管理员权限；自动创建开始菜单快捷方式，桌面快捷方式可选。
- 安装向导与程序窗口使用统一的 SmartHomeHouse 图标。可在 **Windows 设置 → 应用 → 已安装的应用 → SmartHome 全屋智能驾驶舱 → 卸载** 中移除。

校验下载的安装包（校验文件：[SHA256SUMS.txt](https://github.com/Storm-lu/SmartHomeHouse/releases/download/v1.1.1/SHA256SUMS.txt)）：

```powershell
Get-FileHash .\SmartHomeHouse-Setup-1.1.1-x64.exe -Algorithm SHA256
# 4A0471D93463A4D7061011AB52BE8C32F23CB3202A48937EE87BFB0CFFFCA418
```

## 下载与安装（Android arm64）

手机端是独立应用，包名为 `com.stormlu.smarthomehouse`，当前版本为 **v1.0.0**
（versionCode `10000`，与桌面端 `v1.1.1` 的版本号相互独立）。在
[GitHub Releases](https://github.com/Storm-lu/SmartHomeHouse/releases/tag/mobile-v1.0.0)
下载 [SmartHomeMobile-v1.0.0-arm64-release.apk](https://github.com/Storm-lu/SmartHomeHouse/releases/download/mobile-v1.0.0/SmartHomeMobile-v1.0.0-arm64-release.apk)（约 130.6 MB）。

- 支持 Android 9.0 及以上（API 28，minSdk 28，targetSdk 36）的 arm64-v8a 设备，仅竖屏；数据与桌面端相互独立。
- 当前 APK 使用 Android 调试密钥签名，仅用于课程演示与测试，不是应用商店发布签名。
- 启动、设备控制、房间与场景管理、配置存取、撤销与前后台切换已在 API 36 x86_64 模拟器上验证，并在 HONOR DNN-AN00（Android 17 / API 37，arm64，361 dp 宽）真机上完成主要功能与交互验证；2027-01-02 用户又在另一部手机上完成全部剩余验证并报告无问题（用户报告，第二部手机型号/系统未记录），逐项结果与来源见 [功能对齐清单](mobile-docs/PARITY_CHECKLIST.md)。

校验下载的安装包（校验文件：[SHA256SUMS-mobile-v1.0.0.txt](https://github.com/Storm-lu/SmartHomeHouse/releases/download/mobile-v1.0.0/SHA256SUMS-mobile-v1.0.0.txt)）：

```powershell
Get-FileHash .\SmartHomeMobile-v1.0.0-arm64-release.apk -Algorithm SHA256
# BDC84CE91E808145C74B582FD55BB239368215266125B18113A8E0A58E33839F
```

## 项目结构

先记住两套应用的边界：**`core/` 与 `controllers/` 是两端共享的业务核心，`app/` 提供桌面装配和两端共用的音频、天空与字体服务，`qml/` 是 Windows 桌面界面，`mobile/` 是 Android 专有入口与竖屏界面，`resources/` 提供随程序打包的图标、字体与音效，并保留不再引用的旧版启动位图源码。**

### 目录总览

```text
SmartHomeHouse/
├── app/                              # 桌面应用装配与两端共用服务（C++）
│   ├── main.cpp                      # main() → AppBootstrap::run()
│   ├── AppBootstrap.{h,cpp}          # QGuiApplication、窗口图标、内置字体、Windows 标题栏事件过滤
│   ├── StartupFlow.{h,cpp}           # 启动画面 → 延迟创建主窗口 → 注入控制器/服务 → 首帧交接
│   ├── UiFonts.{h,cpp}               # 注册 Google Sans Flex 与 Noto Sans SC（桌面与 Android 共用）
│   ├── SystemMotion.h                # 读取 Windows“动画效果”偏好，供 QML 缩短过渡
│   ├── audio/
│   │   └── SoundManager.{h,cpp}      # 两端共用：WAV 预加载、冷却与并发上限、循环淡入淡出、音量与静音持久化
│   └── sky/
│       ├── SkySettings.{h,cpp}       # 两端共用：流星雨 / 飘雪的开关与月份持久化
│       ├── SkyEffectItem.{h,cpp}     # 两端共用：粒子效果的公共渲染、计时与淡入淡出基类
│       ├── MeteorShowerItem.{h,cpp}  # 夜间流星雨
│       └── SnowfallItem.{h,cpp}      # 冬季飘雪与鼠标微风
├── controllers/                      # C++ ↔ QML 适配层（共享静态库；Android 界面只注入 SmartHomeController）
│   ├── SmartHomeController.{h,cpp}   # 设备、房间、场景、日志与当前运行房屋的统一入口
│   ├── HouseLibraryController.{h,cpp} # 「我的房屋」：新建、重命名、复制、导入导出、切换与删除
│   └── HouseEditorController.{h,cpp} # 编辑会话：当前工具、选择、草稿自动保存、撤销/重做
├── core/                             # 领域模型与业务规则（仅依赖 Qt6::Core）
│   ├── devices/
│   │   ├── DeviceFactory.{h,cpp}     # 按类型字符串创建设备
│   │   ├── base/Device.{h,cpp}       # 设备抽象基类
│   │   ├── lighting/Light.{h,cpp}    # 灯
│   │   ├── climate/AirConditioner.{h,cpp} # 空调
│   │   ├── climate/CeilingFan.{h,cpp} # 吊扇
│   │   ├── climate/AirPurifier.{h,cpp} # 空气净化器
│   │   ├── media/SmartTV.{h,cpp}     # 电视
│   │   ├── curtains/Curtain.{h,cpp}  # 窗帘
│   │   ├── security/DoorLock.{h,cpp} # 门锁（含长按解锁安全逻辑）
│   │   └── sensors/Sensor.{h,cpp}    # 温度传感器
│   ├── home/Home.{h,cpp}             # 房屋聚合根：房间、设备与场景
│   ├── rooms/Room.{h,cpp}            # 房间
│   ├── scenes/Scene.{h,cpp}          # 场景
│   ├── logging/LogBook.{h,cpp}       # 操作日志
│   └── layout/                       # 自定义户型
│       ├── LayoutItem.{h,cpp}        # 布局元素基类
│       ├── WallItem / RoomItem / OpeningItem / DevicePlacementItem  # 户型元素（各含 .h/.cpp）
│       ├── LayoutItemFactory.{h,cpp} # 按类型创建布局元素
│       ├── LayoutTypes.h             # 枚举、几何与公共类型
│       ├── LayoutValidator.{h,cpp}   # 重叠、越界与门窗位置等校验
│       ├── HouseDocument.{h,cpp}     # 可编辑房屋文档及 JSON 转换
│       └── commands/                 # LayoutCommand（命令基类）与 CommandHistory（撤销/重做）
├── infrastructure/
│   └── persistence/
│       ├── ConfigStorage.{h,cpp}     # 传统全屋 JSON 配置（Home + Scene，沿用 smarthome.txt 的 SmartHomeHouse 格式）
│       └── HouseStorage.{h,cpp}      # 用户房屋 JSON、原子写盘与草稿存储
├── qml/                              # Windows 桌面端 Qt Quick 表现层
│   ├── Main.qml                      # 主窗口：3D/2D 视图、抽屉、弹窗与编辑器入口
│   ├── Splash.qml                    # 纯矢量六幕启动画面与交接
│   ├── house.js                      # 默认 2D/3D 示范户型的房间、墙体、门窗与家具几何数据（由 Main.qml 引用）
│   ├── theme/
│   │   ├── Theme.qml                 # 角色色、字体、字号、动效与状态层令牌
│   │   ├── Icons.qml                 # 图标名称映射与填充/描边切换
│   │   ├── SvgIcon.qml               # 矢量图标渲染
│   │   └── GlassSurface.qml          # 共享毛玻璃浮层
│   └── components/
│       ├── common/                   # CockpitButton / Switch / Field / Combo / Slider
│       ├── window/                   # 自绘标题栏、窗口按钮、拖动区
│       ├── controlpanel/             # 宽 360–440 px 的右侧抽屉、4 个底部页签（设备/场景/日志/设置）及其子页组件
│       ├── devices/                  # DeviceCardBase、DeviceCardFactory 与 8 类设备卡
│       ├── house/                    # MyHousesDialog（我的房屋）
│       ├── editor/                   # 2D 平面图编辑器：画布、工具面板、属性检查器
│       └── customhouse/              # 自定义房屋的 2D 平面与 3D 实时视图
├── mobile/                           # Android 应用（独立目标 SmartHomeMobile，全部平台专有代码）
│   ├── main.cpp                      # 创建共享业务对象与 MobileStartupFlow，注入上下文并加载 MobileMain
│   ├── mobile.cmake                  # Android 目标：版本 1.0.0 / 10000、QML 列表、资源、包名与 SDK 属性
│   ├── startup/MobileStartupFlow.{h,cpp} # 单窗口启动叠加层：真实阶段、跳过/重播、320 ms 交接与前后台同步
│   ├── storage/MobileStorage.{h,cpp} # 将相对配置路径解析到 AppDataLocation，不依赖工作目录
│   ├── qml/
│   │   ├── MobileMain.qml            # 竖屏主窗口：3D/2D 视图、底部抽屉、快捷操作条、启动叠加层
│   │   ├── scene/                    # HouseScene3D.qml、HousePlan2D.qml（移动端 3D / 2D 视图）
│   │   ├── pages/                    # DevicePage、ScenePage、LogPage、SettingsPage、RoomPage、StoragePage
│   │   └── components/               # BottomNavBar、BottomSheet、RoomChipRow、ViewToolbar、ToastBanner、QuickActionsBar、KeyboardScrollView、StartupSplash
│   └── android/                      # AndroidManifest、启动主题、颜色资源与多密度自适应图标
├── resources/                        # 静态源码资产；图标、字体与音效随程序打包
│   ├── icons/                        # app.ico / app.png；material/ 下为 Material Symbols Rounded SVG 与许可
│   ├── fonts/                        # Google Sans Flex、Noto Sans SC 及 SIL OFL 许可
│   ├── sounds/                       # ui/、device/、scene/ 共 28 个 WAV 与 CREDITS.md
│   ├── splash/                       # 旧版启动位图 blueprint.png / hero-house.png（仅保留源码，不参与打包，当前纯矢量启动画面不引用）
│   └── windows/SmartHomeHouse.rc     # EXE 图标与 Windows 版本信息
├── packaging/windows/                # SmartHomeHouse.iss、ChineseSimplified.isl、generate_icon.py（Windows 安装包）
├── tests/                            # 桌面端 Qt Test：4 个套件、35 个测试函数（QtTest 含 fixture 共报告 43 项）
├── docs/                             # 中文公开文档：Windows、Android 与共享核心
│   ├── user_manual.md                # 用户手册：桌面端安装使用说明与 Android 版差异
│   ├── project_structure.md          # 目录职责、两端依赖边界、数据流与维护约定
│   ├── architecture.md               # 分层实现、共享核心、桌面 QML 模块树与 Android 单窗口架构
│   └── api.md                        # 桌面与 Android 上下文、控制器、启动流程、音效与天空效果接口
├── mobile-docs/                      # Android 公开文档（英文）
│   ├── README.md                     # 移动端文档入口：当前状态、与全项目文档的交叉链接、真机待验清单
│   ├── ANDROID_BUILD.md              # 工具链、构建与签名命令、安装、模拟器与发布验证状态
│   ├── PARITY_CHECKLIST.md           # 桌面到 Android 功能对齐及验证标记
│   └── screenshots/step4/            # 启动、重播、自适应尺寸与减弱动效截图
├── CMakeLists.txt                    # 唯一构建入口：共享 smarthome_core、桌面目标，并在 Android kit 下引入 mobile/mobile.cmake
├── CMakePresets.json                 # 桌面 x64 / x86 Debug / Release 预设（不可用于 Android）
├── README.md
└── .gitignore
```

### 分层与依赖方向

| 层 | 目录 | 职责 | 依赖 |
| --- | --- | --- | --- |
| 领域模型、持久化与控制器 | `core/`、`infrastructure/persistence/`、`controllers/` | 设备/房间/场景/布局规则、全屋与自定义房屋的 JSON 持久化、QML 控制器 | 一起编译为静态库 `smarthome_core`，仅链接 `Qt6::Core`，不引入 GUI、Quick 或音频依赖 |
| 桌面应用装配 | `app/` | 创建并持有控制器与系统服务、加载桌面 QML、处理启动交接；音频、天空与字体服务同时供 Android 复用 | `smarthome_core`、`Qt6::Quick`、`Qt6::Quick3D`、`Qt6::QuickControls2`、`Qt6::Multimedia` |
| Android 应用装配 | `mobile/` | 独立目标 `SmartHomeMobile`：演示户型竖屏界面、约 2.6 秒启动叠加层与交接、前后台同步、应用数据路径适配 | 复用 `smarthome_core`、`app/audio`、`app/sky`、`app/UiFonts`、共享 QML 组件与资源；使用 Android kit 构建 |
| 桌面表现层 | `qml/` | 桌面页面、窗口控制、编辑器、自定义户型、主题与通用控件；通过上下文属性、属性绑定、信号和 `Q_INVOKABLE` 调用 C++ | Qt Quick / Quick 3D / Quick Controls，不直接包含 C++ 头文件 |
| Android 表现层 | `mobile/qml/` | 竖屏 3D/2D 视图、底部抽屉、快捷操作条、设备卡与设置页；复用 `qml/theme`、`qml/components/common`、`qml/components/devices` 与 `qml/house.js` | 不直接包含 C++ 头文件；不注册桌面窗口、编辑器与「我的房屋」QML |
| 资产与发布 | `resources/`、`packaging/windows/`、`mobile/android/` | 程序图标、字体、音效、EXE 版本信息、Windows 安装包脚本，以及 Android Manifest、主题与启动图标；旧版启动位图仅在源码中保留，不参与资源打包 | 由 Qt 资源系统、`.rc`、Gradle / Android 构建工具与 Inno Setup 使用 |
| 测试 | `tests/` | 桌面端领域规则、控制器、持久化、天空效果与音频回归；Android 端目前有模拟器检查记录，真机待验 | `tst_smarthome` / `tst_layout` 链接 `smarthome_core`；`tst_sky` 链接 Quick；`tst_audio` 链接 Multimedia、Qml；Android kit 不构建这些测试目标 |

调用方向可以简化为：

```text
Windows 桌面端 qml/ ─────────────┐
                                 ├──▶ controllers/ ──普通 C++ 调用──▶ core/ + infrastructure/persistence/
Android mobile/qml/ ────────────┘
        ▲
        └── 装配：桌面 app/StartupFlow，Android mobile/main.cpp + MobileStartupFlow
```

`StartupFlow` 是桌面端装配中心：它按真实启动阶段先创建 `SkySettings`，再依次创建 `SmartHomeController`、`HouseLibraryController`、`HouseEditorController` 与 `SoundManager`，最后注入 QML 引擎并加载独立启动页与主窗口。Android 端没有复用桌面启动类，而是由 `mobile/main.cpp` 在设置应用身份、安装字体后直接创建 `SmartHomeController`、`SoundManager`、`SkySettings`、`MobileStorage` 与 `MobileStartupFlow`，注入 `homeBackend`、`soundManager`、`skySettings`、`mobileStorage`、`startupState` 与 `systemAnimationsEnabled`，加载单窗口 `MobileMain.qml`。两端的 UI 都只通过上下文属性、信号与 `Q_INVOKABLE` 调用后端；`core/` 和 `infrastructure/` 不反向依赖 `qml/`、`mobile/` 或 `app/`；只有 `app/`、`mobile/` 与 QML 层接触图形界面和系统能力。Android 端与桌面端共享持久化格式和业务规则，但不共享应用包名、数据目录或版本号。

### 按角色找代码

| 想了解或修改 | 建议阅读顺序 |
| --- | --- |
| 桌面程序如何启动、启动画面如何交接主窗口 | [app/main.cpp](app/main.cpp) → [app/AppBootstrap.cpp](app/AppBootstrap.cpp) → [app/StartupFlow.cpp](app/StartupFlow.cpp) → [qml/Splash.qml](qml/Splash.qml) / [qml/Main.qml](qml/Main.qml) |
| 设备控制、场景执行、日志与主抽屉 | [controllers/SmartHomeController.cpp](controllers/SmartHomeController.cpp) → [core/home/Home.cpp](core/home/Home.cpp) / [core/devices/](core/devices/) → [qml/components/controlpanel/](qml/components/controlpanel/) 与 [qml/components/devices/](qml/components/devices/) |
| 自定义户型、2D 平面图与 3D 联动 | [controllers/HouseEditorController.cpp](controllers/HouseEditorController.cpp) / [controllers/HouseLibraryController.cpp](controllers/HouseLibraryController.cpp) → [core/layout/](core/layout/) 与 [infrastructure/persistence/HouseStorage.cpp](infrastructure/persistence/HouseStorage.cpp) → [qml/components/editor/](qml/components/editor/) / [qml/components/customhouse/](qml/components/customhouse/) / [qml/components/house/](qml/components/house/) |
| 主题、控件样式、动效、音效与天气效果 | [qml/theme/Theme.qml](qml/theme/Theme.qml) → [qml/components/common/](qml/components/common/) → [app/audio/SoundManager.cpp](app/audio/SoundManager.cpp) / [app/sky/](app/sky/) → [resources/](resources/) |
| Android 启动、竖屏页面与触控交互 | [mobile/main.cpp](mobile/main.cpp) → [mobile/startup/MobileStartupFlow.cpp](mobile/startup/MobileStartupFlow.cpp) → [mobile/qml/MobileMain.qml](mobile/qml/MobileMain.qml) → [mobile/qml/pages/](mobile/qml/pages/) / [mobile/qml/components/](mobile/qml/components/) → 共享的 [qml/theme/](qml/theme/) 与 [qml/components/devices/](qml/components/devices/) |
| Android 构建、签名与真机待验项 | [mobile/mobile.cmake](mobile/mobile.cmake) → [mobile/android/](mobile/android/) → [Android 构建运行指南](mobile-docs/ANDROID_BUILD.md) / [功能对齐清单](mobile-docs/PARITY_CHECKLIST.md) |
| 桌面端单元测试与 Windows 发布流程 | [tests/](tests/) → [CMakeLists.txt](CMakeLists.txt) → [packaging/windows/](packaging/windows/) |

`out/build/` 存放 CMake 预设的桌面构建结果与 Android 构建目录，`out/build/artifacts/` 存放本机生成的 Android APK 与校验文件，`out/package/` 存放 `windeployqt` 部署目录与 Windows 安装包输出；`build/` 是 Qt Creator 的本地构建目录。以上目录和 `.dsh-build/`、`.vs/`、`.qtcreator/` 等本机缓存均不属于源码，已写入 `.gitignore`，不纳入版本管理。

目录职责、依赖边界、数据流与维护约定见 [项目结构说明](docs/project_structure.md)，完整文档地图见[文档导航](#文档导航)。

## 主要功能

### Windows 桌面端

- **控制驾驶舱抽屉（宽 360–440 px）**：顶部全屋实时摘要（开启数、传感器室温、门锁/离线告警）、一键场景栏、房间芯片联动栏、底部 4 个分页（`设备 / 场景 / 日志 / 设置`）以及支持 **5 秒撤销（Undo）** 的批量操作提示条。
- **Material 3 界面与内置字体**：随程序内嵌 Google Sans Flex 与 Noto Sans SC（常规 / 中等 / 粗体），统一字号、行高与文字垂直对齐，目标电脑无需安装字体；按钮、页签、开关、芯片等控件采用 Material 3 的角色色与悬停 / 焦点 / 按下 / 禁用状态层，窗口与功能图标使用 Material Symbols Rounded 矢量图标（描边与选中填充两套）。
- **统一动效与系统“减弱动效”适配**：页签切换、抽屉与面板进出场、按钮状态、设备卡与镜头过渡使用统一的 Material 风格缓动和时长；检测到 Windows 关闭“动画效果”时，主要状态与进出场过渡缩短为 100 ms 快速过渡。
- **真实录音驱动的交互音效**：`app/audio/SoundManager` 预加载 28 个内嵌 WAV（UI / 设备 / 场景三层），按操作语义分别触发按钮轻触、页签与滑块刻度、壁灯开关、空调提示音与渐入渐出的风机声、窗帘电机随行程收束的循环声、门锁锁舌、门锁键盘布防/撤防声、四套场景提示音，以及编辑器落点/撤销与错误提示。支持每声源冷却（常规 60 ms、滑块/亮度刻度 80 ms）、并发声部上限（最多 4 个）、三套轮换按钮音、静音时立即停止全部声音、音量归零时终止循环声（之后调高音量不恢复旧循环）、从全屋/房间/场景关闭设备时同步淡出循环声、音量记忆以及 `<exeDir>/sounds/` 覆盖；仅响应用户操作，载入配置、刷新界面与星空动画不发声。素材来源与处理见 [音效素材与许可](resources/sounds/CREDITS.md)。
- **自定义房屋与 2D → 3D 编辑器（新增）**：
  - 控制面板外侧左缘配备随抽屉同步移动的 **`+`（自定义房屋）** 按钮，收起抽屉时依然可见。
  - **「我的房屋」管理面板**：内置示范户型始终标记为只读并作为每次启动的默认房屋；支持新建空白房屋、切换使用、编辑、重命名、复制、删除（二次确认）、JSON 导入/导出。
  - **简洁高效的 2D 平面图编辑器**：支持 `0.1 m` 网格与墙端/墙线吸附、拖拽矩形创建房间并**自动合并相邻共享墙**、连续画墙（`Shift` 自由角度）、门/窗吸附墙体滑移与重叠/越界红框校验、智能设备点位放置并自动归属房间。**右键或 `Esc` 可取消未完成的绘制与拖拽预览**（房间框选、墙段、设备/门窗/墙端点拖动），预览不进入撤销栈、不影响已提交编辑；空闲时再按一次则退出当前工具。
  - **数据驱动 3D / 2D 自动生成视图**：编辑器内支持一键 **3D 预览**；主界面切换至自定义房屋后，按门窗自动分段切口生成 3D 墙体、地板与设备状态指示（限制实时 `PointLight` ≤ 8 个），并与右侧控制面板双向联动；设备状态变更自动写回本地 JSON。
  - **可靠本地存储与命令模式撤销/重做**：基于 `QSaveFile` 原子写盘至 `AppDataLocation/houses/*.json`，内置 `.drafts/` 自动恢复草稿、退出未保存提示（`保存并退出 / 不保存 / 取消`），并对损坏或高版本 JSON 文件提供明确中文报错保护。
- **可视化设备卡片体系**：基于 `DeviceCardBase` + `DeviceCardFactory`，支持 8 类设备（灯、空调、窗帘、温度传感器、门锁、吊扇、电视、空气净化器）专属交互卡片与 2D/3D 同步状态显示（色温光晕、270° 温控表盘、窗帘拖拽开合、实时采样折线图、门锁长按 0.9 秒后松开确认解锁、吊扇 3 档旋转叶片、电视音量/输入源与发光屏幕、净化器 PM2.5 色环指示）。
- **2D/3D 双向深度联动**：点击 3D/2D 中任意房间或设备指示模型，自动聚焦视角、打开抽屉并展开对应设备卡；在卡片点击“定位房间”可反向聚焦。
- **夜间流星雨**：仅在主视图夜间模式下显示，位于 3D 房屋与 2D 平面图之后（不会遮住房屋、抽屉、弹窗，日间与编辑器内不出现）。约每 2–6 秒划过一颗带渐隐拖尾的暖色流星，偶发三颗连发；切换昼夜时 600 ms 淡入淡出。可在 **设置 → 存储与系统 → 天空效果 → 夜间流星雨** 关闭，默认开启并自动保存。
- **冬季飘雪**：3D 立体与 2D 平面视图上方均可飘落柔和雪花，位于抽屉、工具条与弹窗之下，编辑房屋时暂停。雪花数量按窗口面积约每 `1920×1080` 200 片适配（上限 300 片），分远、中、近三层在大小、亮度与下落速度上区分，自然缓摆并在顶部重生；鼠标靠近时带起局部微风，停止或移出窗口后约 1 秒恢复。可在 **设置 → 存储与系统 → 天空效果 → 冬季飘雪** 关闭；12 月至次年 2 月默认开启，其他月份默认关闭，选择自动保存并在重启后保持。
- **纯矢量通用品牌启动画面**：启动时先显示独立的 720×450 无边框圆角 Splash 窗口（主窗口尚未可见）。使用 `QtQuick.Shapes` 原创绘制现代双层坡屋顶等轴线稿智能住宅（零位图、零视频，不读取任何示范或保存户型数据），分六幕完成工程网格淡入 → 墙体逐笔绘制 → 屋顶/阳台/门窗绘制 → 暖光窗户与 5 类设备脉冲连线至中央中枢 → 品牌标题显现 → 轻微推进并约 320 ms 交叉淡入主窗口，随后播放墙体升起与镜头推进。进度与状态跟随真实启动阶段，支持点击/任意键跳过、音效提示、Windows “减弱动效”适配以及在 **设置 → 存储与系统 → 重播启动动画** 重播。
- **统一的玻璃质感浮层**：`qml/theme/GlassSurface.qml` 提供一套共享的毛玻璃材质（16 px 圆角、深色半透明渐变底、1 px 浅色描边与顶部高光、柔和投影、背景模糊）。右侧控制面板、悬浮的“+ / 控制面板”按钮、左上工具条、底部房间栏、编辑器工具条与属性检查器、对话框及撤销提示条均复用该组件。每个浮层只截取自身屏幕矩形后的场景层、降采样到 1/4 线性分辨率再交给 `MultiEffect` 模糊，因此日间亮色场景下仍能保持足够对比度，也不会按面板数量对全分辨率整个场景重复采样；没有场景背景时则平稳回退为纯深色玻璃底。
- **无边框窗口与原生窗口交互**：通过 Qt 6.9+ 的 `ExpandedClientAreaHint` 实现自绘标题栏，同时保留 Windows 窗口阴影与 Snap 行为。右上角的最小化 / 最大化·还原 / 关闭按钮由 `qml/components/window/` 自绘：采用内置的 Material Symbols Rounded 矢量图标（按钮命中区域 36×32 px、字形约 10×10 px，悬停底色覆盖按钮区域，无独立玻璃底），颜色随背景明暗切换，带中文提示与关闭按钮的红色悬停态；抽屉展开时仍位于最上层并可点击。顶部约 36 px 空白条可拖动窗口、双击最大化或还原，拖动已最大化的窗口会先还原并跟随鼠标；四边与四角可拉伸窗口，最小尺寸 840×520，最大化时不会遮住任务栏。仍恢复 `WS_MINIMIZEBOX` / `WS_MAXIMIZEBOX`，因此任务栏最小化/还原、Win+方向键与 Alt+F4 等系统行为可用；自绘关闭按钮同样调用 `window.close()`，保留编辑器的未保存确认与配置保存流程。控制面板展开时“+”按钮变暗禁用，打开「我的房屋」或进入编辑器时控制面板入口变暗禁用，避免两个浮层互相遮挡，关闭当前浮层后自动恢复。

### Android 移动端（v1.0.0）

Android 端复用同一套 C++ 业务核心、默认示范户型、主题与 8 类设备卡片，但界面与启动流程独立，全部为竖屏触控重新布局。以下能力均已构建，并在 API 36 x86_64 模拟器上执行过记录中的流程；2027-01-02 在 HONOR DNN-AN00（Android 17 / API 37）实体手机上完成主要功能与交互验证，随后用户在另一部手机上完成全部剩余验证并报告无问题（用户报告）。逐项标记与证据来源见 [功能对齐清单](mobile-docs/PARITY_CHECKLIST.md)，所有已实现项目现均为 `[x] VERIFIED ON PHONE`。

- **单窗口数字孪生与竖屏控制**：顶部显示标题、状态与静音按钮，下方是设备开启数、室温与安防摘要、场景快捷入口和 2D / 3D 主视图；支持 2D/3D 与昼夜切换、全高墙开关、房间/全屋镜头聚焦、旋转缩放平移复位，以及点头房间或设备直接打开控制。
- **底部抽屉与触控操作**：`设备 / 场景 / 日志 / 设置` 四个页签、房间横向芯片栏、搜索与房间筛选、一次只展开一张设备卡、5 秒撤销提示条，以及当前房间灯光和全屋开关快捷操作；控件遵循 48 dp 触控目标与 `SafeArea` 边距。
- **完整控制面板功能**：支持设备的添加、修改和删除，房间的新增、开关与删除，自定义场景与动作的添加，8 类设备的专属卡片交互（含门锁 0.9 秒长按解锁、窗帘拖拽、空调、吊扇、电视与净化器），以及日志统计、配置保存/加载、音量与静音、天空效果和重播启动动画。触控文案与桌面端保持一致的简体中文。
- **独立启动叠加层**：约 2.6 秒的单窗口启动画面复用矢量住宅六幕动画，显示真实阶段进度与版本，支持轻触跳过、音效提示与从设置重播，经过 320 ms 交接淡入主界面并衔接房屋生长镜头；系统关闭动画时缩短过渡。启动与主界面均在同一个窗口内完成，适配 360 dp 窄屏和 480 dp 宽屏。
- **独立应用与数据**：包名 `com.stormlu.smarthomehouse`、版本 `1.0.0`（versionCode `10000`），数据写入应用私有 `AppDataLocation`，不与桌面端共享包名、数据或版本号。前后台切换时同步声音循环、天空动画与启动状态。
- **有意不移植的桌面功能**：不提供自定义房屋 `+` 按钮、「我的房屋」、3D 编辑器、自定义户型视图、窗口标题栏控制、窗口拖拽缩放、键盘快捷键与悬停提示；Android 端只使用默认示范户型。

## 构建与运行

桌面端与 Android 端使用同一仓库、共享 C++ 业务核心，但由不同工具链分别构建为两个独立目标（`SmartHomeHouse` 与 `SmartHomeMobile`）。桌面端的 `x64-*` CMake 预设不能用于 Android。

### Windows 桌面端

要求：Qt 6.9 或更高版本（无边框窗口使用 Qt 6.9 引入的 `ExpandedClientAreaHint` 等窗口提示；含 `Quick`、`Quick3D`、`QuickControls2`、`Multimedia`，本机使用 **Qt 6.11.2 MSVC 2022 64-bit** 验证）、CMake 3.21+ 和支持 C++17 的编译器。

推荐用 Qt Creator 打开根目录 [CMakeLists.txt](CMakeLists.txt)，选择桌面套件后构建并运行 `SmartHomeHouse`。也可以在已加载 MSVC 生成环境、安装 Ninja 的终端中使用预设：

```powershell
cmake --preset x64-debug -DSMART_HOME_BUILD_TESTS=ON
cmake --build out/build/x64-debug --target SmartHomeHouse tst_smarthome tst_layout tst_sky tst_audio
.\out\build\x64-debug\SmartHomeHouse.exe
```

运行全部单元测试（需保证 Qt 的 `bin` 目录在 `PATH` 中，且系统临时目录可写）：

```powershell
ctest --test-dir out/build/x64-debug --output-on-failure
```

> [CMakePresets.json](CMakePresets.json) 中的 Qt 路径为 `D:/Qt/6.11.2/msvc2022_64`；如本机不同，可通过 `-DQt6_DIR=...` 覆盖或改用 Qt Creator 套件。构建产物集中在 `out/build/` 下，不污染源码目录。

### Android 端（arm64-v8a）

要求：Qt 6.11.2 Android `arm64-v8a` kit（含 Qt Quick 3D 与 Qt Multimedia）、Android SDK 36、NDK `27.2.12479018`、Ninja，以及可用的 JDK。本机 v1.0.0 构建使用 JDK 25（`D:\JavaSDK\SDK25`），并已用该环境完成构建与签名；具体工具链记录和 JDK 说明见 [Android 构建运行指南](mobile-docs/ANDROID_BUILD.md)。Qt 的 Android 部署不支持源码路径中的空格，Windows 上可先创建目录联接（见指南）。

完整的可复现 arm64 发布构建、x86_64 模拟器构建、签名、adb 安装与 APK 校验命令统一维护在 [Android 构建运行指南](mobile-docs/ANDROID_BUILD.md)。最小 arm64 配置与构建命令如下（在已加载 MSVC 环境的 `cmd.exe` 中执行，路径按本机调整；源码通过无空格目录联接访问）：

```bat
call "D:\Vs\Products\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64
set JAVA_HOME=D:\JavaSDK\SDK25
set ANDROID_SDK_ROOT=D:\Android\SDK
set ANDROID_HOME=D:\Android\SDK
set ANDROID_NDK_ROOT=D:\Android\SDK\ndk\27.2.12479018
set PATH=D:\Qt\6.11.2\android_arm64_v8a\bin;D:\Qt\6.11.2\mingw_64\bin;%PATH%

call D:\Qt\6.11.2\android_arm64_v8a\bin\qt-cmake.bat -S D:\SmartHomeHouse-step1-src -B D:\SmartHomeHouse-step1-src\out\build\step1-android-short -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_MAKE_PROGRAM=D:/Qt/Tools/Ninja/ninja.exe -DANDROID_SDK_ROOT=D:/Android/SDK -DANDROID_NDK_ROOT=D:/Android/SDK/ndk/27.2.12479018 -DQT_ANDROID_ABIS=arm64-v8a -DSMART_HOME_BUILD_TESTS=OFF
D:\Qt\Tools\CMake_64\bin\cmake.exe --build D:\SmartHomeHouse-step1-src\out\build\step1-android-short --parallel
```

上述命令对应本机 v1.0.0 已记录的 arm64 构建环境，签名前的未对齐 APK 位于构建目录的 `android-build\build\outputs\apk\release\` 下。本次仅整理文档，没有改动代码、QML 或 CMake，也没有重新执行 Android 构建；Android 端的验证范围见下文。

## Windows 发布包制作

发布包由 **Qt Release 构建 → `windeployqt` 部署 → Inno Setup 编译** 三步生成。以下命令在已加载 MSVC x64 环境的 PowerShell 中、于仓库根目录执行；Qt、MSVC 与 Inno Setup 的路径请按本机安装位置调整。

```powershell
# 1) 构建 x64 Release（安装包不需要测试目标）
cmake --preset x64-release -DSMART_HOME_BUILD_TESTS=OFF
cmake --build out/build/x64-release --parallel

# 2) 部署 Qt 运行库、QML 模块与插件
$qtBin = "D:\Qt\6.11.2\msvc2022_64\bin"
$stage = "out\package\SmartHomeHouse"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Path $stage -Force | Out-Null
Copy-Item out\build\x64-release\SmartHomeHouse.exe $stage
& "$qtBin\windeployqt.exe" --release --qmldir qml --dir $stage --translations zh_CN "$stage\SmartHomeHouse.exe"
Remove-Item "$stage\qmltooling" -Recurse -Force -ErrorAction SilentlyContinue

# 3) 将 MSVC C++ 运行库作为应用本地 DLL 一起分发
$vcRuntime = "D:\Vs\Products\VC\Redist\MSVC\14.52.37025\x64\Microsoft.VC145.CRT"
Copy-Item "$vcRuntime\*.dll" $stage

# 4) 编译简体中文安装包（Inno Setup 6.5+，本机使用 6.7.3）
$iscc = "C:\Users\inter\AppData\Local\SmartHomeHouse-tools\InnoSetup\ISCC.exe"
& $iscc "packaging\windows\SmartHomeHouse.iss"
```

安装包输出为 `out/package/SmartHomeHouse-Setup-1.1.1-x64.exe`（约 59.2 MiB），它是按当前用户安装的 Inno Setup 单文件安装程序，内含 Qt 模块、QML 模块、`platforms` / `imageformats` / `iconengines` / `multimedia` 等运行组件、MSVC 运行库及可选的桌面快捷方式；`qmltooling` 调试插件不随发布包分发。

应用图标由 [generate_icon.py](packaging/windows/generate_icon.py) 用 Pillow 程序化生成，源码结果保存在 `resources/icons/`。需要重新绘制时执行：

```powershell
python packaging\windows\generate_icon.py
```

生成器输出多尺寸 `app.ico`（16–256 px）与 README 预览图 `app.png`。`resources/windows/SmartHomeHouse.rc` 将 ICO 嵌入 EXE 并提供 Windows 版本信息，CMake 同时把 ICO 编入 Qt 资源供运行时设置窗口与任务栏图标、以及 Inno Setup 显示安装向导图标。**升级 Windows 版本号时**，需同步修改 [CMakeLists.txt](CMakeLists.txt) 的 `project(... VERSION ...)`、[SmartHomeHouse.rc](resources/windows/SmartHomeHouse.rc) 的版本字段和 [SmartHomeHouse.iss](packaging/windows/SmartHomeHouse.iss) 的 `MyAppVersion`、`MyAppSetupName`（`OutputBaseFilename` 引用它）与 `VersionInfoVersion`。

**Android 版本号相互独立。** 升级手机端版本时，需修改 [mobile/mobile.cmake](mobile/mobile.cmake) 中的 `SMART_HOME_MOBILE_VERSION` 与 `SMART_HOME_ANDROID_VERSION_CODE`，并同步更新根 README 的 Android 下载、版本与校验值，[用户手册](docs/user_manual.md) 的 Android 安装与版本信息，[移动端文档入口](mobile-docs/README.md) 的当前状态，以及 [Android 构建运行指南](mobile-docs/ANDROID_BUILD.md) 中的产物路径、大小与签名校验记录。

## Android 发布包制作与安装

Android 端不使用 Windows 的 `windeployqt` / Inno Setup 流程。当前发布流程是用 Qt Android `arm64-v8a` kit 构建 release 目标，再使用 Android SDK 36 build-tools 中的 `zipalign` 与 `apksigner` 生成、校验 APK。完整命令、x86_64 模拟器构建、adb 安装、清理安装检查、模拟器尺寸设置与应用数据路径见 [Android 构建运行指南](mobile-docs/ANDROID_BUILD.md)。

- 当前记录产物：`out\build\artifacts\SmartHomeMobile-v1.0.0-arm64-release.apk`，大小 130,593,056 字节，SHA-256 `BDC84CE91E808145C74B582FD55BB239368215266125B18113A8E0A58E33839F`；已通过 `apksigner verify` 的 v3 签名校验，签名者为 `CN=Android Debug`。
- 这是使用本机 Android 调试密钥签名的测试 APK，**不是应用商店发布签名**。生成产物、签名文件、构建日志与辅助脚本均位于被 `.gitignore` 排除的本机目录，不随仓库分发；公开发布时以 GitHub Release 附件和校验文件为准。
- 接口 36 的 x86_64 宿主 GPU 模拟器完成了记录中的启动、导航、增删改、校验、保存/加载、空状态、批量操作、撤销与生命周期检查；2027-01-02 在 HONOR DNN-AN00（Android 17 / API 37，1264×2736，361 dp 宽）实体手机上完成了启动、主视图、设备卡、房间/场景/日志/设置、保存/加载、安防、启动重播与跳过、退出等实机验证，随后用户在另一部手机上完成全部剩余验证并报告无问题（用户报告，第二部手机型号/系统未记录）。逐项结果、验证来源与证据见 [功能对齐清单](mobile-docs/PARITY_CHECKLIST.md)。

## 验证

### 历史验证记录（v1.1.0 及基础能力）

- **构建**（2026-12-29）：在 Windows + Qt 6.11.2 MSVC 2022 x64 环境下，完成基线 `--clean-first` 完整构建；最终提交后再次构建 `SmartHomeHouse` 与 `SmartHomeHouse_qmllint` 目标成功（含 QML 缓存编译与字体 / 图标 / 音效资源打包）。
- **单元测试**（2026-12-29，`ui-polish` 分支最终验证，`ctest` 4/4 套件通过；四个测试可执行文件复跑时 QtTest 合计报告 **43 项通过、0 项失败**，含 8 个 `initTestCase` / `cleanupTestCase` fixture 项，对应代码中的 35 个测试函数）：
  - `tst_smarthome.exe`：**13 项通过、0 项失败**（11 个测试函数 + 2 个 fixture；覆盖 `DoorLock` 安全逻辑、`CeilingFan`、`SmartTV`、`AirPurifier`、JSON 存取往返与 `removeDevice` 校验）。
  - `tst_layout.exe`：**12 项通过、0 项失败**（10 个测试函数 + 2 个 fixture；覆盖 `LayoutItem` 多态与工厂、共享墙合并与门窗墙体分段、校验规则、命令模式撤销/重做与合并、原子保存与损坏/高版本文件保护、运行时 `Home` 桥接、端到端切换与状态恢复、未完成操作取消，以及壁挂设备水平/垂直/斜墙朝向与共享墙选侧、墙体移动/复制/删除/撤销/保存重载、8 类设备点位完整流程与旧版 `schemaVersion: 1` 兼容）。
  - `tst_sky.exe`：**12 项通过、0 项失败**（10 个测试函数 + 2 个 fixture；覆盖流星雨与冬季飘雪的渲染、数量适配、分层摆动、鼠标微风及持久化）。
  - `tst_audio.exe`：**6 项通过、0 项失败**（4 个测试函数 + 2 个 fixture；覆盖 28 个内嵌 WAV 的 UI/设备/场景目录完整性、RIFF PCM16/44.1 kHz 格式、时长与峰值电平，以及音量/静音设置持久化、相同音量或静音值重复设置时不重复发信号、无音频设备时公共 API 安全降级；测试使用独立临时 INI 配置，不读写真实用户设置）。
- **QML 静态检查**（2026-12-29）：通过 CMake 的 `SmartHomeHouse_qmllint` 目标检查全部 QML，退出码 `0`、**0 条警告**。最终提交移除 `SettingsPage.qml` 中 3 处包裹文本的固定高度（`32` / `32` / `87`），改由布局按包裹后的内容计算高度；此前已移除 15 个面板 / 卡片 / 编辑器文件中 88 处布局管理项上冗余的 `height` 绑定，并对 `qml/theme/Theme.qml` 中由 `StartupFlow` 注入的 `systemAnimationsEnabled` 上下文属性访问使用局部 `qmllint disable unqualified` 并注明原因。
- **图标按钮静态审查**（2026-12-29）：逐块检查全部 QML 中 16 个纯图标 `CockpitButton` / `WindowButton`，均设置了非空 `tooltipText`；`CockpitButton` 默认命中区域 40×40，`WindowButton` 为 36×32，唯一显式覆盖尺寸的“+”按钮为 40×40。
- **无边框窗口交互**（合并前手工验收）：在 150% DPI 的 Windows 桌面上实测顶栏拖动、双击最大化/还原、四边与四角拉伸、最小尺寸限制（窗口最小 840×520，展开抽屉不裁切）、任务栏与 Win+方向键，以及关闭按钮与 Alt+F4 正常退出。另验证了抽屉展开时“+”按钮变暗且无法打开「我的房屋」，以及「我的房屋」/编辑器打开时控制面板入口保持禁用；标题栏图标在日间/夜间与抽屉展开时自动切换墨色。全部通过。
- **分层隔离**：`smarthome_core` 仅链接 `Qt6::Core`，不含任何 GUI、Widgets 或音频依赖，可独立用于无 GUI 工具与单元测试；经用户确认，本项目不提供独立命令行可执行文件。
### v1.1.1 发布验证（2026-12-30）

  - **构建**：Qt 6.11.2 MSVC 2022 x64 Release，`--clean-first` 完整重建成功（154/154 目标）；EXE 文件版本与产品版本均为 `1.1.1`。
  - **单元测试**：Debug 构建全部 4 个测试目标，`ctest` 4/4 套件通过；QtTest 报告 `tst_smarthome` 13 项、`tst_layout` 12 项、`tst_sky` 12 项、`tst_audio` 6 项，合计 **43 项通过、0 项失败**（含 8 个 fixture；对应 35 个测试函数）。
  - **QML 静态检查**：`SmartHomeHouse_qmllint` 退出码 `0`，无警告输出。
  - **Windows 发布包**：`windeployqt` 部署成功（`qmltooling` 不随包分发），Inno Setup 编译成功；安装包 `SmartHomeHouse-Setup-1.1.1-x64.exe` 为 62,049,484 字节（约 59.17 MiB），SHA-256 为 `4A0471D93463A4D7061011AB52BE8C32F23CB3202A48937EE87BFB0CFFFCA418`。在临时目录完成静默安装 → 启动 → 静默卸载验证：安装版启动并创建“SmartHome 全屋智能驾驶舱”主窗口，进程加载的 Qt6 模块及 MSVCP140 / VCRUNTIME140 全部来自安装目录；卸载后无安装目录、开始菜单快捷方式或卸载注册表项残留。
- **Windows 发布包（2026-12-28，v1.1.0）**：x64 Release 构建（103/103 目标）、`windeployqt` 部署与 Inno Setup 编译均成功；安装包 `SmartHomeHouse-Setup-1.1.0-x64.exe` 为 62,242,751 字节（约 59.36 MiB），SHA-256 为 `0635885B1383A2DA526A4F055FA1F977C3DD9C592A654709ADB83F47E03D17CF`。在临时目录完成静默安装 → 启动 → 静默卸载验证：安装版可独立启动并渲染 3D 驾驶舱，进程加载安装目录内的 Qt6Core / Qt6Quick / Qt6Gui 与 MSVCP140 / VCRUNTIME140；测试安装已卸载，未在目标机器遗留程序、注册表卸载项或快捷方式。`qmltooling` 未随包分发。

### Android v1.0.0 验证记录

- **桌面回归**：移动端收尾后重新构建桌面端，现有 4 个桌面测试目标全部通过（`ctest` 4/4）。
- **Android 构建**：使用 Qt 6.11.2 Android kit 构建 arm64-v8a release APK，并构建 x86_64 debug APK 用于 API 36 模拟器；最终 arm64 APK 已完成对齐与调试密钥签名，`apksigner verify` 通过 v3 签名校验。
- **模拟器运行**：API 36 x86_64 宿主 GPU 模拟器记录了启动/重播、导航、设备与场景的添加/修改/删除、输入校验、保存/加载、空状态、批量操作、撤销、前后台切换、360 dp 与 480 dp 布局及减弱动效检查；模拟器使用 `-no-audio`，外放声音未验证。
- **真机状态（2027-01-02 最终）**：在 HONOR DNN-AN00（Android 17 / API 37，arm64）上完成了主要功能与交互验证；随后用户在另一部手机上完成全部剩余验证并报告无问题（用户报告，第二部手机型号/系统未记录）。所有已实现项目在 [功能对齐清单](mobile-docs/PARITY_CHECKLIST.md) 中均标记为 `[x] VERIFIED ON PHONE`，并逐项注明验证来源；此前记录在 HONOR 机型上的观察保留在清单及交接记录中（本次仅更新文档，未改代码）。真机结果只覆盖参与测试的机型，不替代 Android 16 基线验收。
