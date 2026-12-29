# SmartHomeHouse 面向对象设计说明（课程报告参考）

本节总结项目在“**自定义房屋布局编辑器与 2D→3D 数字孪生联动**”模块中运用的面向对象设计原则与设计模式，可直接作为课程设计报告的架构设计章节使用。

> 相关文档：[README](../README.md) · [项目结构说明](project_structure.md) · [架构说明](architecture.md) · [API 说明](api.md) · [用户手册](user_manual.md) · [最终报告汇总草稿](final_report.md)

## 1. 严格的分层架构与依赖倒置

项目静态核心库 `smarthome_core` **仅链接 `Qt6::Core`**，完全不依赖 `Qt6::Gui`、`Qt6::Widgets`、`Qt6::Quick` 或 `Qt6::Multimedia`。因此布局模型不使用 `QColor`、`QVector3D`、`QPolygonF` 或 `QUndoStack`：

- 颜色使用 `#RRGGBB` 字符串并配合正则校验；
- 空间坐标使用纯 `double` 值对象 `LayoutPoint` / `LayoutRect`；
- 撤销/重做通过自定义命令模式（`LayoutCommand` + `CommandHistory`）实现。

这一约束确保业务规则、几何计算与持久化既能驱动 Qt Quick 3D 图形界面，也可在无 GUI 环境下独立执行单元测试（`tst_smarthome`、`tst_layout`）或接入无 GUI 工具。测试可执行文件均位于 `tests/`：`tst_sky` 覆盖 `app/sky/`，`tst_audio` 覆盖 `app/audio/`，二者分别链接 `Qt6::Quick` / `Qt6::Multimedia` 等模块，不改变 `smarthome_core` 仅依赖 `Qt6::Core` 的边界。

## 2. 封装、继承与多态

### 2.1 智能设备层次（运行时控制）
- 抽象基类 `Device` 封装 `id`、`name`、`room`、`powered`、`online` 状态，定义纯虚接口 `deviceType()`、`describe()`、`tunableProperties()`、`validateAction()`、`applyAction()` 与 `setPowered()`，并提供多态虚属性 `isLightSource()`、`participatesInAllOff()`、`isAlertActive()`、`alertMessage()`、`mountingType()` 与 `defaultPoweredOn()`，使 `Room`、控制面板与编辑器无需对设备类型做 `if/else` 字符串分支。
- `Light`、`AirConditioner`、`Curtain`、`DoorLock`、`Sensor`、`CeilingFan`、`SmartTV`、`AirPurifier` 八个派生类各自封装专属参数校验与行为规则（例如 `DoorLock::setPowered()` 仅切换安防模块电源不会解锁，且覆写 `isAlertActive()` 上报“门未锁”；`AirPurifier` 在开关或切换模式时动态模拟 PM2.5 读数）。
- `DeviceFactory` 采用表驱动注册（规范类型名、别名、中文显示名、安装方式、默认供电与构造函数），便于扩展新设备类型。

### 2.2 布局元素层次（空间设计与持久化）
- 抽象基类 `LayoutItem` 封装 `m_id`、`m_name`、`m_x`、`m_y`、`m_rotation`，并定义纯虚多态契约：`itemType()`、`clone()`（原型克隆）、`toJson()`、`fromJson()`、`boundingBox()`、`containsPoint()`。
- 四个具体派生类各自实现几何包围、点命中检测、JSON 序列化及属性校验：
  - `RoomItem`：房间矩形区域、类型、地板色、面积计算（独立命名以避免与设备容器类 `Room` 冲突）。
  - `WallItem`：直线墙段、长度/角度、点到线段投影（`projectPoint`）、共线检测。
  - `OpeningItem`：宿主墙体 ID、沿墙偏移、宽度/高度/窗台高（门强制窗台为 0）。
  - `DevicePlacementItem`：复用 `DeviceFactory` 的设备类型校验与显示名，记录房间归属、门窗附着及持久化状态。

