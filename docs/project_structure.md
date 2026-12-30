# 项目结构说明

本文说明仓库的目录职责、依赖边界、构建产物与维护约定。带注释的完整目录树见 [README 的项目结构](../README.md#项目结构)，分层设计见 [架构说明](architecture.md)，QML / C++ 接口见 [API 说明](api.md)。

## 1. 顶层目录速查

| 路径 | 职责 | 关键内容 |
| --- | --- | --- |
| `app/` | 应用装配与系统服务 | `main.cpp` → `AppBootstrap` → `StartupFlow`；`UiFonts`、`SystemMotion`、`audio/SoundManager`、`sky/` 天空效果 |
| `controllers/` | C++ ↔ QML 外观层 | `SmartHomeController`、`HouseLibraryController`、`HouseEditorController` |
| `core/` | 领域模型与业务规则 | `devices/`、`home/`、`rooms/`、`scenes/`、`logging/`、`layout/`（布局元素、校验、文档与命令） |
| `infrastructure/persistence/` | 数据持久化 | `ConfigStorage`：传统全屋 JSON 配置（`Home` + `Scene`，沿用 `smarthome.txt` 的 `SmartHomeHouse` 格式并校验 `format` / `version == 1`）；`HouseStorage`：自定义房屋 JSON、草稿、导入导出与只读保护 |
| `qml/` | Qt Quick 表现层 | `Main.qml`、`Splash.qml`、`house.js`（默认 2D/3D 示范户型几何）；`theme/`；`components/{common,window,devices,controlpanel,house,editor,customhouse}/` |
| `resources/` | 随程序分发的静态资产 | `icons/`、`fonts/`、`sounds/`、`splash/`、`windows/SmartHomeHouse.rc` |
| `packaging/windows/` | Windows 发布打包 | Inno Setup 脚本、简体中文语言文件、图标生成脚本 |
| `tests/` | Qt Test 回归测试 | `tst_smarthome`、`tst_layout`、`tst_sky`、`tst_audio`，共 43 项测试 |
| `docs/` | 开发与使用文档 | 用户手册、架构说明、API 说明、项目结构说明（均已入库） |
| 仓库根目录 | 构建入口与约定 | `CMakeLists.txt`、`CMakePresets.json`、`README.md`、`.gitignore` |

### 控制面板的分页归属

`qml/components/controlpanel/` 包含 7 个 QML 文件，但底部只有 **4 个分页**：

- `ControlPanel.qml`：抽屉外壳、页签栏与公共状态。
- `DevicePage.qml`、`ScenePage.qml`、`LogPage.qml`、`SettingsPage.qml`：四个分页内容。
- `RoomPage.qml`、`StoragePage.qml`：设置页内的“空间管理”和“存储与系统”子页，不是独立底部页签。

## 2. 分层与依赖方向

```text
qml/ ──属性绑定 / 信号 / Q_INVOKABLE──▶ controllers/ ──普通 C++ 调用──▶ core/ + infrastructure/persistence/
 ▲                                                                         ▲
 └──────────────── app/：创建对象、注入上下文、加载并启动界面 ─────────────┘
```

| 层 | 组成 | 依赖约束 |
| --- | --- | --- |
| 静态核心库 `smarthome_core` | `core/`、`infrastructure/persistence/`、`controllers/` | **只链接 `Qt6::Core`**；不使用 GUI、Quick、Widgets、Multimedia 类型或 `QUndoStack` |
| 应用装配 `app/` | 应用入口、启动交接、字体/动效适配、音频与天空效果 | 链接 `smarthome_core`、`Qt6::Quick`、`Qt6::Quick3D`、`Qt6::QuickControls2`、`Qt6::Multimedia` |
| 表现层 `qml/` | 主视图、弹窗、控制面板、编辑器、主题与通用控件 | 通过上下文属性、初始属性、信号和 `Q_INVOKABLE` 方法访问后端；不直接包含 C++ 头文件 |
| 测试 `tests/` | 4 个 Qt Test 可执行文件 | `tst_smarthome`、`tst_layout` 链接 `smarthome_core` + `Qt6::Test`；`tst_sky` 链接 `Qt6::Quick` + `Qt6::Test`；`tst_audio` 链接 `Qt6::Multimedia` / `Qt6::Qml` / `Qt6::Test` |

`StartupFlow` 是装配中心，负责创建并注入控制器与服务；`core/` 与 `infrastructure/` 不反向依赖 `app/`、`qml/` 或任何界面类型。

## 3. 关键数据流

- **启动**：`AppBootstrap::run()` 创建 `StartupFlow`；`StartupFlow` 先加载独立启动页并注入 `startupState`、`windowChromeBridge`、`systemAnimationsEnabled`，再按真实阶段先创建 `SkySettings`，随后创建 `SmartHomeController`、`HouseLibraryController`、`HouseEditorController` 与 `SoundManager`，最后注入上下文与主窗口初始属性并完成首帧交接。
- **默认全屋控制**：`Main.qml` → `SmartHomeController` → `Home` / `Room` / `Scene` / `LogBook`；传统保存/加载由 `ConfigStorage` 读写单个 JSON 文件。
- **自定义户型**：`HouseEditorController` 将编辑操作包装为 `LayoutCommand` 并交给 `CommandHistory`；`HouseDocument` 负责共享墙、门窗分段、壁挂设备贴墙位置与朝向（`resolveWallDevicePlacement` / `refreshDerivedGeometry`）、校验与运行时 `Home` 转换；`HouseStorage` 以 `QSaveFile` 原子写入用户目录的 `houses/*.json` 和 `.drafts/`。`HouseLibraryController` 管理列表、切换与启用前校验，`Main.qml` 使用 `houseLibrary.activeLayout` 驱动 2D/3D 自定义房屋视图。
- **音频与天空效果**：`SoundManager` 只由用户操作反馈驱动，不参与数据加载；`SkySettings` 只持久化流星雨/飘雪偏好，渲染由 `SkyEffectItem` 及两个派生场景图项负责。

## 4. 常见改动的落点

| 要改什么 | 建议从哪里开始 |
| --- | --- |
| 新增设备类型 | `core/devices/` 与 `DeviceFactory`；`qml/components/devices/` 增加卡片并登记到 `DeviceCardFactory`；补充 `tests/tst_smarthome.cpp` 与 README 的设备说明 |
| 新增布局元素或编辑能力 | `core/layout/` 的 `LayoutItemFactory`、`LayoutValidator`、`HouseDocument`、命令类；`controllers/HouseEditorController`；`qml/components/editor/`；补充 `tests/tst_layout.cpp` |
| 新增 QML 组件/页面 | 放到 `qml/components/<类别>/`，并在 `CMakeLists.txt` 对应的 `SMART_HOME_*_QML_SOURCES` 分组（如 `SMART_HOME_PANEL_QML_SOURCES`）登记，再由 `qt_add_qml_module` 统一纳入 `QML_FILES`；新文件不会被自动发现 |
| 调整主题、图标、字体或音效 | `qml/theme/`、`resources/`、`app/UiFonts.cpp`、`app/audio/SoundManager`；同步更新素材 `CREDITS.md` / 许可文件与 README |
| 修改接口或分层 | 先改对应 `.h/.cpp`，再同步 [API 说明](api.md)、[架构说明](architecture.md) 与本页的依赖描述 |
| 升级版本或发布安装包 | `CMakeLists.txt`、`resources/windows/SmartHomeHouse.rc`、`packaging/windows/SmartHomeHouse.iss` 的版本号，以及 README 的下载与校验信息 |

## 5. 构建产物与 Git 边界

以下目录均由本机工具生成，不属于源码；**不要提交到 Git**：

| 目录 | 说明 | Git 状态 |
| --- | --- | --- |
| `out/` | `CMakePresets.json` 的构建输出根目录；`out/package/` 是发布部署与安装包暂存位置 | 已忽略 |
| `build/` | Qt Creator 的本地构建目录与产物 | 已由根目录 `.gitignore` 的 `/build/` 忽略，当前跟踪文件数为 0 |
| `.dsh-build/` | 本机临时构建与测试目录 | 已忽略 |
| `.vs/` | Visual Studio / Copilot 缓存与索引 | 已忽略 |
| `.qtcreator/` | Qt Creator 本机套件设置（`CMakeLists.txt.user`） | 已由 `.qtcreator/` 与 `*.user` 规则忽略 |

- 这些目录可以随时删除，并由 CMake / Qt Creator 重新生成；删除前请确认没有正在运行的构建或尚未导出的文件。`build/` 中已有的本地产物未被删除。
- 提交前请用 `git status --short` 和 `git ls-files` 核对；可执行文件、库、PDB、对象文件、日志、数据库及 IDE 缓存不应出现在跟踪列表中。
- `resources/` 中的图标、字体、音效和启动位图是随程序资源打包的**源码资产**，应当保留在仓库；其中 `splash/` 的旧版启动位图（`blueprint.png`、`hero-house.png`）仍随资源打包，但当前纯矢量启动画面不引用。安装包与部署副本则只作为 GitHub Release 资产上传。
- `docs/final_report.md` 与 `docs/oop_report_section.md` 为本地报告草稿，已由 `.gitignore` 排除，不属于仓库发布文档；对外文档为 [README](../README.md) 与本页所列四份已入库文档。
- 将 `build/` 移出 Git 跟踪只改变当前及后续提交，不会改写已有历史提交中的对象。

## 6. 维护约定

- `CMakeLists.txt` 是唯一构建入口。新增 C++ 源文件需加入相应目标源码列表；新增 QML 文件需加入对应的 `SMART_HOME_*_QML_SOURCES` 分组；新增测试需在 `SMART_HOME_BUILD_TESTS` 分支注册。
- 仓库不保留空目录占位；模块归属在 [README](../README.md) 或本页说明。
- 内置字体在 `CMakeLists.txt` 的 `smarthome_fonts` 资源列表中显式维护；Material SVG 与 WAV 分别通过 `CONFIGURE_DEPENDS` 的 glob 自动纳入资源。替换第三方素材时同步更新 `CREDITS.md` 与 OFL/Apache 许可文本。
- 提交前按 [README](../README.md#构建与运行) 配置并构建，运行 `ctest --test-dir out/build/x64-debug --output-on-failure`；如有 QML 变更，同时检查 `qmllint` 目标。
- 发布流程、安装包校验值、素材清单与测试结果统一维护在 [README](../README.md)，本页不再复制会随版本变化的数值，避免多处不同步。
