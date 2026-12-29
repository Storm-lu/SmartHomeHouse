# SmartHomeHouse 课程设计报告（最终汇总草稿）

> **文档状态：待用户审阅**。本稿由现有项目文档、最终代码与本地实测结果汇总而成；个人/课程信息与运行截图需由用户补充。答辩或提交前请按官方作业说明核对交付形态、命名和格式要求。
>
> 相关文档：[README](../README.md) · [架构说明](architecture.md) · [API 说明](api.md) · [用户手册](user_manual.md) · [项目结构说明](project_structure.md) · [面向对象设计说明](oop_report_section.md)

## 0. 封面信息（待填写）

| 项目 | 内容 |
| --- | --- |
| 课程名称 | `[待用户填写]` |
| 题目 | SmartHomeHouse 智能家居管理系统 |
| 学院 / 专业 / 班级 | `[待用户填写]` |
| 姓名 / 学号 / 组员 | `[待用户填写]` |
| 指导教师 | `[待用户填写]` |
| 提交日期 | `[待用户填写]`（官方截止：2027-01-10 23:59） |

## 1. 项目概述与范围

SmartHomeHouse 是一个基于 **Qt 6 / C++17 / Qt Quick / Qt Quick 3D** 的桌面智能家居应用。项目以一座内置示范住宅为默认只读场景，集中管理照明、温控、窗帘、安防、环境感知等设备，并提供场景联动、告警、操作日志、音量与夜间天空效果等能力。

项目还实现了可视化自定义房屋编辑器：用户可在 2D 平面图中创建房间、绘制/合并墙体、放置门窗与设备，命令模式支持撤销/重做，布局以带版本号的 JSON 原子保存；保存后的自定义房屋可切换为当前住宅，并在 3D 视图、控制面板与设备卡片之间双向联动。

**本期收尾范围**：按照项目交接文档完成基线复核、壁挂设备朝向修复、自动化持久化与兼容性测试、构建/报告文档同步及交互细节修正。**不新增设备或功能，不做无关重构**。经用户确认，作业不要求独立命令行可执行文件，因此交付形态为 Windows 桌面应用与无 GUI 的核心静态库，不新增 CLI。

## 2. 功能与需求覆盖

| 模块 | 已实现内容 | 主要实现位置 |
| --- | --- | --- |
| 内置示范住宅 | 8 个房间、14 个设备，启动默认加载且只读 | `qml/house.js`、`SmartHomeController` |
| 设备体系 | 8 类设备：灯、空调、窗帘、温度传感器、门锁、吊扇、电视、空气净化器；统一多态接口与表驱动工厂 | `core/devices/` |
| 设备卡片 | 8 类专属交互卡片；门锁保留长按 0.9 秒后松开确认解锁的安全逻辑 | `qml/components/devices/` |
| 全屋控制 | 一键全关、场景执行、告警提示、传感器数据、5 秒撤销批量操作、日志、设置持久化 | `SmartHomeController`、`qml/components/controlpanel/` |
| 2D/3D 联动 | 3D 房屋与 2D 平面图随当前住宅和设备状态更新，支持房间/设备定位与昼夜、星空、飘雪效果 | `Main.qml`、`app/sky/`、控制器 |
| 自定义房屋编辑 | 房间矩形绘制、相邻共享墙合并、连续画墙、门窗墙体吸附、设备点位、属性检查器、撤销/重做、草稿恢复、退出未保存确认 | `HouseEditorController`、`core/layout/`、`qml/components/editor/` |
| 本地持久化 | 带 `schemaVersion` 的 JSON；`QSaveFile` 原子写入；损坏及高版本文件保护；导入/导出、复制、重命名、删除 | `HouseStorage`、`HouseLibraryController` |
| 壁挂设备 | 空调、温度传感器、电视吸附 0.75 m 内最近墙体，位置取墙中线投影点并朝向房间；共享墙按指针所在侧选房间；随墙体移动/复制/删除/撤销/保存重载保持正确 | `HouseDocument::resolveWallDevicePlacement`、`HouseEditorController` |
| 桌面体验 | 无边框窗口、自绘窗口按钮、毛玻璃浮层、内嵌字体/矢量图标、启动动画、28 个内嵌 WAV 音效、减弱动效适配 | `qml/`、`app/audio/`、`app/startup/` |

完整操作说明见 [用户手册](user_manual.md)。