### 2.3 天空效果层次（表现层扩展）
- 抽象基类 `SkyEffectItem` 继承 `QQuickItem`，以模板方法统一管理 `active` / `paused` 状态、`600 ms` 淡入淡出、窗口可见性调度与可注入的确定性步进，并定义纯虚接口 `updateEffect(dtSeconds)`、`drawEffect(geometry, opacity)`、`vertexCapacity()` 与 `resetEffect()`。
- `MeteorShowerItem` 与 `SnowfallItem` 分别实现流星轨迹与雪花粒子模拟及场景图几何写入；`SkySettings` 只负责偏好持久化，与渲染对象职责分离。随机种子可注入，使两类效果都能脱离定时器做确定性测试。

## 3. 设计模式应用

| 设计模式 | 落地类 | 解决的问题 |
| --- | --- | --- |
| **工厂模式（Factory）** | `DeviceFactory`、`LayoutItemFactory` | 解耦创建逻辑与调用方；按类型键或 JSON 统一构造派生对象，便于扩展新类型。 |
| **命令模式（Command）** | `LayoutCommand`、`AddItemCommand`、`RemoveItemCommand`、`ReplaceItemCommand`、`RenameHouseCommand`、`CompositeCommand`、`CommandHistory` | 在无 Qt GUI 的 `smarthome_core` 中实现完整撤销/重做、脏状态跟踪、相邻拖拽合并以及组合命令原子回滚（如新增房间连带生成多面墙体、删除墙体连带删除附着门窗）。 |
| **原型模式（Prototype）** | `LayoutItem::clone()` | 支持 `HouseDocument` 深拷贝、`ReplaceItemCommand` 前后快照保存及元素复制（`Ctrl+D`）。 |
| **外观模式（Facade）** | `SmartHomeController`、`HouseLibraryController`、`HouseEditorController` | 将复杂的领域模型、校验、命令栈与原子存储收口为面向 QML 的简洁属性与字符串错误返回接口。 |
| **观察者模式（Observer）** | Qt 信号/槽机制（`stateChanged`、`documentChanged`、`activeHouseChanged` 等） | 保持 2D 编辑器、2D 平面图、3D 视图与控制面板状态实时同步，且核心模型零 UI 依赖。 |

## 4. 类图

### 4.1 智能设备继承层次

```mermaid
classDiagram
    direction TB

    class Device {
        <<abstract>>
        -QString m_id
        -QString m_name
        -QString m_room
        -bool m_powered
        -bool m_online
        +deviceType()* QString
        +describe()* QString
        +tunableProperties()* QVariantList
        +validateAction(key, value, error)* bool
        +applyAction(key, value, error)* bool
        +setPowered(powered)* bool
        +isLightSource() bool
        +participatesInAllOff() bool
        +isAlertActive() bool
        +alertMessage() QString
        +mountingType() MountingType
        +defaultPoweredOn() bool
    }

    class Light {
        -int m_brightness
        -int m_colorTemp
        +isLightSource() bool
        +mountingType() MountingType
    }

    class AirConditioner {
        -int m_targetTemperature
        -QString m_mode
        +mountingType() MountingType
    }

    class Curtain {
        -int m_opening
        +mountingType() MountingType
    }

    class DoorLock {
        -bool m_locked
        -bool m_armed
        +isAlertActive() bool
        +alertMessage() QString
        +mountingType() MountingType
    }

    class Sensor {
        -QString m_sensorType
        -double m_reading
        +mountingType() MountingType
    }

    class CeilingFan {
        -int m_speed
        +mountingType() MountingType
    }

    class SmartTV {
        -int m_volume
        -QString m_source
        +mountingType() MountingType
    }

    class AirPurifier {
        -QString m_mode
        -int m_pm25
        +mountingType() MountingType
    }

    class DeviceFactory {
        +create(type, id, name) Device*
        +supportedTypes() QStringList
        +canonicalType(type) QString
        +displayName(type) QString
        +mountingType(type) MountingType
        +defaultPoweredOn(type) bool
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
```

### 4.2 自定义房屋布局与命令层次

