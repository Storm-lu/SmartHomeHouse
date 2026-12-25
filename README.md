# SmartHomeHouse

基于 Qt 6 Quick / Qt Quick 3D 的全屋智能控制系统课程作业。项目保留了原有的法式中古风 3D 户型与启动动画，并将设备、房间、场景、日志、配置存取及全屋开关整合进右侧抽屉式控制面板。

## 主要功能

- **设备**：按 ID 搜索；开关灯、空调、窗帘、传感器；拖动滑块调节亮度、色温、目标温度、窗帘开合度；切换空调模式；按房间和类型添加设备。
- **房间**：按房间查看开启数量，支持整间开启/关闭、查询、删除、添加房间以及全屋状态查询。
- **场景**：启停内置的回家、离家、睡眠、观影场景；创建自定义场景并添加设备动作。
- **日志**：实时统计开启设备数和场景执行次数，显示最近的操作日志。
- **存储**：把房间、设备、场景保存为 JSON 配置文件，并可重新加载；提供退出程序按钮。
- **底部快捷按钮**：选择户型视图底部某个房间后，可按房间开关灯；另有全屋开启、全屋关闭。

## 构建与运行

要求：Qt 6.5 或更高版本（含 Qt Quick 3D，本机使用 Qt 6.11.2 MSVC 2022 64-bit 验证）、CMake 3.20+ 和支持 C++17 的编译器。

推荐用 Qt Creator 打开根目录的 `CMakeLists.txt`，选择桌面套件后构建并运行 `SmartHomeHouse`。也可以在已加载 MSVC 环境的终端中：

```powershell
cmake -S . -B build -DCMAKE_PREFIX_PATH="D:/Qt/6.11.2/msvc2022_64" -DSMART_HOME_BUILD_TESTS=ON
cmake --build build --target SmartHomeHouse
.\build\SmartHomeHouse.exe
```

运行单元测试（本机构建目录为 `.dsh-build`，按实际输出目录调整）：

```powershell
.\build\tst_smarthome.exe
```

## 文档

- [用户手册](docs/user_manual.md)
- [架构说明](docs/architecture.md)
- [QML / C++ 接口说明](docs/api.md)

## 验证

- 后端控制器单元测试：9 项通过，0 项失败。
- 控制面板 6 个 QML 文件通过 `qmllint`，退出码 0、无警告。
- 已在本机以发布前的最终构建实测：抽屉展开、五个分页、开关/滑块/下拉框、设备与房间的新增删除、场景启停与执行、自定义场景与动作、统计与日志刷新、保存/加载及错误提示、底部快捷按钮和退出程序。