## 3. 系统架构

项目采用分层与接口隔离设计：

```text
QML 表现层（qml/）
  主界面、驾驶舱抽屉、设备卡片、编辑器、2D/3D 视图、窗口与动效
        ↓ 属性 / 信号 / 槽 / 错误字符串
控制器外观层（controllers/）
  SmartHomeController、HouseEditorController、HouseLibraryController、AppSettings
        ↓
核心领域层（core/、infrastructure/persistence/）
  运行时设备与 Home/Room/Scene；布局文档、校验、命令历史、原子存储；编译为 smarthome_core
        ↓
平台能力：Qt6::Core（核心库仅此依赖）；GUI/Quick3D/Multimedia 仅由应用与对应测试链接
```

- **依赖边界**：`smarthome_core` 只链接 `Qt6::Core`。颜色使用字符串、几何使用纯 `double` 值对象，撤销重做使用自研命令模式，因此领域与持久化逻辑可脱离 GUI 做单元测试。
- **运行时模型**：`Home` 聚合 `Room` 与 `Device`，`DeviceFactory` 按规范类型创建派生设备；自定义布局通过 `HouseDocument::buildRuntimeHome()` 转为运行时模型。
- **编辑模型**：`HouseDocument` 聚合 `LayoutItem`（房间、墙体、门窗、设备点位）并维护共享墙切分、门窗分段、设备贴墙解析与校验；`HouseEditorController` 将修改封装为 `LayoutCommand` 交给 `CommandHistory`。
- **持久化**：`HouseStorage` 负责 `QSaveFile` 原子保存、草稿与读取保护；`HouseLibraryController` 管理列表、切换、校验与启用前检查。
- **表现同步**：核心仅通过 Qt 信号/槽通知视图刷新，QML 不直接写 JSON；`Main.qml` 依据 `houseLibrary.activeLayout` 驱动自定义房屋的 2D/3D 视图。

详见 [架构说明](architecture.md) 与 [项目结构说明](project_structure.md)。

## 4. 面向对象设计与类图

### 4.1 原则落地

1. **单一职责**：设备只负责自身状态与动作校验；布局元素只负责几何、属性与序列化；控制器负责编排与错误返回；存储负责文件 I/O。
2. **开闭原则与多态**：新增设备继承 `Device` 并在 `DeviceFactory` 注册，即可被运行时、卡片工厂与编辑器复用；布局元素继承 `LayoutItem`，通过虚函数完成克隆、序列化与命中判断，避免按类型分支。
3. **依赖倒置与隔离**：核心不依赖 GUI 控件或 Qt Quick 类型；QML 只依赖控制器的属性、方法和信号。
4. **组合与命令**：复合命令原子执行/回滚一组操作（如删除墙体连带删除附着门窗）；替换命令用前后快照实现精确撤销，并支持拖拽合并。
5. **原型与快照**：`LayoutItem::clone()` 支持文档深拷贝、命令前后快照、元素复制与预览恢复。

### 4.2 设计模式

| 模式 | 类型 | 作用 |
| --- | --- | --- |
| 工厂模式 | `DeviceFactory`、`LayoutItemFactory`、`DeviceCardFactory` | 按类型字符串统一创建派生对象，注册表驱动扩展 |
| 命令模式 | `LayoutCommand`、`Add/Remove/Replace/RenameItemCommand`、`CompositeCommand`、`CommandHistory` | 撤销/重做、合并连续拖拽、组合操作原子回滚、脏状态 |
| 原型模式 | `LayoutItem::clone()` | 深拷贝、快照与复制元素 |
| 外观模式 | `SmartHomeController`、`HouseEditorController`、`HouseLibraryController` | 向 QML 收口领域能力与稳定接口 |
| 观察者模式 | Qt 信号/槽（`stateChanged`、`documentChanged`、`activeHouseChanged` 等） | 模型变化驱动控制面板、2D/3D 与编辑器刷新 |
| 模板方法 | `SkyEffectItem`、`DeviceCardBase` | 统一生命周期/状态，由子类实现具体效果 |

### 4.3 核心类图（节选）

