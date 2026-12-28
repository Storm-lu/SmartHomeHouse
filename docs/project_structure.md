# 项目结构说明

本文档描述 SmartHomeHouse 开发完成后的目录布局、依赖方向与维护约定。功能概览见 [README](../README.md)，分层设计见 [架构说明](architecture.md)，接口见 [API 说明](api.md)。

## 1. 源码目录总览

```text
SmartHomeHouse/
├── app/                          # 应用入口、启动引导、字体/动效适配、音效与天空效果
│   ├── main.cpp
│   ├── AppBootstrap.{h,cpp}
│   ├── StartupFlow.{h,cpp}       # Splash/主窗口生命周期、真实启动阶段、交接、跳过与重播
│   ├── UiFonts.{h,cpp}           # 安装内置 Google Sans Flex / Noto Sans SC 并设置应用回退字体
│   ├── SystemMotion.h            # 读取 Windows“动画效果”偏好，供 QML 选择减弱过渡
│   ├── audio/                    # SoundManager（WAV 预加载、冷却/并发、循环淡入淡出、音量与静音）
│   └── sky/                      # SkySettings、SkyEffectItem、MeteorShowerItem、SnowfallItem
├── controllers/                  # QML 外观层（仅依赖 Qt6::Core）
│   ├── SmartHomeController.{h,cpp}
│   ├── HouseLibraryController.{h,cpp}
│   └── HouseEditorController.{h,cpp}
├── core/                         # 领域模型（静态库 smarthome_core）
│   ├── devices/                  # base/ lighting/ climate/ curtains/ security/ sensors/ + DeviceFactory
│   ├── home/  rooms/  scenes/  logging/
│   └── layout/                   # 布局元素、校验、序列化；commands/ 为撤销/重做命令
├── infrastructure/
│   └── persistence/              # ConfigStorage、HouseStorage
├── qml/                          # Qt Quick 界面
│   ├── Main.qml  Splash.qml  house.js
│   ├── theme/                    # Theme（角色色/状态层/字体与动效令牌）、Icons、SvgIcon、GlassSurface
│   └── components/
│       ├── common/               # CockpitButton / Switch / Field / Combo / Slider
│       ├── devices/              # 设备卡片基类、工厂与 5 类设备卡
│       ├── controlpanel/         # 440 px 抽屉与设备/房间/场景/日志/存储/设置分页
│       ├── house/                # MyHousesDialog 房屋管理弹窗
│       ├── editor/               # 2D 平面图编辑器
│       └── customhouse/          # 自定义房屋 2D/3D 视图
├── resources/                    # 内置界面资产、图标与 Windows 版本资源
│   ├── icons/                    # app.ico（9 个尺寸）、app.png（512 px 预览）；material/ 为 110 个 SVG 图标与许可
│   ├── fonts/                    # Google Sans Flex、Noto Sans SC 常规/中等/粗体及两份 SIL OFL 1.1 许可
│   ├── sounds/                   # 28 个内嵌 WAV（UI/设备/场景）与 CREDITS.md
│   ├── splash/                   # blueprint.png（蓝图线稿）与 hero-house.png（真实 3D 场景封面）
│   └── windows/                  # SmartHomeHouse.rc：EXE 图标与版本信息
├── packaging/windows/            # 发布打包：Inno Setup 脚本、中文语言文件、图标生成器
├── tests/                        # tst_smarthome.cpp、tst_layout.cpp、tst_sky.cpp、tst_audio.cpp
├── docs/                         # 本目录
├── CMakeLists.txt                # 唯一构建入口（版本号、图标资源、smarthome_core、SmartHomeHouse、tst_*）
├── CMakePresets.json             # x64 / x86 的 Debug / Release 预设
├── README.md
└── .gitignore
```

## 2. 分层与依赖方向

| 层 | 目录 | 职责 | 依赖 |
| --- | --- | --- | --- |
| 领域层 | `core/`、`infrastructure/persistence/` | 设备/房间/场景/布局规则、几何计算、校验与持久化 | 仅 `Qt6::Core` |
| 应用外观层 | `controllers/` | 把领域能力包装为 QML 可直接使用的属性与方法 | `smarthome_core`、`Qt6::Core` |
| 启动、音频与天空效果 | `app/` | 创建并注入控制器、加载界面、安装字体、播放音效、渲染天空效果 | 控制器、`smarthome_core`、`Qt6::Quick` / `Quick3D` / `QuickControls2` / `Multimedia` 等 |
| 表现层 | `qml/` | 2D/3D 视图、控制面板、编辑器、Material 3 主题与图标 | Qt Quick / Quick 3D / Controls |
| 测试 | `tests/` | 领域规则、控制器、持久化、天空效果与音频回归测试 | `tst_smarthome` / `tst_layout` 使用 `smarthome_core` + `Qt6::Test`；`tst_sky` 使用 `Qt6::Quick` + `Qt6::Test`；`tst_audio` 使用 `Qt6::Multimedia` / `Qt6::Qml` / `Qt6::Test` |

