# 项目结构说明

本文说明仓库的目录职责、依赖边界、构建产物与维护约定，覆盖 Windows 桌面端、Android 移动端与两端共享的业务核心。带注释的完整目录树见 [README 的项目结构](../README.md#项目结构)，分层设计见 [架构说明](architecture.md)，QML / C++ 接口见 [API 说明](api.md)，Android 构建与验证见 [移动端文档入口](../mobile-docs/README.md)。

## 1. 顶层目录速查

| 路径 | 职责 | 关键内容 |
| --- | --- | --- |
| `app/` | 桌面应用装配与两端共用服务 | `main.cpp` → `AppBootstrap` → `StartupFlow`（仅桌面）；`UiFonts`、`audio/SoundManager`、`sky/` 天空效果由两端复用；`SystemMotion` 仅桌面使用 |
| `mobile/` | Android 应用与竖屏界面 | `main.cpp`、`mobile.cmake`、`startup/MobileStartupFlow`、`storage/MobileStorage`、`qml/`、`android/`；独立目标 `SmartHomeMobile` |
| `controllers/` | C++ ↔ QML 外观层（共享静态库） | `SmartHomeController`、`HouseLibraryController`、`HouseEditorController`；Android 端只注入 `SmartHomeController` |
| `core/` | 领域模型与业务规则 | `devices/`、`home/`、`rooms/`、`scenes/`、`logging/`、`layout/`（布局元素、校验、文档与命令） |
| `infrastructure/persistence/` | 数据持久化 | `ConfigStorage`：传统全屋 JSON 配置（`Home` + `Scene`，沿用 `smarthome.txt` 的 `SmartHomeHouse` 格式并校验 `format` / `version == 1`）；`HouseStorage`：自定义房屋 JSON、草稿、导入导出与只读保护 |
| `qml/` | Windows 桌面端 Qt Quick 表现层 | `Main.qml`、`Splash.qml`、`house.js`（默认 2D/3D 示范户型几何）；`theme/`；`components/{common,window,devices,controlpanel,house,editor,customhouse}/`；Android 复用其中的 `theme/`、`common/`、`devices/` 与 `house.js` |
| `resources/` | 静态源码资产 | `icons/`、`fonts/`、`sounds/` 随应用打包；`splash/` 仅保留不再引用的旧版启动位图源码，不参与打包；`windows/SmartHomeHouse.rc` 仅用于 Windows 桌面端 |
| `packaging/windows/` | Windows 发布打包 | Inno Setup 脚本、简体中文语言文件、图标生成脚本 |
| `tests/` | 桌面端 Qt Test 回归测试 | `tst_smarthome`、`tst_layout`、`tst_sky`、`tst_audio`，共 35 个测试函数；QtTest 连同 8 个 fixture 项共报告 43 项；Android kit 不构建这些目标 |
| `docs/` | 中文公开文档 | 用户手册（Windows 与 Android）、架构说明、API 说明、项目结构说明（Windows、Android 与共享核心） |
| `mobile-docs/` | 英文 Android 公开文档 | 移动端入口、`ANDROID_BUILD.md`、`PARITY_CHECKLIST.md` 与截图证据；`HANDOFF.md`、`STEP*.md` 仅本地保留 |
| 仓库根目录 | 构建入口与约定 | `CMakeLists.txt`（Android kit 下会引入 `mobile/mobile.cmake`）、`CMakePresets.json`（桌面 x64 / x86 预设）、`README.md`、`.gitignore` |

### 控制面板的分页归属

`qml/components/controlpanel/` 包含 7 个 QML 文件，但底部只有 **4 个分页**：

- `ControlPanel.qml`：抽屉外壳、页签栏与公共状态。
- `DevicePage.qml`、`ScenePage.qml`、`LogPage.qml`、`SettingsPage.qml`：四个分页内容。
- `RoomPage.qml`、`StoragePage.qml`：设置页内的“空间管理”和“存储与系统”子页，不是独立底部页签。

Android 端不使用上述桌面抽屉 QML，而在 `mobile/qml/` 中实现自己的竖屏外壳与 `DevicePage`、`ScenePage`、`LogPage`、`SettingsPage`、`RoomPage`、`StoragePage`；设备卡片与主题、通用控件继续复用 `qml/components/devices/`、`qml/components/common/` 与 `qml/theme/`。

## 2. 分层与依赖方向

```text
Windows qml/ ───────────────┐
                            ├──▶ controllers/ ──普通 C++ 调用──▶ core/ + infrastructure/persistence/
Android mobile/qml/ ────────┘
        ▲
        └── 装配：桌面 app/StartupFlow；Android mobile/main.cpp + MobileStartupFlow
```

| 层 | 组成 | 依赖约束 |
| --- | --- | --- |
| 静态核心库 `smarthome_core` | `core/`、`infrastructure/persistence/`、`controllers/` | **只链接 `Qt6::Core`**；不使用 GUI、Quick、Widgets、Multimedia 类型或 `QUndoStack` |
| 桌面应用 `app/` | 桌面入口、启动交接、字体/动效适配、共享音频与天空服务 | 链接 `smarthome_core`、`Qt6::Quick`、`Qt6::Quick3D`、`Qt6::QuickControls2`、`Qt6::Multimedia` |
| Android 应用 `mobile/` | `SmartHomeMobile` 目标入口、单窗口启动叠加层、数据路径适配、竖屏 QML 与 Android 资源 | 链接同一个 `smarthome_core`、`app/UiFonts`、`app/audio`、`app/sky`、Qt Quick / Quick 3D / Controls / Multimedia 与共享 QML 资源；不链接或加载桌面启动窗口 |
| 桌面表现层 `qml/` | 主视图、弹窗、控制面板、编辑器、主题与通用控件 | 通过上下文属性、初始属性、信号和 `Q_INVOKABLE` 方法访问后端；不直接包含 C++ 头文件 |
| Android 表现层 `mobile/qml/` | 竖屏 3D/2D 主界面、底部抽屉、设备/场景/日志/设置页面与启动叠加层 | 只通过 `homeBackend`、`soundManager`、`skySettings`、`mobileStorage`、`startupState` 与 `systemAnimationsEnabled` 等上下文属性访问后端；不直接包含 C++ 头文件 |
| 测试 `tests/` | 4 个 Qt Test 可执行文件（仅桌面端） | `tst_smarthome`、`tst_layout` 链接 `smarthome_core` + `Qt6::Test`；`tst_sky` 链接 `Qt6::Quick` + `Qt6::Test`；`tst_audio` 链接 `Qt6::Multimedia` / `Qt6::Qml` / `Qt6::Test`；Android 端无自动化测试目标，当前靠模拟器运行检查和真机待验 |

桌面端由 `app/StartupFlow` 负责创建并注入控制器与服务；Android 端由 `mobile/main.cpp` 创建共享业务对象、`MobileStorage` 与 `MobileStartupFlow` 并注入 `MobileMain.qml`。两个入口都不要求 `core/`、`infrastructure/` 或 `controllers/` 反向依赖 `app/`、`mobile/`、`qml/` 或任何界面类型。

## 3. 关键数据流

- **启动**：`AppBootstrap::run()` 创建 `StartupFlow`；`StartupFlow` 先加载独立启动页并注入 `startupState`、`windowChromeBridge`、`systemAnimationsEnabled`，再按真实阶段先创建 `SkySettings`，随后创建 `SmartHomeController`、`HouseLibraryController`、`HouseEditorController` 与 `SoundManager`，最后注入上下文与主窗口初始属性并完成首帧交接。
- **Android 启动与数据**：`mobile/main.cpp` 设置应用身份、安装字体并创建 `SmartHomeController`、`SoundManager`、`SkySettings`、`MobileStorage` 与 `MobileStartupFlow`；`MobileStartupFlow` 在同一窗口中协调启动叠加层、真实进度、约 2.6 秒最短展示、320 ms 交接与重播，`main.cpp` 把 `frameSwapped` 排入其场景首帧就绪回调。`MobileStorage` 只把相对路径解析到 `QStandardPaths::AppDataLocation`，保存与加载仍复用共享的 `ConfigStorage` / `HouseStorage` 格式，属于 Android 自己的应用数据目录。
- **默认全屋控制**：`Main.qml` → `SmartHomeController` → `Home` / `Room` / `Scene` / `LogBook`；传统保存/加载由 `ConfigStorage` 读写单个 JSON 文件。
- **自定义户型**：`HouseEditorController` 将编辑操作包装为 `LayoutCommand` 并交给 `CommandHistory`；`HouseDocument` 负责共享墙、门窗分段、壁挂设备贴墙位置与朝向（`resolveWallDevicePlacement` / `refreshDerivedGeometry`）、校验与运行时 `Home` 转换；`HouseStorage` 以 `QSaveFile` 原子写入用户目录的 `houses/*.json` 和 `.drafts/`。`HouseLibraryController` 管理列表、切换与启用前校验，`Main.qml` 使用 `houseLibrary.activeLayout` 驱动 2D/3D 自定义房屋视图。
- **音频与天空效果**：`SoundManager` 只由用户操作反馈驱动，不参与数据加载；`SkySettings` 只持久化流星雨/飘雪偏好，渲染由 `SkyEffectItem` 及两个派生场景图项负责。

## 4. 常见改动的落点

| 要改什么 | 建议从哪里开始 |
| --- | --- |
| 新增设备类型 | `core/devices/` 与 `DeviceFactory`；`qml/components/devices/` 增加卡片并登记到 `DeviceCardFactory`；补充 `tests/tst_smarthome.cpp` 与 README 的设备说明 |
| 新增布局元素或编辑能力 | `core/layout/` 的 `LayoutItemFactory`、`LayoutValidator`、`HouseDocument`、命令类；`controllers/HouseEditorController`；`qml/components/editor/`；补充 `tests/tst_layout.cpp` |
| 新增 QML 组件/页面 | 放到 `qml/components/<类别>/`，并在 `CMakeLists.txt` 对应的 `SMART_HOME_*_QML_SOURCES` 分组（如 `SMART_HOME_PANEL_QML_SOURCES`）登记，再由 `qt_add_qml_module` 统一纳入 `QML_FILES`；新文件不会被自动发现 |
| 修改 Android 页面或启动流程 | 竖屏页面在 `mobile/qml/`，页面/组件登记在 `mobile/mobile.cmake` 的移动端 QML 源列表；启动协调在 `mobile/startup/MobileStartupFlow`，入口在 `mobile/main.cpp`；共享主题、设备卡与音频/天空服务的改动同时影响桌面端与 Android 端 |
| 调整主题、图标、字体或音效 | `qml/theme/`、`resources/`、`app/UiFonts.cpp`、`app/audio/SoundManager`；同步更新素材 `CREDITS.md` / 许可文件与 README |
| 修改接口或分层 | 先改对应 `.h/.cpp`，再同步 [API 说明](api.md)、[架构说明](architecture.md) 与本页的依赖描述 |
| 升级 Windows 版本或发布安装包 | `CMakeLists.txt`、`resources/windows/SmartHomeHouse.rc`、`packaging/windows/SmartHomeHouse.iss` 的版本号，以及 README 的下载与校验信息 |
| 升级 Android 版本或发布 APK | `mobile/mobile.cmake` 的 `SMART_HOME_MOBILE_VERSION`、`SMART_HOME_ANDROID_VERSION_CODE`，以及根 README、用户手册的 Android 部分、`mobile-docs/README.md` 与 `mobile-docs/ANDROID_BUILD.md` 中的版本、产物与校验记录 |

## 5. 构建产物与 Git 边界

以下目录均由本机工具生成，不属于源码；**不要提交到 Git**：

| 目录 | 说明 | Git 状态 |
| --- | --- | --- |
| `out/` | 桌面预设与 Android 构建输出根目录；`out/package/` 是 Windows 发布部署与安装包暂存位置；`out/build/artifacts/` 保存本机签名后的 APK | 已忽略 |
| `build/` | Qt Creator 的本地构建目录与产物 | 已由根目录 `.gitignore` 的 `/build/` 忽略，当前跟踪文件数为 0 |
| `.dsh-build/` | 本机临时构建与测试目录 | 已忽略 |
| `.vs/` | Visual Studio / Copilot 缓存与索引 | 已忽略 |
| `.qtcreator/` | Qt Creator 本机套件设置（`CMakeLists.txt.user`） | 已由 `.qtcreator/` 与 `*.user` 规则忽略 |

- 这些目录可以随时删除，并由 CMake / Qt Creator 重新生成；删除前请确认没有正在运行的构建或尚未导出的文件。`build/` 中已有的本地产物未被删除。
- 提交前请用 `git status --short` 和 `git ls-files` 核对；可执行文件、库、PDB、对象文件、日志、数据库及 IDE 缓存不应出现在跟踪列表中。
- `resources/` 中的图标、字体、音效和旧版启动位图都是保存在仓库中的**源码资产**；其中桌面 `app.ico`、两端共用的字体与音效、Material SVG，以及 Windows `.rc` 参与资源打包，当前纯矢量启动画面不读取 `splash/`，该目录的旧版位图（`blueprint.png`、`hero-house.png`）仅保留源码、不参与打包。安装包与部署副本则只作为 GitHub Release 资产上传。
- 公开文档包括根 [README](../README.md)、`docs/` 中本页列出的四份文档，以及 `mobile-docs/` 中的 [README](../mobile-docs/README.md)、[ANDROID_BUILD.md](../mobile-docs/ANDROID_BUILD.md)、[PARITY_CHECKLIST.md](../mobile-docs/PARITY_CHECKLIST.md) 和 13 张截图证据。`docs/final_report.md`、`docs/oop_report_section.md`、`mobile-docs/HANDOFF.md` 与 `mobile-docs/STEP*.md` 均为本地草稿或代理交接文件，由 `.gitignore` 排除，不属于公开仓库文档。
- 将 `build/` 移出 Git 跟踪只改变当前及后续提交，不会改写已有历史提交中的对象。

## 6. 维护约定

- 根 `CMakeLists.txt` 是唯一构建入口，Android kit 下由它引入 `mobile/mobile.cmake`；`mobile/mobile.cmake` 定义独立的 `SmartHomeMobile` 目标及其 QML 列表。新增 C++ 源文件需加入相应目标源码列表；新增桌面 QML 文件需加入根 CMake 的 `SMART_HOME_*_QML_SOURCES` 分组，新增 Android QML 文件需加入 `mobile/mobile.cmake` 的列表；新增测试需在 `SMART_HOME_BUILD_TESTS` 分支注册。Android 端沿用桌面端 `house.js`、主题、通用控件与设备卡，修改这些共享文件后必须核对两端。
- 仓库不保留空目录占位；模块归属在 [README](../README.md) 或本页说明。
- 内置字体在 `CMakeLists.txt` 的 `smarthome_fonts` 资源列表中显式维护；Material SVG 与 WAV 分别通过 `CONFIGURE_DEPENDS` 的 glob 自动纳入资源。替换第三方素材时同步更新 `CREDITS.md` 与 OFL/Apache 许可文本。
- 桌面端提交前按 [README](../README.md#构建与运行) 配置并构建，运行 `ctest --test-dir out/build/x64-debug --output-on-failure`；如有桌面 QML 变更，同时检查 `SmartHomeHouse_qmllint` 目标。改动共享核心、共享 QML、共享资源或 CMake 后，还须按 [Android 构建运行指南](../mobile-docs/ANDROID_BUILD.md) 构建 Android 端并重新运行现有桌面测试。
- Windows 发布流程、安装包校验值、素材清单与桌面测试记录维护在根 [README](../README.md)；Android 的工具链、构建/签名/安装命令、APK 校验值与模拟器记录维护在 [ANDROID_BUILD.md](../mobile-docs/ANDROID_BUILD.md)，当前状态与真机待验项维护在 [移动端文档入口](../mobile-docs/README.md)，功能范围与验证标记维护在 [功能对齐清单](../mobile-docs/PARITY_CHECKLIST.md)。Android 下载与校验信息同时出现在根 README 和用户手册，修改版本或产物时须一并更新。