完整类图（含全部方法签名与 8 类设备）见 [面向对象设计说明](oop_report_section.md#4-类图)。

```mermaid
classDiagram
    class LayoutItem {
        <<abstract>>
        +itemType() QString
        +clone() LayoutItem*
        +toJson() QJsonObject
        +fromJson(obj) bool
        +containsPoint(x, y) bool
    }
    LayoutItem <|-- RoomItem
    LayoutItem <|-- WallItem
    LayoutItem <|-- OpeningItem
    LayoutItem <|-- DevicePlacementItem

    class Device {
        <<abstract>>
        +deviceType() QString
        +validateAction(key, value) bool
        +applyAction(key, value) bool
        +mountingType() MountingType
        +defaultPoweredOn() bool
    }
    Device <|-- Light
    Device <|-- AirConditioner
    Device <|-- Curtain
    Device <|-- DoorLock
    Device <|-- Sensor
    Device <|-- CeilingFan
    Device <|-- SmartTV
    Device <|-- AirPurifier
    DeviceFactory ..> Device : creates

    class LayoutCommand {
        <<abstract>>
        +execute(doc) bool
        +undo(doc) bool
        +mergeWith(other) bool
    }
    LayoutCommand <|-- AddItemCommand
    LayoutCommand <|-- RemoveItemCommand
    LayoutCommand <|-- ReplaceItemCommand
    LayoutCommand <|-- CompositeCommand
    CommandHistory o-- LayoutCommand

    class HouseDocument
    HouseDocument *-- LayoutItem : owns
    HouseDocument ..> Device : builds runtime state
    class LayoutValidator
    LayoutValidator ..> HouseDocument : validates
    class HouseStorage
    HouseStorage ..> HouseDocument : atomic JSON
```

## 5. 关键实现与问题修复

### 5.1 相邻房间共享墙与门窗切口

- **共享墙**：新增房间时，`HouseDocument::createNonOverlappingWallsForRoom()` 对新房间四条边与已有墙体按共线区间求差，只生成尚未覆盖的墙段，避免重复重叠墙体。
- **门窗分段**：`splitWallSegments()` 扣除门窗区间，生成实墙、窗台下段、过梁上段与门窗扇分段，QML 以 `Repeater3D` 渲染，无需 CSG。
- **门窗吸附修复**：沿用 `32b58e5` 的多态吸附修复，使门窗在复制和拖动后不会弹回原位；本轮 M2 回归测试确认未破坏该行为。

### 5.2 壁挂设备贴墙与朝向（M2，`00fd7e2`）

**问题**：`previewDeviceAt()` 原先只把壁挂设备吸附到最近墙体并写入 `attachedToId`，未同步旋转；墙体移动、保存重载后朝向与房间归属也不可靠。

**方案**：

- 在 `HouseDocument` 中增加 `resolveWallDevicePlacement()`，由领域层统一计算贴墙位置、旋转与房间归属：
  - 位置为鼠标点到最近墙中心线的投影；局部 X 轴沿墙，3D 正面（局部 +Z）朝向房间内部。
  - 水平、垂直、斜墙均按墙体方向求朝向；共享墙优先按指针所在侧判定房间，避免吸附到边界后误落到另一侧。
  - 指针恰在墙中线上时用偏好房间/旋转消歧；已保存设备重载时保留原旋转与房间侧。
- `refreshDerivedGeometry()` 在墙体移动、复制、删除及撤销/重做后重新对齐壁挂设备并同步 `roomId`。
- `previewDeviceAt(...)` 支持可选偏好房间与旋转参数并返回 `rotation`；编辑器记录壁挂设备在墙上的原始偏移，使端点拖拽预览可还原，取消/撤销后设备回到原位。
- `ReplaceItemCommand` 支持带偏移的精确恢复，避免撤销时因墙段移动丢失设备沿墙位置。

**验证**：新增 `test_layout::wallDeviceFacingAndEditing()`，覆盖水平/垂直/斜墙、共享墙左右两侧、放置、墙体移动、复制、删除、撤销、保存重载与门窗吸附回归，全部通过。3D 实机视觉朝向仍列入手工验收项（S1）。

### 5.3 八类设备持久化与旧版兼容（M3，`5c7f8ad`）

- 新增 `allDeviceTypesPersistenceAndCompatibility()`：
  - 对 8 类设备逐类执行放置、复制、删除，确认复制不与原件冲突且删除不影响原件；
  - 修改每类设备的状态（供电与可调属性），保存后重新载入并同时核对编辑文档与运行时 `Home` 中的状态；
  - 从自定义住宅切换到内置示范住宅再切回，确认自定义住宅与设备状态完整恢复；
  - 构造仅含原始 5 类设备与 `schemaVersion: 1` 的旧版住宅文件，确认可以正常载入并恢复设备状态。
- 运行时 JSON 仍使用 `schemaVersion: 1`；本轮未改变旧字段含义，因此旧文件保持兼容。

### 5.4 基线启动动画修复（M1，`1b7452f`）

基线复核中发现 `qml/Splash.qml` 中屋顶 `ShapePath` 的父子结构与 `QtQuick.Shapes` 要求不一致。将屋顶绘制整理为合法的 `Shape` / `ShapePath` 组合后重新构建并执行 QML 静态检查，0 条警告。启动动画的流畅度、居中与跳过体验仍由用户按 S1 手工确认。

### 5.5 设置页文本高度（S2，`652c195`）

移除 `qml/components/controlpanel/SettingsPage.qml` 中 3 处包裹文本的固定高度（`Layout.preferredHeight: 32`、`32`、`87`），改由布局按换行后的内容计算高度，避免 125%–200% 缩放下说明文字被截断；字号、行高与视觉样式未改动。QML lint 通过。实际缩放视觉效果尚待 S1 手工确认。

### 5.6 图标按钮可访问性（S3，静态审查通过）

逐一审查全部 QML 中 16 个纯图标 `CockpitButton` / `WindowButton`：

- 全部具有非空 `tooltipText`，且在 `WindowButton` 中同步为 `Accessible.name`；
- `CockpitButton` 默认命中区域 `Theme.hitTarget` 为 40×40，`WindowButton` 为 36×32，均不小于 32×32；
- 唯一显式覆盖尺寸的“+”按钮为 40×40，未发现过小按钮。

未做运行态悬停/读屏实测，不将静态结论等同于完整可访问性验收。

### 5.7 原子存储与状态隔离

- `HouseStorage` 使用 `QSaveFile` 原子写盘；损坏 JSON 与高于当前 `schemaVersion` 的文件返回明确中文错误且不覆盖原文件。
- 内置示范住宅在存储层与控制器层均受只读保护。
- `SmartHomeController` 使用双槽保留默认与自定义住宅实例，切换时互不污染。

## 6. 测试与验证结果

**环境**：Windows、Qt 6.11.2 MSVC 2022 64-bit、CMake/NMake、Git 分支 `ui-polish`。

### 6.1 最终实测（2026-12-29）

| 检查 | 命令 / 方式 | 结果 |
| --- | --- | --- |
| 应用与 QML 缓存构建 | `cmake --build .dsh-build --target SmartHomeHouse SmartHomeHouse_qmllint` | 退出码 0；应用与 lint 目标构建成功 |
| QML 静态检查 | 上述 `SmartHomeHouse_qmllint` 目标 | 退出码 0，0 条警告 |
| 单元测试 | `ctest --test-dir .dsh-build --output-on-failure`（4/4 套件通过）；最终逐个以 `tst_*.exe -txt` 复跑核对 `Totals`（Qt `bin` 在 `PATH`，独立可写 `TEMP`） | **4/4 套件通过，0 失败**；合计 **43 项通过、0 项失败**（13 + 12 + 12 + 6） |

各套件结果：

| 套件 | 结果 | 覆盖重点 |
| --- | --- | --- |
| `tst_smarthome` | 13 通过 / 0 失败 | 设备多态、门锁安全逻辑、吊扇/电视/净化器、运行时存取往返、移除设备校验 |
| `tst_layout` | 12 通过 / 0 失败 | 布局多态与工厂、共享墙与门窗分段、校验、命令历史、原子存储与损坏保护、运行时桥接、编辑器切换与取消操作、壁挂设备朝向与编辑恢复、8 类设备持久化与旧版兼容 |
| `tst_sky` | 12 通过 / 0 失败 | 流星/飘雪渲染、数量适配、分层摆动、鼠标微风、天空偏好持久化 |
| `tst_audio` | 6 通过 / 0 失败 | 28 个内嵌 WAV 目录与格式、时长/峰值、音量与静音持久化、写入去抖、无音频设备降级 |

> 以上为本地实际执行结果；最终源码提交为 `652c195`，随后仅修改文档。此轮未重新手工启动 3D 视图进行视觉检查。

### 6.2 交接复核中定位并修复的问题

1. `Splash.qml` 屋顶 `ShapePath` 结构问题 → `1b7452f`。
2. 壁挂设备贴墙朝向、共享墙选侧、墙体编辑后的恢复与撤销偏移 → `00fd7e2`。
3. 8 类设备与旧版布局的自动化回归缺口 → `5c7f8ad`。
4. 设置页说明文本固定高度 → `652c195`。

### 6.3 未验证项（不计为通过）

- **S1 手工验收**：启动动画细节、100%/125%/150%/200% 与窗口化/最大化下的图标对齐和窗口按钮、真实 3D 中电视/空调朝向、吊扇三档差异、电视开关发光差异、净化器三色环、门锁长按体验、全关/场景/告警/保存、示范住宅未变化等，均需用户实机确认。
- **壁挂设备 3D 视觉结果**：已由自动化验证数据层位置、旋转、房间归属与编辑持久化，但最终渲染观感未由本轮人工确认。
- **S3 运行态**：Tooltip 文案与尺寸由静态审查确认，未实测悬停显示、键盘焦点与屏幕阅读器。
- **报告与提交包**：待用户审阅报告、核对官方作业要求，并补充个人/课程信息与截图。

## 7. 构建、运行与测试

要求：Qt 6.9+（验证环境为 Qt 6.11.2 MSVC 2022 64-bit，含 Quick、Quick3D、QuickControls2、Multimedia）、CMake 3.21+、支持 C++17 的编译器。

可使用 Qt Creator 打开根目录 `CMakeLists.txt` 并选择桌面套件运行；也可在加载 MSVC x64 环境的终端中执行：

```powershell
cmake --preset x64-debug -DSMART_HOME_BUILD_TESTS=ON
cmake --build out/build/x64-debug --target SmartHomeHouse tst_smarthome tst_layout tst_sky tst_audio
.\out\build\x64-debug\SmartHomeHouse.exe
ctest --test-dir out/build/x64-debug --output-on-failure
```

若使用其他构建目录（例如 `.dsh-build`），将最后两条路径替换为对应目录。`ctest` 前须确保 Qt `bin` 在 `PATH` 中且临时目录可写。本机路径与预设差异见 [README](../README.md#构建与运行)。

发布包（仅在需要提交可运行程序且用户批准后执行）：按 [README 的 Windows 发布包制作步骤](../README.md#windows-发布包制作) 完成 Release 构建、`windeployqt`、MSVC 运行库拷贝与 Inno Setup 打包，并在未安装 Qt 的 Windows 机器上安装验证。**现有 v1.1.0 安装包构建于 2026-12-28，不包含本轮修复**，不能直接当作最终提交包。

## 8. 命令行需求决策（M4）

交接文档记录的原作业描述包含“命令行程序”，而项目没有独立 CLI 可执行文件。经用户确认，本次提交不要求命令行程序，**不新增 CLI**；核心库 `smarthome_core` 保持 `Qt6::Core`-only，可被桌面 GUI 与无 GUI 测试/工具复用。该决定已在 README 与本文档中注明；若官方作业单另有要求，需在打包前重新评估。

## 9. 交接任务验收表（M5 报告草稿）

| 任务 | 状态 | 证据 | 提交 |
| --- | --- | --- | --- |
| M1 基线确认 | Passed | 基线 `--clean-first` 构建成功；`SmartHomeHouse_qmllint` 目标成功且最终 0 警告；`ctest` 4/4、41 项通过 0 失败。基线复核发现的启动页形状警告已修复并复检 | `1b7452f` |
| M2 壁挂设备朝向与编辑恢复 | Passed（自动化与构建）；3D 实机视觉由 S1 手工确认 | `wallDeviceFacingAndEditing` 覆盖水平/垂直/斜墙、共享墙两侧、墙体移动/复制/删除/撤销、保存重载与门窗回归；`ctest` 通过、lint 0 警告 | `00fd7e2` |
| M3 八设备持久化与旧版兼容 | Passed | `allDeviceTypesPersistenceAndCompatibility` 覆盖 8 类设备放置/复制/删除/状态修改/保存重载、旧 `schemaVersion: 1` 文件、自定义↔默认切换恢复；`ctest` 通过 | `5c7f8ad` |
| M4 命令行需求 | Passed | 用户确认不要求独立命令行程序，不新增 CLI；决策记录于 README 与本报告 | 无代码变更 |
| M5 报告与提交包 | Not verified（草稿已交付） | 本汇总报告、OOP 章节、同步后的 README/架构/API/手册/项目结构文档；截图、封面与课程信息待补，报告待用户批准，提交包待按作业单核对 | 文档提交见 Git 历史 |
| S1 手工验收缺陷修复 | Not verified | 需用户按第 6.3 节清单在实机与各缩放下检查并反馈，再修复具体问题 | 待反馈 |
| S2 固定文本高度 | Passed（代码与 lint）；缩放视觉待 S1 确认 | `SettingsPage.qml` 移除 3 处文本固定高度；`qmllint` 0 警告 | `652c195` |
| S3 图标按钮 Tooltip 与命中区域 | Passed（静态审查）；运行态视觉未单独验证 | 16 个纯图标按钮均有非空 `tooltipText`；默认命中区域 40×40 或 36×32，唯一显式覆盖为 40×40 | 无代码变更 |

## 10. 截图与材料占位（待用户提供）

建议至少补充以下真实运行截图（不要使用设计稿代替）：

1. `[截图 1：日间/夜间主界面与 3D 驾驶舱 — 待提供]`
2. `[截图 2：自定义房屋 2D 编辑器（含墙体、门窗、壁挂设备） — 待提供]`
3. `[截图 3：自定义房屋 3D 预览/主视图（展示空调或电视朝向房间） — 待提供]`
4. `[截图 4：8 类设备卡片代表画面（如吊扇、电视、净化器、门锁） — 待提供]`
5. `[截图 5：「我的房屋」管理面板、启动动画或设置页（择一或更多） — 待提供]`
6. `[截图 6：各缩放级别手工验收截图（如发现缺陷用于记录步骤与缩放级别） — 待提供]`

封面表格中的课程、班级、姓名、学号、指导教师与日期由用户填写；如需与官方报告模板合并，请保持本稿中的实测结论与提交哈希不变。

## 11. 提交历史与文档索引

本轮在 `ui-polish` 分支的任务提交：

| 提交 | 说明 |
| --- | --- |
| `1b7452f` | `fix(ui): make splash ShapePath a proper Shape child`（M1） |
| `00fd7e2` | `feat(layout): keep wall devices aligned, facing rooms and restorable`（M2） |
| `5c7f8ad` | `test(layout): cover all device types and legacy house persistence`（M3） |
| `652c195` | `fix(ui): let wrapped settings text size to content`（S2） |

文档更新单独提交，不混入代码提交。仓库与 `origin/ui-polish` 的同步、`main` 合并、版本号同步与发布打包均需用户明确批准后执行。

文档索引：

- [README](../README.md)：功能、构建运行、发布包制作与最终验证摘要。
- [架构说明](architecture.md)：模块职责、依赖关系、数据流、关键设计决策。
- [API 说明](api.md)：控制器与主要 C++ / QML 接口，含 `previewDeviceAt` 最终签名与壁挂解析。
- [用户手册](user_manual.md)：操作流程、8 类设备、壁挂设备与卡片说明。
- [项目结构说明](project_structure.md)：目录职责、数据流与测试套件。
- [面向对象设计说明](oop_report_section.md)：完整 OOP 设计说明与类图，可直接并入课程报告。

## 12. 剩余风险与待用户决策

1. **人工验收**：按交接文档第 5 节完成 S1 清单，特别是 125%–200% 缩放、启动动画流畅度、壁挂设备真实 3D 朝向和各设备卡片动效/状态差异；有缺陷请提供步骤、缩放级别与截图。
2. **作业单与 CLI**：请以官方作业单确认确实不要求独立命令行程序；若要求变化，需要在代码冻结前调整范围。
3. **报告与材料**：审阅本稿，补齐课程/个人信息与真实截图；若官方有字数、章节、封面或文件格式要求，需据此调整。
4. **可运行提交包**：若需提交安装包，请批准合并/发布流程；需在合并后按第 7 节重新构建 Release 并验证安装包，旧 v1.1.0 不包含本轮修复。
5. **分支发布**：`ui-polish` 领先远端 4 个本轮代码提交且之后有文档提交；未经批准不推送、不合并、不删除文件。
6. **未做的可选事项**：截断名称 Tooltip、`Theme.inactive` 对比度专项排查、统一控件状态动效、清理未引用启动动画位图等均属于交接文档 optional，当前未处理。