约束：`core/` 与 `controllers/` 不引入 GUI、Widgets、Quick 或 Multimedia 类型；只有 `app/` 与 `qml/` 接触图形界面。

## 3. 目录清理记录（2026-12-25）

项目开发完成后做了一次结构整理。以下内容既不含有效实现，也未被 `CMakeLists.txt`、源码、QML 或文档引用，已删除：

- 17 个空占位目录：
  - `core/automation/`、`core/events/`
  - `infrastructure/communication/`、`infrastructure/config/`、`infrastructure/logging/`、`infrastructure/network/`、`infrastructure/storage/`
  - `qml/3d/`、`qml/dialogs/`、`qml/pages/`、`qml/styles/`
  - `resources/fonts/`、`resources/icons/`、`resources/images/`、`resources/textures/`
  - `tests/integration/`、`tests/unit/`
- 空目录 `resources/`（上述 4 个子目录删除后为空）。制作 1.0.0 发布包时重新建立了 `resources/icons/` 与 `resources/windows/`；后续界面与音效分支又实际引入了 `resources/icons/material/`、`resources/fonts/` 与 `resources/sounds/`，这些目录现在都包含有效资源，见第 6、7 节。
- 早期“拟议架构”留下的空壳占位源文件：`controllers/DeviceController.{h,cpp}`、`controllers/SceneController.{h,cpp}`，以及 `models/` 目录（`DeviceListModel`、`RoomListModel`、`SceneListModel` 各一对，共 6 个文件，仅含 `#pragma once` 或一行 `#include`）。这些文件从未参与编译，也没有任何调用方。

未改动：所有含有效内容的源码、`qml/` 界面、`docs/`、`CMakeLists.txt`、`CMakePresets.json`、`.gitignore`，以及下面列出的本机构建与 IDE 目录。清理没有改变项目功能。

## 4. 构建产物与 IDE 目录

以下目录由本机工具生成，不属于交付源码；本次整理按要求原样保留：

| 目录 | 说明 | Git 状态 |
| --- | --- | --- |
| `out/` | `CMakePresets.json` 约定的构建输出根目录（`out/build/x64-debug/` 等）；`out/package/` 为安装包部署与编译输出 | 已忽略 |
| `.dsh-build/` | 本机用于编译与运行测试的临时构建目录 | 已忽略 |
| `.vs/` | Visual Studio / Copilot 的缓存与索引 | 已忽略 |
| `.qtcreator/` | Qt Creator 的本机套件设置（`CMakeLists.txt.user`） | 被 `*.user` 规则忽略 |
| `build/` | Qt Creator 构建目录及其本地输出 | 部分历史文件仍被 Git 跟踪 |

> 这些目录可以随时删除，并由 CMake / Qt Creator 重新生成；删除前请确认没有正在运行的构建或尚未导出的文件。仓库的版本管理只应包含上表之外的源码与文档；`build/` 中的已跟踪构建产物属于历史遗留，本次未改动。

## 5. 维护约定

