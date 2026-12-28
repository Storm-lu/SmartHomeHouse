# SmartHomeHouse

基于 Qt 6 Quick / Qt Quick 3D 的全屋智能控制系统课程作业。采用统一的暗色“控制驾驶舱”设计系统、内置字体、Material 3 控件状态与动效，搭配工业 CAD 风格的“蓝图 → 实景”启动画面、2D/3D 双向联动数字孪生视图、右侧抽屉式控制面板，以及**支持用户设计 2D 平面图并自动生成 3D 房屋的自定义户型编辑器**。

<p align="center">
  <img src="resources/icons/app.png" width="128" alt="SmartHomeHouse 应用图标">
</p>

## 下载与安装（Windows x64）

在 [GitHub Releases](https://github.com/Storm-lu/SmartHomeHouse/releases/tag/v1.1.0) 下载 [SmartHomeHouse-Setup-1.1.0-x64.exe](https://github.com/Storm-lu/SmartHomeHouse/releases/download/v1.1.0/SmartHomeHouse-Setup-1.1.0-x64.exe)（约 59.4 MiB）。该版本包含 `main` 上的内置字体、Material 3 控件与动效、真实录音音效以及自定义户型编辑器等完整功能。

- 支持 Windows 10 / 11 x64；安装包已内置 Qt 与 MSVC C++ 运行库，**目标电脑无需安装 Qt、Visual Studio 或 VC 可再发行组件**。
- 按当前用户安装（默认 `%LOCALAPPDATA%\Programs\SmartHomeHouse`），无需管理员权限；自动创建开始菜单快捷方式，桌面快捷方式可选。
- 安装向导与程序窗口使用统一的 SmartHomeHouse 图标。可在 **Windows 设置 → 应用 → 已安装的应用 → SmartHome 全屋智能驾驶舱 → 卸载** 中移除。

校验下载的安装包（校验文件：[SHA256SUMS.txt](https://github.com/Storm-lu/SmartHomeHouse/releases/download/v1.1.0/SHA256SUMS.txt)）：

```powershell
Get-FileHash .\SmartHomeHouse-Setup-1.1.0-x64.exe -Algorithm SHA256
# 0635885B1383A2DA526A4F055FA1F977C3DD9C592A654709ADB83F47E03D17CF
```

## 项目结构

```text
SmartHomeHouse/
├── app/                        # 应用入口、StartupFlow、AppBootstrap、UiFonts、SystemMotion、audio/ 音效层、sky/ 天空效果层
├── controllers/                # QML 外观层：SmartHome / HouseLibrary / HouseEditor 控制器
├── core/                       # 领域模型（仅依赖 Qt6::Core）
│   ├── devices/                # Device 基类、5 类设备、DeviceFactory
│   ├── home/  rooms/  scenes/  logging/
│   └── layout/                 # 自定义房屋布局模型、校验与 commands/ 撤销重做
├── infrastructure/persistence/ # 配置与房屋 JSON 持久化
├── qml/                        # Qt Quick 界面：Main、Splash、theme/、components/（含自绘标题栏 window/）
├── resources/                  # 应用与 Material 图标（icons/material/）、内置字体（fonts/）、音效（sounds/）、启动图与 Windows 版本资源
├── packaging/windows/          # Inno Setup 安装脚本、中文语言文件、图标生成器
├── tests/                      # Qt Test 单元测试（tst_smarthome / tst_layout / tst_sky / tst_audio）
├── docs/                       # 用户手册、架构说明、API 与 OOP 报告素材
├── CMakeLists.txt              # 唯一 CMake 构建入口
├── CMakePresets.json
├── README.md
└── .gitignore
```

目录职责、依赖方向与本次清理记录见 [项目结构说明](docs/project_structure.md)。

## 主要功能

- **控制驾驶舱抽屉（440 px）**：顶部全屋实时摘要（开启数、传感器室温、门锁/离线告警）、一键场景栏、房间芯片联动栏、底部 4 个分页（`设备 / 场景 / 日志 / 设置`）以及支持 **5 秒撤销（Undo）** 的批量操作提示条。
- **Material 3 界面与内置字体**：随程序内嵌 Google Sans Flex 与 Noto Sans SC（常规 / 中等 / 粗体），统一字号、行高与文字垂直对齐，目标电脑无需安装字体；按钮、页签、开关、芯片等控件采用 Material 3 的角色色与悬停 / 焦点 / 按下 / 禁用状态层，窗口与功能图标使用 Material Symbols Rounded 矢量图标（描边与选中填充两套）。
- **统一动效与系统“减弱动效”适配**：页签切换、抽屉与面板进出场、按钮状态、设备卡与镜头过渡使用统一的 Material 风格缓动和时长；检测到 Windows 关闭“动画效果”时，主要状态与进出场过渡缩短为 100 ms 快速过渡。
- **真实录音驱动的交互音效**：`app/audio/SoundManager` 预加载 28 个内嵌 WAV（UI / 设备 / 场景三层），按操作语义分别触发按钮轻触、页签与滑块刻度、壁灯开关、空调提示音与渐入渐出的风机声、窗帘电机随行程收束的循环声、门锁锁舌、门锁键盘布防/撤防声、四套场景提示音，以及编辑器落点/撤销与错误提示。支持每声源冷却、并发声部上限、三套轮换按钮音、静音或音量归零立即终止循环、从全屋/房间/场景关闭设备时同步淡出循环声、音量记忆以及 `<exeDir>/sounds/` 覆盖；仅响应用户操作，载入配置、刷新界面与星空动画不发声。素材来源与处理见 [音效素材与许可](resources/sounds/CREDITS.md)。
- **自定义房屋与 2D → 3D 编辑器（新增）**：
  - 控制面板外侧左缘配备随抽屉同步移动的 **`+`（自定义房屋）** 按钮，收起抽屉时依然可见。
  - **「我的房屋」管理面板**：内置示范户型始终标记为只读并作为每次启动的默认房屋；支持新建空白房屋、切换使用、编辑、重命名、复制、删除（二次确认）、JSON 导入/导出。
  - **简洁高效的 2D 平面图编辑器**：支持 `0.1 m` 网格与墙端/墙线吸附、拖拽矩形创建房间并**自动合并相邻共享墙**、连续画墙（`Shift` 自由角度）、门/窗吸附墙体滑移与重叠/越界红框校验、智能设备点位放置并自动归属房间。**右键或 `Esc` 可取消未完成的绘制与拖拽预览**（房间框选、墙段、设备/门窗/墙端点拖动），预览不进入撤销栈、不影响已提交编辑；空闲时再按一次则退出当前工具。
  - **数据驱动 3D / 2D 自动生成视图**：编辑器内支持一键 **3D 预览**；主界面切换至自定义房屋后，按门窗自动分段切口生成 3D 墙体、地板与设备状态指示（限制实时 `PointLight` ≤ 8 个），并与右侧控制面板双向联动；设备状态变更自动写回本地 JSON。
  - **可靠本地存储与命令模式撤销/重做**：基于 `QSaveFile` 原子写盘至 `AppDataLocation/houses/*.json`，内置 `.drafts/` 自动恢复草稿、退出未保存提示（`保存并退出 / 不保存 / 取消`），并对损坏或高版本 JSON 文件提供明确中文报错保护。
- **可视化设备卡片体系**：基于 `DeviceCardBase` + `DeviceCardFactory`，为 5 类设备（灯、空调、窗帘、温度传感器、门锁）提供专属交互卡片（色温光晕、270° 温控表盘、窗帘拖拽开合、实时采样折线图、门锁长按 0.9 秒后松开确认解锁）。
- **2D/3D 双向深度联动**：点击 3D/2D 中任意房间或设备指示模型，自动聚焦视角、打开抽屉并展开对应设备卡；在卡片点击“定位房间”可反向聚焦。
- **夜间流星雨**：仅在主视图夜间模式下显示，位于 3D 房屋与 2D 平面图之后（不会遮住房屋、抽屉、弹窗，日间与编辑器内不出现）。约每 2–6 秒划过一颗带渐隐拖尾的暖色流星，偶发三颗连发；切换昼夜时 600 ms 淡入淡出。可在 **设置 → 存储与系统 → 天空效果 → 夜间流星雨** 关闭，默认开启并自动保存。
- **冬季飘雪**：3D 立体与 2D 平面视图上方均可飘落柔和雪花，位于抽屉、工具条与弹窗之下，编辑房屋时暂停。雪花数量按窗口面积约每 `1920×1080` 200 片适配（上限 300 片），分远、中、近三层在大小、亮度与下落速度上区分，自然缓摆并在顶部重生；鼠标靠近时带起局部微风，停止或移出窗口后约 1 秒恢复。可在 **设置 → 存储与系统 → 天空效果 → 冬季飘雪** 关闭；12 月至次年 2 月默认开启，其他月份默认关闭，选择自动保存并在重启后保持。
- **工业 CAD 风格启动画面**：启动时先显示独立的 720×450 无边框圆角 Splash 窗口（主窗口尚未可见）。居中显示 `SmartHomeHouse`、`Copilot · v1.1.0`、版本/Qt 版权页脚、状态与细进度条；250 ms 淡入后，约 1.2 s 单次从左向右把青色蓝图线稿擦除为从实际 3D 场景一次抓取的等轴户型图。进度与六个状态跟随真实启动阶段（读取配置 → 注册设备类型 → 载入户型 → 初始化音频 → 构建三维场景 → 就绪），主窗口完成首帧绘制后约 320 ms 交叉淡入并播放墙体升起与镜头推进。点击画面或按任意键可跳过剩余等待（不会跳过仍在进行的加载）；可在 **设置 → 存储与系统 → 重播启动动画** 重播。
- **统一的玻璃质感浮层**：`qml/theme/GlassSurface.qml` 提供一套共享的毛玻璃材质（16 px 圆角、深色半透明渐变底、1 px 浅色描边与顶部高光、柔和投影、背景模糊）。右侧控制面板、悬浮的“+ / 控制面板”按钮、左上工具条、底部房间栏、编辑器工具条与属性检查器、对话框及撤销提示条均复用该组件。每个浮层只截取自身屏幕矩形后的场景层、降采样到 1/4 线性分辨率再交给 `MultiEffect` 模糊，因此日间亮色场景下仍能保持足够对比度，也不会按面板数量对全分辨率整个场景重复采样；没有场景背景时则平稳回退为纯深色玻璃底。
- **无边框窗口与原生窗口交互**：通过 Qt 6.9+ 的 `ExpandedClientAreaHint` 实现自绘标题栏，同时保留 Windows 窗口阴影与 Snap 行为。右上角的最小化 / 最大化·还原 / 关闭按钮由 `qml/components/window/` 自绘：采用内置的 Material Symbols Rounded 矢量图标（按钮 28×22 px、字形约 10×10 px，悬停底色与可点击区域随字形收拢，无独立玻璃底），颜色随背景明暗切换，带中文提示与关闭按钮的红色悬停态；抽屉展开时仍位于最上层并可点击。顶部约 36 px 空白条可拖动窗口、双击最大化或还原，拖动已最大化的窗口会先还原并跟随鼠标；四边与四角可拉伸窗口，最小尺寸 840×520，最大化时不会遮住任务栏。仍恢复 `WS_MINIMIZEBOX` / `WS_MAXIMIZEBOX`，因此任务栏最小化/还原、Win+方向键与 Alt+F4 等系统行为可用；自绘关闭按钮同样调用 `window.close()`，保留编辑器的未保存确认与配置保存流程。控制面板展开时“+”按钮变暗禁用，打开「我的房屋」或进入编辑器时控制面板入口变暗禁用，避免两个浮层互相遮挡，关闭当前浮层后自动恢复。

## 构建与运行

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

安装包输出为 `out/package/SmartHomeHouse-Setup-1.1.0-x64.exe`（约 59.4 MiB），它是按当前用户安装的 Inno Setup 单文件安装程序，内含 Qt 模块、QML 模块、`platforms` / `imageformats` / `iconengines` / `multimedia` 等运行组件、MSVC 运行库及可选的桌面快捷方式；`qmltooling` 调试插件不随发布包分发。

应用图标由 [generate_icon.py](packaging/windows/generate_icon.py) 用 Pillow 程序化生成，源码结果保存在 `resources/icons/`。需要重新绘制时执行：

```powershell
python packaging\windows\generate_icon.py
```

生成器输出多尺寸 `app.ico`（16–256 px）与 README 预览图 `app.png`。`resources/windows/SmartHomeHouse.rc` 将 ICO 嵌入 EXE 并提供 Windows 版本信息，CMake 同时把 ICO 编入 Qt 资源供运行时设置窗口与任务栏图标、以及 Inno Setup 显示安装向导图标。**升级版本号时**，需同步修改 [CMakeLists.txt](CMakeLists.txt) 的 `project(... VERSION ...)`、[SmartHomeHouse.rc](resources/windows/SmartHomeHouse.rc) 的版本字段和 [SmartHomeHouse.iss](packaging/windows/SmartHomeHouse.iss) 的版本定义 / `VersionInfoVersion` / `OutputBaseFilename`。

## 文档

- [项目结构说明](docs/project_structure.md)
- [用户手册](docs/user_manual.md)
- [架构说明](docs/architecture.md)
- [QML / C++ 接口说明](docs/api.md)
- [音效素材来源与 CC0 许可](resources/sounds/CREDITS.md)
- [Material Symbols Rounded 图标说明与 Apache 2.0 许可](resources/icons/material/README.md)
- [内置字体许可：Google Sans Flex（SIL OFL 1.1）](resources/fonts/GoogleSansFlex-OFL.txt) / [Noto Sans SC（SIL OFL 1.1）](resources/fonts/NotoSansSC-OFL.txt)
- [OOP 设计说明（课程报告素材）](docs/oop_report_section.md)

## 验证

- **构建**（2026-12-28）：在 Windows + Qt 6.11.2 MSVC 2022 x64 环境下，使用 CMake 4.3.1 与 Visual Studio NMake 生成器完整构建 `SmartHomeHouse` 及四个测试目标成功（含 QML 缓存编译与字体 / 图标 / 音效资源打包）。
- **单元测试**（2026-12-28 重新构建并运行，`ctest` 4/4 通过，四个套件合计 38 项通过、0 项失败）：
  - `tst_smarthome.exe`：**10 项通过、0 项失败**（含 `DoorLock` 安全逻辑、JSON 存取往返与 `removeDevice` 校验）。
  - `tst_layout.exe`：**10 项通过、0 项失败**（含 `LayoutItem` 多态与工厂、共享墙合并与门窗墙体分段、校验规则、命令模式撤销/重做与合并、原子保存与损坏/高版本文件保护、运行时 `Home` 桥接、端到端切换与状态恢复及未完成操作取消）。
  - `tst_sky.exe`：**12 项通过、0 项失败**（流星雨与冬季飘雪的渲染、数量适配、分层摆动、鼠标微风及持久化）。
  - `tst_audio.exe`：**6 项通过、0 项失败**（28 个内嵌 WAV 的 UI/设备/场景目录完整性、RIFF PCM16/44.1 kHz 格式、时长与峰值电平，以及音量/静音设置持久化、重复写入去抖、无音频设备时公共 API 安全降级；测试使用独立临时 INI 配置，不读写真实用户设置）。
- **QML 静态检查**（2026-12-28）：通过 CMake 的 `SmartHomeHouse_qmllint` 目标检查全部 QML，退出码 `0`、**0 条警告**。已移除 15 个面板 / 卡片 / 编辑器文件中 88 处布局管理项上冗余的 `height` 绑定（保留原有 `Layout.preferredHeight`）；对 `qml/theme/Theme.qml` 中由 `StartupFlow` 注入的 `systemAnimationsEnabled` 上下文属性访问，使用局部 `qmllint disable unqualified` 并注明原因，消除 1 条 `[unqualified]` 警告。
- **无边框窗口交互**（合并前手工验收）：在 150% DPI 的 Windows 桌面上实测顶栏拖动、双击最大化/还原、四边与四角拉伸、最小尺寸限制（窗口最小 840×520，展开抽屉不裁切）、任务栏与 Win+方向键，以及关闭按钮与 Alt+F4 正常退出。另验证了抽屉展开时“+”按钮变暗且无法打开「我的房屋」，以及「我的房屋」/编辑器打开时控制面板入口保持禁用；标题栏图标在日间/夜间与抽屉展开时自动切换墨色。全部通过。
- **分层隔离**：`smarthome_core` 仅链接 `Qt6::Core`，不含任何 GUI、Widgets 或音频依赖，可独立用于命令行程序与单元测试。
- **Windows 发布包（2026-12-28，v1.1.0）**：x64 Release 构建（103/103 目标）、`windeployqt` 部署与 Inno Setup 编译均成功；安装包 `SmartHomeHouse-Setup-1.1.0-x64.exe` 为 62,242,751 字节（约 59.36 MiB），SHA-256 为 `0635885B1383A2DA526A4F055FA1F977C3DD9C592A654709ADB83F47E03D17CF`。在临时目录完成静默安装 → 启动 → 静默卸载验证：安装版可独立启动并渲染 3D 驾驶舱，进程加载安装目录内的 Qt6Core / Qt6Quick / Qt6Gui 与 MSVCP140 / VCRUNTIME140；测试安装已卸载，未在目标机器遗留程序、注册表卸载项或快捷方式。`qmltooling` 未随包分发。