```mermaid
classDiagram
    direction TB

    class LayoutItem {
        <<abstract>>
        -QString m_id
        -QString m_name
        -double m_x
        -double m_y
        -double m_rotation
        +itemType()* QString
        +clone()* unique_ptr~LayoutItem~
        +toJson()* QJsonObject
        +fromJson(obj)* bool
        +boundingBox()* LayoutRect
        +containsPoint(px, py)* bool
    }

    class RoomItem {
        -QString m_roomType
        -double m_width
        -double m_depth
        -QString m_floorColor
        +area() double
    }

    class WallItem {
        -double m_endX
        -double m_endY
        -double m_thickness
        -double m_height
        +length() double
        +projectPoint(px, py) WallProjection
    }

    class OpeningItem {
        -QString m_wallId
        -QString m_kind
        -double m_offset
        -double m_width
        -double m_height
        -double m_sill
    }

    class DevicePlacementItem {
        -QString m_deviceType
        -QString m_roomId
        -QString m_attachedToId
        -bool m_powered
        -QVariantMap m_properties
    }

    class LayoutItemFactory {
        +create(type, id) unique_ptr~LayoutItem~
        +createFromJson(type, obj) unique_ptr~LayoutItem~
    }

    class HouseDocument {
        -int m_schemaVersion
        -QString m_id
        -QString m_name
        -vector~unique_ptr~LayoutItem~~ m_items
        -QList~Scene~ m_scenes
        +createNonOverlappingWallsForRoom(room) vector~WallItem~
        +splitWallSegments(wall) QList~WallSegment3D~
        +buildRuntimeHome() unique_ptr~Home~
        +syncDeviceStatesFromHome(home) void
    }

    class LayoutValidator {
        +validate(doc) QList~ValidationIssue~
        +canUseHouse(doc, issues) bool
        +checkOpeningPlacement(...) QString
    }

    class LayoutCommand {
        <<abstract>>
        +execute(doc)* bool
        +undo(doc)* bool
        +description()* QString
        +mergeWith(other) bool
    }

    class CommandHistory {
        +pushAndExecute(cmd, doc) bool
        +undo(doc) bool
        +redo(doc) bool
        +isDirty() bool
        +markClean() void
    }

    class HouseStorage {
        +listHouses() QList~HouseSummary~
        +saveAtomic(doc, path) bool
        +loadFromFile(path, doc) bool
        +saveDraft(doc) bool
    }

    LayoutItem <|-- RoomItem
    LayoutItem <|-- WallItem
    LayoutItem <|-- OpeningItem
    LayoutItem <|-- DevicePlacementItem
    LayoutItemFactory ..> LayoutItem : creates
    HouseDocument *-- LayoutItem : owns
    LayoutValidator ..> HouseDocument : validates
    LayoutCommand <|-- AddItemCommand
    LayoutCommand <|-- RemoveItemCommand
    LayoutCommand <|-- ReplaceItemCommand
    LayoutCommand <|-- RenameHouseCommand
    LayoutCommand <|-- CompositeCommand
    CommandHistory *-- LayoutCommand : manages
    HouseStorage ..> HouseDocument : atomic JSON IO
```

## 5. 关键算法与可靠性设计

1. **相邻房间自动共享墙**：`HouseDocument::createNonOverlappingWallsForRoom()` 对新房间四条边分别与已有墙体做共线区间求差（`subtractIntervals`），仅补齐尚未覆盖的线段，避免产生双份重叠墙体。
2. **门窗墙体无 CSG 自动切口**：`HouseDocument::splitWallSegments()` 将宿主墙体扣除门窗区间，生成左侧墙、右侧墙、窗台下段、门窗过梁上段以及门板/窗玻璃分段，交由 `CustomHouseScene3D.qml` 的 `Repeater3D` 直接渲染。
3. **原子持久化与异常保护**：`HouseStorage` 通过 `QSaveFile` 写盘避免断电或崩溃产生半截 JSON；对损坏文件与 `schemaVersion` 高于当前版本的文件均返回明确中文错误且绝不覆盖原文件；内置默认房屋（ID 为 `default`）在存储层与控制器层双重保护为只读。
4. **默认/自定义房屋状态隔离**：`SmartHomeController` 使用双槽存储，在切换到自定义房屋时将默认房屋实例迁入暂存槽，切回时原样恢复，确保任何编辑与设备操作互不污染。
