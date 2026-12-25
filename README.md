# SmartHomeHouse

基于 Qt 6 Quick / Qt Quick 3D 的全屋智能控制系统课程作业。采用统一的暗色“控制驾驶舱”设计系统、GPU 矢量蓝图启动动画、2D/3D 双向联动数字孪生视图、右侧抽屉式控制面板，以及**支持用户设计 2D 平面图并自动生成 3D 房屋的自定义户型编辑器**。

## 主要功能

- **控制驾驶舱抽屉（440 px）**：顶部全屋实时摘要（开启数、传感器室温、门锁/离线告警）、一键场景栏、房间芯片联动栏、底部 4 个分页（`设备 / 场景 / 日志 / 设置`）以及支持 **5 秒撤销（Undo）** 的批量操作提示条。
- **自定义房屋与 2D → 3D 编辑器（新增）**：
  - 控制面板外侧左缘配备随抽屉同步移动的 **`+`（自定义房屋）** 按钮，收起抽屉时依然可见。
  - **「我的房屋」管理面板**：内置示范户型始终标记为只读并作为每次启动的默认房屋；支持新建空白房屋、切换使用、编辑、重命名、复制、删除（二次确认）、JSON 导入/导出。
  - **简洁高效的 2D 平面图编辑器**：支持 `0.1 m` 网格与墙端/墙线吸附、拖拽矩形创建房间并**自动合并相邻共享墙**、连续画墙（`Shift` 自由角度）、门/窗吸附墙体滑移与重叠/越界红框校验、智能设备点位放置并自动归属房间。
  - **数据驱动 3D / 2D 自动生成视图**：编辑器内支持一键 **3D 预览**；主界面切换至自定义房屋后，按门窗自动分段切口生成 3D 墙体、地板与设备状态指示（限制实时 `PointLight` ≤ 8 个），并与右侧控制面板双向联动；设备状态变更自动写回本地 JSON。
  - **可靠本地存储与命令模式撤销/重做**：基于 `QSaveFile` 原子写盘至 `AppDataLocation/houses/*.json`，内置 `.drafts/` 自动恢复草稿、退出未保存提示（`保存并退出 / 不保存 / 取消`），并对损坏或高版本 JSON 文件提供明确中文报错保护。
- **可视化设备卡片体系**：基于 `DeviceCardBase` + `DeviceCardFactory`，为 5 类设备（灯、空调、窗帘、温度传感器、门锁）提供专属交互卡片（色温光晕、270° 温控表盘、窗帘拖拽开合、实时采样折线图、门锁长按 0.9 秒解锁确认）。
- **2D/3D 双向深度联动**：点击 3D/2D 中任意房间或设备指示模型，自动聚焦视角、打开抽屉并展开对应设备卡；在卡片点击“定位房间”可反向聚焦。
- **GPU 矢量启动动画**：基于 `QtQuick.Shapes` 逐笔绘出建筑蓝图、房间光晕与节点脉冲，支持点击/按键跳过及在设置页一键重播。

## 构建与运行

要求：Qt 6.5 或更高版本（含 `Quick`、`Quick3D`、`QuickControls2`、`Multimedia`，本机使用 **Qt 6.11.2 MSVC 2022 64-bit** 验证）、CMake 3.21+ 和支持 C++17 的编译器。

推荐用 Qt Creator 打开根目录 [CMakeLists.txt](CMakeLists.txt)，选择桌面套件后构建并运行 `SmartHomeHouse`。也可以在已加载 MSVC 环境的终端中：

```powershell
cmake -S . -B build -DCMAKE_PREFIX_PATH="D:/Qt/6.11.2/msvc2022_64" -DSMART_HOME_BUILD_TESTS=ON
cmake --build build --target SmartHomeHouse tst_smarthome tst_layout
.\build\SmartHomeHouse.exe
```

运行全部单元测试（本机构建目录为 `.dsh-build`，按实际输出目录调整）：

```powershell
.\.dsh-build\tst_smarthome.exe
.\.dsh-build\tst_layout.exe
```

## 文档

- [用户手册](docs/user_manual.md)
- [架构说明](docs/architecture.md)
- [QML / C++ 接口说明](docs/api.md)
- [OOP 设计说明（课程报告素材）](docs/oop_report_section.md)

## 验证

- **后端单元测试**：
  - `tst_smarthome.exe`：**10 项通过、0 项失败**（含 `DoorLock` 安全逻辑、JSON 存取往返与 `removeDevice` 校验）。
  - `tst_layout.exe`：**9 项通过、0 项失败**（含 `LayoutItem` 多态与工厂、共享墙合并与门窗墙体分段、校验规则、命令模式撤销/重做与合并、原子保存与损坏/高版本文件保护、运行时 `Home` 桥接及端到端切换与状态恢复）。
- **静态检查**：仓库全部 **31 个 QML 文件**通过 `qmllint`，退出码 `0`、无错误、无警告、无提示。
- **分层隔离**：`smarthome_core` 仅链接 `Qt6::Core`，不含任何 GUI、Widgets 或音频依赖，可独立用于命令行程序与单元测试。
