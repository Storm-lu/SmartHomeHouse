# 项目结构说明

本文档描述 SmartHomeHouse 开发完成后的目录布局、依赖方向与维护约定。功能概览见 [README](../README.md)，分层设计见 [架构说明](architecture.md)，接口见 [API 说明](api.md)。

## 1. 源码目录总览

```text
SmartHomeHouse/
├── app/                          # 应用入口与启动引导
│   ├── main.cpp
│   ├── AppBootstrap.{h,cpp}
│   └── audio/                    # SoundManager、SoundSynthesizer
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
│   ├── theme/                    # Theme、Icons、SvgIcon
│   └── components/
│       ├── common/               # CockpitButton / Switch / Field / Combo / Slider
│       ├── devices/              # 设备卡片基类、工厂与 5 类设备卡
│       ├── controlpanel/         # 440 px 抽屉与设备/房间/场景/日志/存储/设置分页
│       ├── house/                # MyHousesDialog 房屋管理弹窗
│       ├── editor/               # 2D 平面图编辑器
│       └── customhouse/          # 自定义房屋 2D/3D 视图
├── tests/                        # tst_smarthome.cpp、tst_layout.cpp
├── docs/                         # 本目录
├── CMakeLists.txt                # 唯一构建入口（smarthome_core、SmartHomeHouse、tst_*）
├── CMakePresets.json             # x64 / x86 的 Debug / Release 预设
├── README.md
└── .gitignore
```

## 2. 分层与依赖方向

| 层 | 目录 | 职责 | 依赖 |
| --- | --- | --- | --- |
| 领域层 | `core/`、`infrastructure/persistence/` | 设备/房间/场景/布局规则、几何计算、校验与持久化 | 仅 `Qt6::Core` |
| 应用外观层 | `controllers/` | 把领域能力包装为 QML 可直接使用的属性与方法 | `smarthome_core`、`Qt6::Core` |
| 启动与音频 | `app/` | 创建并注入控制器、加载界面、播放音效 | 控制器、`Qt6::Multimedia` 等 |
| 表现层 | `qml/` | 2D/3D 视图、控制面板、编辑器与主题 | Qt Quick / Quick 3D / Controls |
| 测试 | `tests/` | 领域规则、控制器与持久化回归测试 | `smarthome_core`、`Qt6::Test` |

约束：`core/` 与 `controllers/` 不引入 GUI、Widgets、Quick 或 Multimedia 类型；只有 `app/` 与 `qml/` 接触图形界面。

## 3. 目录清理记录（2026-12-25）

项目开发完成后做了一次结构整理。以下内容既不含有效实现，也未被 `CMakeLists.txt`、源码、QML 或文档引用，已删除：

- 17 个空占位目录：
  - `core/automation/`、`core/events/`
  - `infrastructure/communication/`、`infrastructure/config/`、`infrastructure/logging/`、`infrastructure/network/`、`infrastructure/storage/`
  - `qml/3d/`、`qml/dialogs/`、`qml/pages/`、`qml/styles/`
  - `resources/fonts/`、`resources/icons/`、`resources/images/`、`resources/textures/`
  - `tests/integration/`、`tests/unit/`
- 空目录 `resources/`（上述 4 个子目录删除后为空）。
- 早期“拟议架构”留下的空壳占位源文件：`controllers/DeviceController.{h,cpp}`、`controllers/SceneController.{h,cpp}`，以及 `models/` 目录（`DeviceListModel`、`RoomListModel`、`SceneListModel` 各一对，共 6 个文件，仅含 `#pragma once` 或一行 `#include`）。这些文件从未参与编译，也没有任何调用方。

未改动：所有含有效内容的源码、`qml/` 界面、`docs/`、`CMakeLists.txt`、`CMakePresets.json`、`.gitignore`，以及下面列出的本机构建与 IDE 目录。清理没有改变项目功能。

## 4. 构建产物与 IDE 目录

以下目录由本机工具生成，不属于交付源码；本次整理按要求原样保留：

| 目录 | 说明 | Git 状态 |
| --- | --- | --- |
| `out/` | `CMakePresets.json` 约定的构建输出根目录（`out/build/x64-debug/` 等） | 已忽略 |
| `.dsh-build/` | 本机用于编译与运行测试的临时构建目录 | 已忽略 |
| `.vs/` | Visual Studio / Copilot 的缓存与索引 | 已忽略 |
| `.qtcreator/` | Qt Creator 的本机套件设置（`CMakeLists.txt.user`） | 被 `*.user` 规则忽略 |
| `build/` | Qt Creator 构建目录及其本地输出 | 部分历史文件仍被 Git 跟踪 |

> 这些目录可以随时删除，并由 CMake / Qt Creator 重新生成；删除前请确认没有正在运行的构建或尚未导出的文件。仓库的版本管理只应包含上表之外的源码与文档；`build/` 中的已跟踪构建产物属于历史遗留，本次未改动。

## 5. 维护约定

- 新增源码目录时，必须同时被 `CMakeLists.txt` 引用，避免留下未参与编译的“占位文件”。
- 仓库不保留空目录占位；需要声明模块归属时，在 [README](../README.md) 或本文档中说明。
- `qml/` 下的文件需加入 `qt_add_qml_module` 的 `QML_FILES`（或对应的 alias 设置）；`tests/` 下的新测试需在 `SMART_HOME_BUILD_TESTS` 分支注册。
- 提交前可按 [README](../README.md#构建与运行) 重新配置并运行 `ctest`，确认清理没有影响构建。
