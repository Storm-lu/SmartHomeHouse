pragma ComponentBehavior: Bound

import QtQuick
import QtQuick3D
import QtQuick3D.Helpers
import SmartHomeHouse

// Data-driven 3D renderer for user-defined houses (used both in the main app
// and in the editor's live 3D preview). Renders cutaway/full walls split by
// doors & windows, per-room floors, and interactive device indicators.
Item {
    id: root
    anchors.fill: parent

    property var layout: ({})
    property var runtimeDevices: []
    property bool night: true
    property bool tall: false
    property string selectedRoomName: ""
    property real cameraOffsetX: 0
    property bool interactiveCamera: true
    // Opt-in transparency for the main app's shared night-sky backdrop.
    property bool transparentBackground: false

    readonly property var bounds: layout && layout.bounds ? layout.bounds : ({ x: 0, y: 0, width: 10, depth: 8, centerX: 5, centerY: 4 })
    readonly property var rooms: layout && layout.rooms ? layout.rooms : []
    readonly property var wallSegments: layout && layout.wallSegments ? layout.wallSegments : []
    readonly property var placedDevices: layout && layout.devices ? layout.devices : []
    readonly property real centerX: Number(bounds.centerX || 0)
    readonly property real centerY: Number(bounds.centerY || 0)
    readonly property real houseSpan: Math.max(4, Number(bounds.width || 10), Number(bounds.depth || 8))
    readonly property real wallCap: tall ? 280 : 125

    // Cap real-time PointLights to 8 to stay safely within Qt Quick 3D limits.
    readonly property var activeLightRooms: {
        const result = []
        for (let i = 0; i < rooms.length && result.length < 8; ++i) {
            const room = rooms[i]
            const st = roomState(String(room.name))
            if (st && st.lit)
                result.push({ room: room, st: st })
        }
        return result
    }

    property real yaw: 0
    property real pitch: -52
    property real dist: Math.max(950, houseSpan * 155)
    property vector3d target: Qt.vector3d(0, 0, 0)

    signal itemPicked(string roomName, string deviceId)

    Behavior on yaw { enabled: !orbitArea.pressed; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }
    Behavior on pitch { enabled: !orbitArea.pressed; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }
    Behavior on dist { NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }
    Behavior on target { Vector3dAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }

    onLayoutChanged: Qt.callLater(() => { if (selectedRoomName === "") frameAll() })

    // Convert meters (centered at house bounds) to 3D scene units (cm)
    function mx(x) { return (Number(x) - centerX) * 100.0 }
    function mz(y) { return (Number(y) - centerY) * 100.0 }

    function findProp(device, key, fallback) {
        if (!device || !device.props)
            return fallback
        const p = device.props.find(item => item.key === key)
        return p ? p.value : fallback
    }

    function runtimeDeviceById(id) {
        for (let i = 0; i < runtimeDevices.length; ++i) {
            if (String(runtimeDevices[i].id) === String(id))
                return runtimeDevices[i]
        }
        return null
    }

    function roomState(roomName) {
        const list = runtimeDevices.filter(d => String(d.room) === roomName)
        const litLights = list.filter(d => d.type === "Light" && d.on)
        let avgBright = 80
        let avgTemp = 4000
        if (litLights.length > 0) {
            let sumB = 0
            let sumK = 0
            for (let i = 0; i < litLights.length; ++i) {
                sumB += Number(findProp(litLights[i], "brightness", 80))
                sumK += Number(findProp(litLights[i], "colorTemp", 4000))
            }
            avgBright = Math.round(sumB / litLights.length)
            avgTemp = Math.round(sumK / litLights.length)
        }
        return {
            lit: litLights.length > 0,
            brightness: avgBright,
            colorTemp: avgTemp
        }
    }

    function frameAll() {
        target = Qt.vector3d(0, 0, 0)
        dist = Math.max(950, houseSpan * 155)
        pitch = -52
        yaw = 0
    }

    function focusRoom(roomName) {
        if (!roomName || roomName === "") {
            frameAll()
            return
        }
        for (let i = 0; i < rooms.length; ++i) {
            const r = rooms[i]
            if (String(r.name) === roomName) {
                target = Qt.vector3d(mx(Number(r.x) + Number(r.width) * 0.5), 0, mz(Number(r.y) + Number(r.depth) * 0.5))
                dist = Math.max(650, Math.max(Number(r.width), Number(r.depth)) * 185)
                pitch = -50
                yaw = 0
                return
            }
        }
    }

    View3D {
        id: customView3D
        anchors.fill: parent
        environment: ExtendedSceneEnvironment {
            backgroundMode: root.transparentBackground ? SceneEnvironment.Transparent : SceneEnvironment.Color
            clearColor: root.night ? "#0f1422" : "#e7dfd2"
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.High
            aoEnabled: true
            aoStrength: 60
            aoDistance: 16
        }

        Node {
            position: root.target
            eulerRotation: Qt.vector3d(root.pitch, root.yaw, 0)
            PerspectiveCamera {
                x: root.cameraOffsetX
                z: root.dist
                clipNear: 10
                clipFar: 25000
            }
        }

        DirectionalLight {
            eulerRotation: Qt.vector3d(-55, -35, 0)
            brightness: root.night ? 0.25 : 0.95
            ambientColor: root.night ? "#1f263a" : "#60584f"
            castsShadow: true
            shadowFactor: 55
            shadowMapQuality: Light.ShadowMapQualityHigh
            shadowMapFar: 5000
        }

        // Subtle base ground slab under the custom house
        Model {
            source: "#Cube"
            position: Qt.vector3d(0, -10, 0)
            scale: Qt.vector3d(Number(root.bounds.width || 10) + 1.2, 0.12, Number(root.bounds.depth || 8) + 1.2)
            materials: PrincipledMaterial {
                baseColor: root.night ? "#182032" : "#d9d2c7"
                roughness: 0.92
            }
        }

        // Capped real-time room lights (<= 8)
        Repeater3D {
            model: root.activeLightRooms
            delegate: PointLight {
                required property var modelData
                readonly property var r: modelData.room
                readonly property var st: modelData.st
                readonly property real brightRatio: Math.max(0.15, st.brightness / 100.0)
                position: Qt.vector3d(
                    root.mx(Number(r.x) + Number(r.width) * 0.5),
                    220,
                    root.mz(Number(r.y) + Number(r.depth) * 0.5)
                )
                color: Theme.lightColorForTemp(st.colorTemp)
                brightness: root.night ? (0.45 + 2.4 * brightRatio) : (0.15 + 0.55 * brightRatio)
            }
        }

        // Per-room floor slabs (pickable)
        Repeater3D {
            model: root.rooms
            delegate: Model {
                id: floorSlab
                required property var modelData
                readonly property bool selected: root.selectedRoomName === String(modelData.name)
                pickable: true
                objectName: "room:" + String(modelData.name)
                source: "#Cube"
                position: Qt.vector3d(
                    root.mx(Number(modelData.x) + Number(modelData.width) * 0.5),
                    0,
                    root.mz(Number(modelData.y) + Number(modelData.depth) * 0.5)
                )
                scale: Qt.vector3d(Number(modelData.width), 0.06, Number(modelData.depth))
                materials: PrincipledMaterial {
                    baseColor: String(floorSlab.modelData.floor || "#c59f74")
                    roughness: 0.78
                    emissiveFactor: floorSlab.selected ? Qt.vector3d(0.08, 0.25, 0.30) : Qt.vector3d(0, 0, 0)
                }
            }
        }

        // Wall segments already split around doors and windows by C++ HouseDocument
        Repeater3D {
            model: root.wallSegments
            delegate: Model {
                id: segModel
                required property var modelData
                readonly property string kind: String(modelData.kind || "wall")
                readonly property real dx: (Number(modelData.endX) - Number(modelData.startX)) * 100.0
                readonly property real dz: (Number(modelData.endY) - Number(modelData.startY)) * 100.0
                readonly property real segLen: Math.max(0.01, Math.hypot(dx, dz))
                readonly property real z0: Math.min(root.wallCap, Number(modelData.bottom) * 100.0)
                readonly property real z1: Math.min(root.wallCap, Number(modelData.top) * 100.0)
                readonly property real segH: Math.max(0, z1 - z0)

                visible: segH > 0.5
                source: "#Cube"
                position: Qt.vector3d(
                    root.mx((Number(modelData.startX) + Number(modelData.endX)) * 0.5),
                    (z0 + z1) * 0.5,
                    root.mz((Number(modelData.startY) + Number(modelData.endY)) * 0.5)
                )
                eulerRotation.y: -Math.atan2(dz, dx) * 180.0 / Math.PI
                scale: Qt.vector3d(segLen / 100.0, segH / 100.0, Number(modelData.thickness || 0.2))
                materials: PrincipledMaterial {
                    baseColor: segModel.kind === "door" ? "#8b5e3c"
                        : (segModel.kind === "window" ? "#8ec5ee" : "#efe9df")
                    opacity: segModel.kind === "window" ? 0.38 : 1.0
                    roughness: segModel.kind === "window" ? 0.15 : 0.85
                }
            }
        }

        // Device visual models (pickable) — primitive assemblies keep GPU cost tiny
        Repeater3D {
            model: root.placedDevices
            delegate: Node {
                id: devNode
                required property var modelData
                readonly property var rt: root.runtimeDeviceById(modelData.id)
                readonly property string devType: String(modelData.deviceType || "Light")
                readonly property bool isOn: rt ? Boolean(rt.on) : Boolean(modelData.powered)
                readonly property string devMode: rt ? String(root.findProp(rt, "mode", "制冷")) : "制冷"
                readonly property int fanSpeed: Math.max(1, Math.min(3, rt
                    ? Number(root.findProp(rt, "speed", 2))
                    : Number((modelData.properties && modelData.properties.speed) || 2)))
                readonly property int fanPeriodMs: fanSpeed === 1 ? 1800 : (fanSpeed === 2 ? 1000 : 520)
                readonly property bool isLocked: rt
                    ? String(root.findProp(rt, "locked", "已上锁")) === "已上锁"
                    : String((modelData.properties && modelData.properties.locked) || "已上锁") === "已上锁"
                readonly property int openPct: rt
                    ? Number(root.findProp(rt, "open", 60))
                    : Number((modelData.properties && modelData.properties.open) || 60)
                readonly property int pm25: rt
                    ? Number(root.findProp(rt, "pm25", 42))
                    : Number((modelData.properties && modelData.properties.pm25) || 42)
                readonly property color airColor: pm25 <= 25 ? Theme.accentSafe
                    : (pm25 <= 50 ? Theme.accentLight : Theme.accentAlarm)
                readonly property int kelvin: rt
                    ? Number(root.findProp(rt, "colorTemp", 4000))
                    : Number((modelData.properties && modelData.properties.colorTemp) || 4000)
                readonly property color markerColor: devType === "Light"
                    ? (isOn ? Theme.lightColorForTemp(kelvin) : "#5A6782")
                    : (devType === "DoorLock"
                        ? (isLocked ? Theme.accentSafe : Theme.accentAlarm)
                        : (isOn ? Theme.accentForDeviceType(devType, devMode) : "#5A6782"))
                readonly property string pickTag: "dev:" + String(devNode.modelData.roomName || "") + "|" + String(devNode.modelData.id || "")

                position: Qt.vector3d(
                    root.mx(modelData.x),
                    devType === "Light" ? Math.min(root.wallCap - 8, 225)
                        : (devType === "CeilingFan" ? Math.min(root.wallCap - 14, 240)
                        : (devType === "AirConditioner" ? Math.min(root.wallCap - 10, 200)
                        : (devType === "SmartTV" ? Math.min(root.wallCap - 24, 118)
                        : (devType === "AirPurifier" ? 42
                        : (devType === "DoorLock" ? Math.min(root.wallCap, 125)
                        : (devType === "Curtain" ? Math.min(root.wallCap * 0.55, 110) : 90)))))),
                    root.mz(modelData.y)
                )
                eulerRotation.y: -Number(modelData.rotation || 0)

                // Default marker for Light, AirConditioner, Curtain, Sensor, DoorLock
                Model {
                    visible: devNode.devType !== "CeilingFan" && devNode.devType !== "SmartTV"
                        && devNode.devType !== "AirPurifier"
                    pickable: visible
                    objectName: devNode.pickTag
                    source: devNode.devType === "Light" ? "#Sphere"
                        : (devNode.devType === "Curtain" || devNode.devType === "AirConditioner" ? "#Cube" : "#Cylinder")
                    scale: devNode.devType === "Light" ? Qt.vector3d(0.28, 0.14, 0.28)
                        : (devNode.devType === "AirConditioner" ? Qt.vector3d(0.85, 0.26, 0.22)
                        : (devNode.devType === "Curtain"
                            ? Qt.vector3d(Math.max(0.25, 1.35 * (1.0 - devNode.openPct / 120.0)), 1.0, 0.12)
                            : Qt.vector3d(0.26, 0.14, 0.26)))
                    materials: PrincipledMaterial {
                        baseColor: devNode.markerColor
                        emissiveFactor: (devNode.isOn || devNode.devType === "DoorLock")
                            ? Qt.vector3d(devNode.markerColor.r, devNode.markerColor.g, devNode.markerColor.b)
                            : Qt.vector3d(0, 0, 0)
                        lighting: (devNode.isOn || devNode.devType === "DoorLock")
                            ? PrincipledMaterial.NoLighting : PrincipledMaterial.FragmentLighting
                        roughness: 0.4
                    }
                }

                // AirPurifier: vertical tower + PM2.5 quality indicator ring
                Node {
                    visible: devNode.devType === "AirPurifier"

                    Model {
                        pickable: devNode.devType === "AirPurifier"
                        objectName: devNode.pickTag
                        source: "#Cube"
                        scale: Qt.vector3d(0.36, 0.78, 0.36)
                        materials: PrincipledMaterial {
                            baseColor: devNode.isOn ? "#E8EEF5" : "#6D7A91"
                            roughness: 0.48
                        }
                    }

                    Model {
                        pickable: devNode.devType === "AirPurifier"
                        objectName: devNode.pickTag
                        source: "#Cylinder"
                        position: Qt.vector3d(0, 41, 0)
                        scale: Qt.vector3d(0.30, 0.04, 0.30)
                        materials: PrincipledMaterial {
                            baseColor: devNode.isOn ? devNode.airColor : "#465066"
                            emissiveFactor: devNode.isOn
                                ? Qt.vector3d(devNode.airColor.r, devNode.airColor.g, devNode.airColor.b)
                                : Qt.vector3d(0, 0, 0)
                            lighting: devNode.isOn
                                ? PrincipledMaterial.NoLighting
                                : PrincipledMaterial.FragmentLighting
                            roughness: 0.25
                        }
                    }
                }

                // SmartTV: flat-panel bezel + glowing screen + stand
                Node {
                    visible: devNode.devType === "SmartTV"

                    Model {
                        pickable: devNode.devType === "SmartTV"
                        objectName: devNode.pickTag
                        source: "#Cube"
                        scale: Qt.vector3d(1.38, 0.80, 0.08)
                        materials: PrincipledMaterial {
                            baseColor: "#1B2230"
                            roughness: 0.45
                        }
                    }

                    Model {
                        pickable: devNode.devType === "SmartTV"
                        objectName: devNode.pickTag
                        source: "#Cube"
                        position: Qt.vector3d(0, 0, 4.5)
                        scale: Qt.vector3d(1.28, 0.70, 0.02)
                        materials: PrincipledMaterial {
                            baseColor: devNode.isOn ? "#5CC8FF" : "#0D1320"
                            emissiveFactor: devNode.isOn
                                ? Qt.vector3d(0.24, 0.68, 0.96)
                                : Qt.vector3d(0, 0, 0)
                            lighting: devNode.isOn
                                ? PrincipledMaterial.NoLighting
                                : PrincipledMaterial.FragmentLighting
                            roughness: 0.18
                        }
                    }

                    Model {
                        pickable: devNode.devType === "SmartTV"
                        objectName: devNode.pickTag
                        source: "#Cube"
                        position: Qt.vector3d(0, -44, 0)
                        scale: Qt.vector3d(0.55, 0.06, 0.24)
                        materials: PrincipledMaterial {
                            baseColor: "#2C3548"
                            roughness: 0.5
                        }
                    }
                }

                // CeilingFan: stem + hub + 4 spinning blades
                Node {
                    visible: devNode.devType === "CeilingFan"

                    // Downrod stem
                    Model {
                        pickable: devNode.devType === "CeilingFan"
                        objectName: devNode.pickTag
                        source: "#Cylinder"
                        position: Qt.vector3d(0, 14, 0)
                        scale: Qt.vector3d(0.06, 0.28, 0.06)
                        materials: PrincipledMaterial {
                            baseColor: "#8E9BB0"
                            roughness: 0.5
                        }
                    }

                    // Spinning rotor hub + 4 blades
                    Node {
                        id: fanRotor
                        NumberAnimation on eulerRotation.y {
                            from: 0
                            to: 360
                            duration: devNode.fanPeriodMs
                            loops: Animation.Infinite
                            running: devNode.devType === "CeilingFan" && devNode.isOn && root.visible
                        }

                        Model {
                            pickable: devNode.devType === "CeilingFan"
                            objectName: devNode.pickTag
                            source: "#Cylinder"
                            scale: Qt.vector3d(0.22, 0.10, 0.22)
                            materials: PrincipledMaterial {
                                baseColor: devNode.isOn ? Theme.accentCool : "#5A6782"
                                emissiveFactor: devNode.isOn
                                    ? Qt.vector3d(0.12, 0.48, 0.58)
                                    : Qt.vector3d(0, 0, 0)
                                roughness: 0.4
                            }
                        }

                        Model {
                            pickable: devNode.devType === "CeilingFan"
                            objectName: devNode.pickTag
                            source: "#Cube"
                            scale: Qt.vector3d(1.25, 0.03, 0.14)
                            materials: PrincipledMaterial {
                                baseColor: devNode.isOn ? "#DCE9F7" : "#6D7A91"
                                roughness: 0.6
                            }
                        }

                        Model {
                            pickable: devNode.devType === "CeilingFan"
                            objectName: devNode.pickTag
                            source: "#Cube"
                            eulerRotation.y: 90
                            scale: Qt.vector3d(1.25, 0.03, 0.14)
                            materials: PrincipledMaterial {
                                baseColor: devNode.isOn ? "#DCE9F7" : "#6D7A91"
                                roughness: 0.6
                            }
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        id: orbitArea
        anchors.fill: parent
        enabled: root.interactiveCamera
        property real lx: 0
        property real ly: 0
        property real downX: 0
        property real downY: 0
        onPressed: (e) => {
            lx = e.x
            ly = e.y
            downX = e.x
            downY = e.y
        }
        onPositionChanged: (e) => {
            root.yaw -= (e.x - lx) * 0.4
            root.pitch = Math.max(-89, Math.min(-15, root.pitch - (e.y - ly) * 0.3))
            lx = e.x
            ly = e.y
        }
        onReleased: (e) => {
            if (Math.hypot(e.x - downX, e.y - downY) >= 6)
                return
            const hit = customView3D.pick(e.x, e.y)
            if (hit.objectHit && hit.objectHit.objectName) {
                const tag = String(hit.objectHit.objectName)
                if (tag.indexOf("dev:") === 0) {
                    const parts = tag.substring(4).split("|")
                    root.itemPicked(parts[0] || "", parts[1] || "")
                } else if (tag.indexOf("room:") === 0) {
                    root.itemPicked(tag.substring(5), "")
                }
            }
        }
        onWheel: (w) => {
            root.dist = Math.max(350, Math.min(4800, root.dist * (w.angleDelta.y > 0 ? 0.85 : 1.18)))
        }
    }
}
