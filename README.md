# SmartHomeHouse

基于 Qt 6 Quick / Qt Quick 3D 的全屋智能控制系统课程作业。采用统一的暗色“控制驾驶舱”设计系统、GPU 矢量蓝图启动动画、2D/3D 双向联动数字孪生视图与右侧抽屉式控制面板。

## 主要功能

- **控制驾驶舱抽屉（440 px）**：顶部全屋实时摘要（开启数、传感器室温、门锁/离线告警）、一键场景栏、房间芯片联动栏、底部 4 个分页（`设备 / 场景 / 日志 / 设置`）以及支持 **5 秒撤销（Undo）** 的批量操作提示条。
- **可视化设备卡片体系**：基于 `DeviceCardBase` + `DeviceCardFactory`，为 5 类设备提供专属交互卡片：
  - **灯（Light）**：实时光晕与 2700K–6500K 色温渐变着色灯泡，支持亮度与色温预设。
  - **空调（AirConditioner）**：270° 圆弧温控表盘（含同房间真实室温）、模式着色与变速风扇动效（关机/隐藏自动停转）。
  - **窗帘（Curtain）**：可交互小窗户布帘开合图示，支持直接在窗户上左右拖拽调节开合度。
  - **温度传感器（Sensor）**：32 px 等宽数字读数与真实运行时采样趋势折线图。
  - **门锁/安防（DoorLock）**：醒目已上锁/已解锁与布防/撤防状态，**上锁一键完成、解锁需长按 0.9 秒确认**，且“全屋关”不会误解锁。
- **2D/3D 双向深度联动**：
  - 3D 灯光实时跟随亮度与色温；客厅/主卧 3D 窗帘模型随开合度平滑伸缩；空调开启时显示按模式着色的呼吸指示环；入户门上方显示门锁状态指示柱。
  - 点击 3D/2D 中任意房间或指示模型，自动聚焦视角、打开抽屉并展开对应设备卡；在卡片点击“定位房间”可反向聚焦。
  - 2D 平面图支持日/夜双主题网格、实时灯光光晕与房间状态角标。
- **GPU 矢量启动动画**：基于 `QtQuick.Shapes` 逐笔绘出建筑蓝图、房间光晕与节点脉冲，支持点击/按键跳过及在设置页一键重播；画面淡出时无缝触发 3D 墙体升起与运镜。
- **空间管理与存储**：支持房间与设备的新增/删除（均含二次确认防呆）、场景可视化动作编排与明细预览、真实各房间开启设备柱状对比图、分类筛选日志、JSON 配置保存/加载、音频静音与音量持久化。

## 构建与运行

要求：Qt 6.5 或更高版本（含 `Quick`、`Quick3D`、`QuickControls2`、`Multimedia`，本机使用 **Qt 6.11.2 MSVC 2022 64-bit** 验证）、CMake 3.21+ 和支持 C++17 的编译器。

推荐用 Qt Creator 打开根目录 [CMakeLists.txt](CMakeLists.txt)，选择桌面套件后构建并运行 `SmartHomeHouse`。也可以在已加载 MSVC 环境的终端中：

```powershell
cmake -S . -B build -DCMAKE_PREFIX_PATH="D:/Qt/6.11.2/msvc2022_64" -DSMART_HOME_BUILD_TESTS=ON
cmake --build build --target SmartHomeHouse tst_smarthome
.\build\SmartHomeHouse.exe
```

运行单元测试（本机构建目录为 `.dsh-build`，按实际输出目录调整）：

```powershell
.\.dsh-build\tst_smarthome.exe
```

## 文档

- [用户手册](docs/user_manual.md)
- [架构说明](docs/architecture.md)
- [QML / C++ 接口说明](docs/api.md)

## 验证

- **后端单元测试**：`tst_smarthome.exe` 共 **10 项通过、0 项失败**（含 `DoorLock` 安全逻辑、JSON 存取往返与 `removeDevice` 校验）。
- **静态检查**：仓库全部 **24 个 QML 文件**通过 `qmllint`，退出码 `0`、无错误、无警告。
- **分层隔离**：`smarthome_core` 仅链接 `Qt6::Core`，不含任何 GUI 或音频依赖，可独立用于命令行程序与单元测试。