- 新增源码目录时，必须同时被 `CMakeLists.txt` 引用，避免留下未参与编译的“占位文件”。
- 仓库不保留空目录占位；需要声明模块归属时，在 [README](../README.md) 或本文档中说明。
- `qml/` 下的文件需加入 `qt_add_qml_module` 的 `QML_FILES`（或对应的 alias 设置）；`tests/` 下的新测试需在 `SMART_HOME_BUILD_TESTS` 分支注册。
- 内置字体在 `CMakeLists.txt` 的 `smarthome_fonts` 资源列表中显式维护；Material SVG 与 WAV 分别通过 `CONFIGURE_DEPENDS` 的 glob 自动纳入资源。新增或替换第三方素材时，同步更新对应的 README、`CREDITS.md` 与 OFL/Apache 许可文件。
- 提交前可按 [README](../README.md#构建与运行) 重新配置并运行 `ctest`，确认清理没有影响构建。

## 6. 发布与图标资源（当前 1.1.0）

1.0.0 发布版本开始引入应用图标、EXE 版本信息与 Windows 安装包，当前 1.1.0 沿用同一套发布链路并同步更新了版本号，相关文件均已纳入版本管理，**不会改变任何领域模型、控制器或界面业务逻辑**：

| 路径 | 用途 |
| --- | --- |
| `resources/icons/app.ico` | 9 个尺寸（16–256 px）的多分辨率图标；既通过 Qt 资源设置窗口/任务栏图标，也通过 `.rc` 写入 EXE，并用于安装向导与快捷方式 |
| `resources/icons/app.png` | 512 px 透明背景预览图，用于 README 与发布说明 |
| `resources/windows/SmartHomeHouse.rc` | 以资源 ID `101` 嵌入 `app.ico`，并提供 CompanyName、FileDescription、FileVersion、ProductName、ProductVersion 等 Windows 版本元数据 |
| `packaging/windows/generate_icon.py` | 使用 Pillow 程序化绘制图标的脚本；在仓库根目录运行 `python packaging\windows\generate_icon.py` 可重新生成 `app.ico` / `app.png` |
| `packaging/windows/SmartHomeHouse.iss` | Inno Setup 6.5+ 安装包脚本：简体中文、按当前用户安装（`PrivilegesRequired=lowest`）、x64、Windows 10+、AppId 固定、可选桌面快捷方式、开始菜单快捷方式、卸载与可选启动程序 |
| `packaging/windows/ChineseSimplified.isl` | Inno Setup 简体中文消息翻译文件（来自 Inno Setup 官方翻译仓库的 Unofficial 语言文件） |

- **图标集成**：`CMakeLists.txt` 在 WIN32 下启用 RC 语言并把 ICO 加入 Qt 资源；`app/AppBootstrap.cpp` 在创建窗口前调用 `QGuiApplication::setWindowIcon(QIcon(":/icons/app.ico"))`。不要尝试给 Qt Quick 的 `Window` 设置不存在的 `icon` 属性，否则运行时会报 `Cannot assign to non-existent property "icon"`。
- **版本同步**：当前版本为 `1.1.0`。升级版本时需同步修改 `CMakeLists.txt` 的 `project(... VERSION ...)`、`resources/windows/SmartHomeHouse.rc` 的 `FILEVERSION` / `PRODUCTVERSION` / 字符串版本，以及 `SmartHomeHouse.iss` 的 `MyAppVersion`、`MyAppSetupName`、`VersionInfoVersion`、`VersionInfoProductVersion`。CMake 会把版本作为 `SMART_HOME_VERSION` 编译宏注入，并在运行时通过 `QCoreApplication::applicationVersion()` 暴露给 QML。
- **安装包内容**：`windeployqt --release` 部署 Qt 运行库、QML 模块与必要插件；随后复制 `Microsoft.VC145.CRT` 目录下的 10 个 MSVC C++ 运行时 DLL 到安装目录（应用本地部署），并移除仅用于调试的 `qmltooling/`。目标电脑不需要单独安装 Qt 或 VC 可再发行包。
- **输出与发布**：`out/package/SmartHomeHouse/` 是部署暂存目录，`out/package/SmartHomeHouse-Setup-1.1.0-x64.exe` 是最终安装包；二者都被 `.gitignore` 忽略，不提交二进制产物，而是作为 GitHub Release 的资产上传。完整打包命令、校验值和发布地址见 [README](../README.md#windows-发布包制作)。

## 7. 界面资产与主题资源（Material 3 更新）

以下资源与主题定义由界面视觉、音效分支补充或更新，并由 CMake 编入 Qt 资源，运行时无需从安装目录外的位置加载：

| 路径 | 内容与接入方式 |
| --- | --- |
| `resources/fonts/` | `GoogleSansFlex.ttf`、`NotoSansSC-{Regular,Medium,Bold}.otf` 以及 `GoogleSansFlex-OFL.txt`、`NotoSansSC-OFL.txt`（SIL OFL 1.1）；`app/UiFonts.cpp` 通过 `QFontDatabase::addApplicationFont` 安装 `:/fonts/...`，由 `AppBootstrap` 在创建窗口前调用 |
| `resources/icons/material/` | 55 个 Material Symbols Rounded 图标名称的描边与填充（`_fill1`）两套 SVG，共 110 个；24 px、Apache License 2.0，来源与许可见 `README.md` 与 `LICENSE.txt`；`qml/theme/Icons.qml`、`SvgIcon.qml` 通过 `:/icons/material` 引用 |
| `resources/sounds/` | 28 个 CC0 录音 WAV，由 `SoundManager` 从 `:/sounds/` 预加载；来源、处理与许可见 `CREDITS.md` |
| `qml/theme/Theme.qml` 与 `qml/theme/GlassSurface.qml` | Material 3 角色色、交互状态层、字号/行高、动效时长与衰减曲线，以及共享毛玻璃材质；字体和动效变量由各 QML 控件统一引用 |

- **字体与排版**：应用字体回退链由 `UiFonts::install()` 设置；QML 文本统一使用 `Theme` 的字号与行高令牌并锁定文本基线，避免不同 Windows 字体环境造成布局漂移。
- **图标**：新增功能图标应优先在 `resources/icons/material/` 中补充同名描边/填充 SVG，并在 `Icons.qml` 中登记路径；不要改回依赖系统字体图标。
- **减弱动效**：`SystemMotion.h` 读取 Windows 的 `SPI_GETCLIENTAREAANIMATION` 偏好，`StartupFlow` 将结果注入 `systemAnimationsEnabled`；`Theme.motionReduced` 为真时主要状态、进出场与镜头过渡使用 100 ms 时长，非 Windows 或查询失败时保持正常动效。
- **相关校验**：`tst_sky` 直接编译 `app/sky/` 源文件验证渲染与持久化；`tst_audio` 以独立 Qt 资源嵌入 WAV 并验证目录、PCM16/44.1 kHz 格式、峰值电平、设置持久化与无音频设备降级。完整测试方法与当前结果见 [README](../README.md#验证)。
