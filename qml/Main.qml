pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick3D
import QtQuick3D.Helpers
import SmartHomeHouse
import "house.js" as H
import "components/common"
import "components/controlpanel"
import "components/house"
import "components/editor"
import "components/customhouse"
import "components/window"

Window {
    id: win
    width: 1280
    height: 720
    minimumWidth: 840
    minimumHeight: 520
    flags: Qt.Window | Qt.CustomizeWindowHint | Qt.ExpandedClientAreaHint
        | Qt.NoTitleBarBackgroundHint
    visible: startupState.mainWindowVisible
    title: "SmartHome 全屋智能驾驶舱"
    color: Theme.panelSolid

    readonly property real k: 0.972          // cm per blueprint pixel
    property bool mode3d: true
    property bool night: true
    property bool tall: false
    property int sel: -1
    property string highlightedDeviceId: ""
    property real grow: 0
    property real maxH: tall ? 280 : 120
    readonly property real wallH: grow * maxH

    // Rich real-time per-room state snapshots computed from backend
    property var roomStates: H.rooms.map(r => ({
        name: r[0],
        lit: true,
        brightness: 80,
        colorTemp: 4000,
        acOn: false,
        acMode: "制冷",
        acTemp: 26,
        acId: "",
        hasCurtain: false,
        curtainOpen: 60,
        curtainId: "",
        hasSensor: false,
        sensorTemp: 0,
        hasDoorLock: false,
        doorLocked: true,
        doorLockId: "",
        activeCount: 0,
        totalCount: 0
    }))

    readonly property var smartHome: homeBackend
    readonly property var houseLib: houseLibrary
    readonly property var houseEdit: houseEditor
    readonly property bool isDefaultHouse: houseLib ? houseLib.isDefaultHouse : true
    readonly property bool editorActive: houseEdit ? houseEdit.active : false
    readonly property var activeCustomLayout: houseLib ? houseLib.activeLayout : ({})
    property string customSelectedRoom: ""
    property SoundManager soundManager: null
    property SkySettings skySettings: null
    readonly property bool meteorShowerOn: win.skySettings ? win.skySettings.meteorShowerEnabled : true
    readonly property bool snowfallOn: win.skySettings ? win.skySettings.snowfallEnabled : true

    readonly property var activeRoomList: isDefaultHouse
        ? H.rooms.map(r => ({ name: r[0], area: r[3] }))
        : ((activeCustomLayout && activeCustomLayout.rooms)
            ? activeCustomLayout.rooms.map(r => ({ name: String(r.name), area: Number(r.area || 0).toFixed(1) }))
            : [])

    property real yaw: 0
    property real pitch: -89
    property real dist: 2650
    property vector3d target: Qt.vector3d(0, 0, 0)
    property bool cameraFocusTransition: false

    // Smooth camera horizontal offset keeps the house centered in the uncovered
    // left region when the right-side drawer slides open (zero FBO resize cost).
    readonly property real visibleWorldHeight: 2 * dist * Math.tan(Math.PI / 6)
    readonly property real cameraOffsetX: height > 0
        ? (controlPanel.drawerVisualOffset * 0.5) * (visibleWorldHeight / height)
        : 0

    // Pickable 2D hit-boxes (blueprint coords) derived from room floor regions
    readonly property var roomBounds: ({
        "客厅": [566, 849, 1096, 1250],
        "主卧": [553, 446, 1071, 824],
        "卧室1": [1096, 248, 1508, 668],
        "卧室2": [1534, 315, 1928, 666],
        "餐厅": [1096, 693, 1508, 1093],
        "厨房": [1508, 899, 1862, 1093],
        "卫生间": [1508, 690, 1862, 873],
        "阳台": [382, 929, 566, 1250]
    })

    Behavior on maxH { NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }
    Behavior on yaw {
        enabled: !drag.pressed
        NumberAnimation {
            duration: win.cameraFocusTransition ? Theme.motionCameraMs : Theme.animCamera
            easing.type: win.cameraFocusTransition ? Easing.BezierSpline : Easing.InOutCubic
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on pitch {
        enabled: !drag.pressed
        NumberAnimation {
            duration: win.cameraFocusTransition ? Theme.motionCameraMs : Theme.animCamera
            easing.type: win.cameraFocusTransition ? Easing.BezierSpline : Easing.InOutCubic
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on dist {
        NumberAnimation {
            duration: win.cameraFocusTransition ? Theme.motionCameraMs : 700
            easing.type: win.cameraFocusTransition ? Easing.BezierSpline : Easing.OutCubic
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on target {
        Vector3dAnimation {
            duration: win.cameraFocusTransition ? Theme.motionCameraMs : Theme.animCamera
            easing.type: win.cameraFocusTransition ? Easing.BezierSpline : Easing.InOutCubic
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }

    NumberAnimation {
        id: growIntroAnim
        target: win
        property: "grow"
        from: 0
        to: 1
        duration: 1600
        easing.type: Easing.OutCubic
    }

    function playHouseIntro() {
        cameraFocusTransition = false
        focusCameraTimer.stop()
        sel = -1
        target = Qt.vector3d(0, 0, 0)
        yaw = 0
        pitch = -89
        dist = 2650
        grow = 0
        growIntroAnim.restart()
        introCameraDelay.restart()
    }

    Timer {
        id: introCameraDelay
        interval: 120
        onTriggered: {
            win.pitch = -55
            win.dist = 2000
        }
    }

    Timer {
        id: focusCameraTimer
        interval: Theme.motionCameraMs
        onTriggered: win.cameraFocusTransition = false
    }

    function px(x) { return (x - 1155) * k }
    function pz(y) { return (y - 749) * k }

    function findProp(device, key, fallback) {
        if (!device || !device.props)
            return fallback
        const p = device.props.find(item => item.key === key)
        return p ? p.value : fallback
    }

    function roomStateFor(name) {
        for (let i = 0; i < roomStates.length; ++i) {
            if (roomStates[i].name === name)
                return roomStates[i]
        }
        return null
    }

    function syncRoomStates() {
        if (!smartHome)
            return
        const devices = smartHome.devices || []
        roomStates = H.rooms.map(r => {
            const roomName = r[0]
            const roomDevs = devices.filter(d => d.room === roomName)
            const litLights = roomDevs.filter(d => d.type === "Light" && d.on)
            const acs = roomDevs.filter(d => d.type === "AirConditioner")
            const activeAcs = acs.filter(d => d.on)
            const curtains = roomDevs.filter(d => d.type === "Curtain")
            const sensors = roomDevs.filter(d => d.type === "Sensor")
            const locks = roomDevs.filter(d => d.type === "DoorLock")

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

            const mainAc = activeAcs.length > 0 ? activeAcs[0] : (acs.length > 0 ? acs[0] : null)
            const mainCurtain = curtains.length > 0 ? curtains[0] : null
            const mainSensor = sensors.length > 0 ? sensors[0] : null
            const mainLock = locks.length > 0 ? locks[0] : null

            return {
                name: roomName,
                lit: litLights.length > 0,
                brightness: avgBright,
                colorTemp: avgTemp,
                acOn: activeAcs.length > 0,
                acMode: mainAc ? String(findProp(mainAc, "mode", "制冷")) : "制冷",
                acTemp: mainAc ? Number(findProp(mainAc, "temp", 26)) : 26,
                acId: mainAc ? String(mainAc.id) : "",
                hasCurtain: mainCurtain !== null,
                curtainOpen: mainCurtain ? Number(findProp(mainCurtain, "open", 60)) : 60,
                curtainId: mainCurtain ? String(mainCurtain.id) : "",
                hasSensor: mainSensor !== null,
                sensorTemp: mainSensor ? Number(findProp(mainSensor, "reading", 24.5)) : 0,
                hasDoorLock: mainLock !== null,
                doorLocked: locks.every(lk => String(findProp(lk, "locked", "已上锁")) === "已上锁"),
                doorLockId: mainLock ? String(mainLock.id) : "",
                activeCount: roomDevs.filter(d => d.on).length,
                totalCount: roomDevs.length
            }
        })
        if (!mode3d) {
            plan.requestPaint()
            customPlan2d.requestPaint()
        }
    }

    function focusRoom(i) {
        if (i !== sel && soundManager)
            soundManager.play(SoundManager.ViewSwitch)
        cameraFocusTransition = true
        focusCameraTimer.restart()
        sel = i
        target = i < 0 ? Qt.vector3d(0, 0, 0) : Qt.vector3d(px(H.rooms[i][1]), 0, pz(H.rooms[i][2]))
        dist = i < 0 ? 2000 : 880
        pitch = -55
        yaw = 0
        if (!mode3d) {
            plan.requestPaint()
            customPlan2d.requestPaint()
        }
    }

    function focusRoomByName(name) {
        if (!isDefaultHouse) {
            if (name !== customSelectedRoom && soundManager)
                soundManager.play(SoundManager.ViewSwitch)
            customSelectedRoom = name
            customScene3d.focusRoom(name)
            return
        }
        if (name === "") {
            focusRoom(-1)
            return
        }
        const idx = H.rooms.findIndex(r => r[0] === name)
        if (idx >= 0)
            focusRoom(idx)
    }

    function openPickedTarget(roomName, deviceId) {
        focusRoomByName(roomName)
        highlightedDeviceId = deviceId || ""
        controlPanel.openToRoomAndDevice(roomName, deviceId || "")
    }

    function curtainOpenForRoom(roomName) {
        const st = roomStateFor(roomName)
        return st && st.hasCurtain ? st.curtainOpen : 100
    }

    readonly property int livingCurtainOpen: curtainOpenForRoom("客厅")
    readonly property int masterCurtainOpen: curtainOpenForRoom("主卧")
    readonly property bool frontDoorLocked: {
        const st = roomStateFor("客厅")
        return st ? st.doorLocked : true
    }

    Connections {
        target: win.smartHome
        function onStateChanged() { win.syncRoomStates() }
    }
    Component.onCompleted: win.syncRoomStates()

    component Box: Model {
        id: box
        property var b
        readonly property real top: b[5] < 0 ? win.wallH : b[5]
        source: "#" + (b[7] || "Cube")
        position: Qt.vector3d(win.px((b[0] + b[2]) / 2), (b[4] + top) / 2, win.pz((b[1] + b[3]) / 2))
        scale: Qt.vector3d((b[2] - b[0]) * win.k / 100, (top - b[4]) / 100, (b[3] - b[1]) * win.k / 100)
        eulerRotation.y: b[8] || 0
        materials: PrincipledMaterial { baseColor: box.b[6]; roughness: 0.75 }
    }

    component Seg: Model {
        id: seg
        property var s
        property real t: 25
        property real z0: 0
        property real z1: win.wallH
        property color col: "#efe9df"
        readonly property real dx: (s[2] - s[0]) * win.k
        readonly property real dz: (s[3] - s[1]) * win.k
        source: "#Cube"
        position: Qt.vector3d(win.px((s[0] + s[2]) / 2), (z0 + z1) / 2, win.pz((s[1] + s[3]) / 2))
        eulerRotation.y: -Math.atan2(dz, dx) * 180 / Math.PI
        scale: Qt.vector3d(Math.hypot(dx, dz) / 100, (z1 - z0) / 100, t * win.k / 100)
        materials: PrincipledMaterial { baseColor: seg.col; roughness: 0.85 }
    }

    // Live 3D sliding curtain pair mounted on a window segment
    component LiveCurtainPair: Node {
        id: curtainNode
        property real wx: 0
        property real wy1: 0
        property real wy2: 0
        property real sill: 15
        property real openingPct: 60
        property string roomName: ""
        property string deviceId: ""

        readonly property real span: Math.abs(wy2 - wy1)
        readonly property real closedFraction: 1.0 - Math.max(0, Math.min(100, openingPct)) / 100.0
        readonly property real panelLen: Math.max(18, (span * 0.5) * (0.14 + 0.86 * closedFraction))
        readonly property real curH: Math.max(4, win.wallH - sill)

        Behavior on openingPct { NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }

        Model {
            pickable: true
            property string pickRoom: curtainNode.roomName
            property string pickDevice: curtainNode.deviceId
            source: "#Cube"
            position: Qt.vector3d(
                win.px(curtainNode.wx),
                curtainNode.sill + curtainNode.curH / 2,
                win.pz(curtainNode.wy1 + curtainNode.panelLen / 2)
            )
            scale: Qt.vector3d(0.08, curtainNode.curH / 100, curtainNode.panelLen * win.k / 100)
            materials: PrincipledMaterial {
                baseColor: Theme.accentCurtain
                roughness: 0.72
            }
        }
        Model {
            pickable: true
            property string pickRoom: curtainNode.roomName
            property string pickDevice: curtainNode.deviceId
            source: "#Cube"
            position: Qt.vector3d(
                win.px(curtainNode.wx),
                curtainNode.sill + curtainNode.curH / 2,
                win.pz(curtainNode.wy2 - curtainNode.panelLen / 2)
            )
            scale: Qt.vector3d(0.08, curtainNode.curH / 100, curtainNode.panelLen * win.k / 100)
            materials: PrincipledMaterial {
                baseColor: Theme.accentCurtain
                roughness: 0.72
            }
        }
    }

    // Scenic layer (sky, 3D/2D views, decorative particles). GlassSurface
    // captures only this subtree, never the chrome that floats above it.
    Item {
        id: sceneBackdrop
        anchors.fill: parent
        Component.onCompleted: Theme.glassBackdropSource = sceneBackdrop

    // Sky backdrop shared by the default/custom houses and their 2D plans.
    // It sits below every view and control; the decorative meteor layer never
    // handles input.
    Rectangle {
        id: skyBackdrop
        anchors.fill: parent
        visible: !win.editorActive
        color: win.night ? Theme.skyNight : (win.mode3d ? Theme.skyDay3d : Theme.skyDayPlan)
        Behavior on color { ColorAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }

        MeteorShowerItem {
            anchors.fill: parent
            active: win.night && !win.editorActive && win.meteorShowerOn
            fadeDuration: Theme.animSkyFade
        }
    }

    View3D {
        id: view3d
        anchors.fill: parent
        visible: win.isDefaultHouse && !win.editorActive
        environment: ExtendedSceneEnvironment {
            // Transparent at night so the shared sky backdrop and its meteors
            // show through behind the house. Day lighting is unchanged.
            backgroundMode: win.night ? SceneEnvironment.Transparent : SceneEnvironment.Color
            clearColor: Theme.skyDay3d
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.High
            aoEnabled: true
            aoStrength: 70
            aoDistance: 18
        }
        Node {
            position: win.target
            eulerRotation: Qt.vector3d(win.pitch, win.yaw, 0)
            PerspectiveCamera {
                x: win.cameraOffsetX
                z: win.dist
                clipNear: 10
                clipFar: 20000
            }
        }
        DirectionalLight {
            eulerRotation: Qt.vector3d(-55, -35, 0)
            brightness: win.night ? 0.18 : 0.9
            ambientColor: win.night ? "#1c2030" : "#60584f"
            castsShadow: true
            shadowFactor: 60
            shadowMapQuality: Light.ShadowMapQualityVeryHigh
            shadowMapFar: 5000
        }

        // Real-time room point lights driven by Light brightness AND Kelvin colorTemp
        Repeater3D {
            model: H.rooms
            delegate: PointLight {
                required property var modelData
                required property int index
                readonly property var st: win.roomStates[index]
                readonly property real brightRatio: st && st.lit ? Math.max(0.12, st.brightness / 100.0) : 0
                position: Qt.vector3d(win.px(modelData[1]), 210, win.pz(modelData[2]))
                color: st ? Theme.lightColorForTemp(st.colorTemp) : "#ffc47f"
                brightness: brightRatio > 0
                    ? (win.night ? (0.35 + 2.65 * brightRatio) : (0.12 + 0.55 * brightRatio))
                    : 0
            }
        }

        // Pickable room floor hit pads + subtle selection highlight border
        Repeater3D {
            model: H.rooms
            delegate: Model {
                id: roomPad
                required property var modelData
                required property int index
                readonly property var roomRect: win.roomBounds[modelData[0]] || [modelData[1] - 100, modelData[2] - 100, modelData[1] + 100, modelData[2] + 100]
                readonly property bool isSelected: win.sel === index
                property string pickRoom: modelData[0]
                property string pickDevice: ""

                pickable: true
                source: "#Cube"
                position: Qt.vector3d(win.px((roomRect[0] + roomRect[2]) / 2), 2.5, win.pz((roomRect[1] + roomRect[3]) / 2))
                scale: Qt.vector3d((roomRect[2] - roomRect[0]) * win.k / 100, 0.04, (roomRect[3] - roomRect[1]) * win.k / 100)
                materials: PrincipledMaterial {
                    baseColor: Theme.accentCool
                    emissiveFactor: roomPad.isSelected ? Qt.vector3d(0.24, 0.84, 0.96) : Qt.vector3d(0, 0, 0)
                    opacity: roomPad.isSelected ? 0.20 : 0.002
                    lighting: PrincipledMaterial.NoLighting
                }
            }
        }

        // Live AC airflow halo rings above rooms with active AC (paused when off)
        Repeater3D {
            model: H.rooms
            delegate: Model {
                id: acHalo
                required property var modelData
                required property int index
                readonly property var st: win.roomStates[index]
                readonly property bool active: st !== null && st.acOn
                readonly property color modeCol: st ? Theme.accentForDeviceType("AirConditioner", st.acMode) : Theme.accentCool
                property string pickRoom: modelData[0]
                property string pickDevice: st ? st.acId : ""

                visible: active
                pickable: active
                source: "#Cylinder"
                position: Qt.vector3d(win.px(modelData[1]), win.wallH + 38, win.pz(modelData[2]))
                scale: Qt.vector3d(0.95, 0.03, 0.95)
                opacity: 0.42
                materials: PrincipledMaterial {
                    baseColor: acHalo.modeCol
                    emissiveFactor: Qt.vector3d(acHalo.modeCol.r, acHalo.modeCol.g, acHalo.modeCol.b)
                    lighting: PrincipledMaterial.NoLighting
                }

                SequentialAnimation on scale {
                    running: acHalo.active && win.mode3d
                    loops: Animation.Infinite
                    Vector3dAnimation { to: Qt.vector3d(1.22, 0.03, 1.22); duration: 1100; easing.type: Easing.InOutSine }
                    Vector3dAnimation { to: Qt.vector3d(0.92, 0.03, 0.92); duration: 1100; easing.type: Easing.InOutSine }
                }
            }
        }

        // Live 3D sliding curtains for Living Room (C1) and Master Bedroom (C2)
        LiveCurtainPair {
            wx: 392
            wy1: 932
            wy2: 1246
            sill: 15
            openingPct: win.livingCurtainOpen
            roomName: "客厅"
            deviceId: "C1"
        }
        LiveCurtainPair {
            wx: 554
            wy1: 512
            wy2: 606
            sill: 45
            openingPct: win.masterCurtainOpen
            roomName: "主卧"
            deviceId: "C2"
        }

        // Live 3D front door lock status pillar (green = locked, red = unlocked)
        Model {
            pickable: true
            property string pickRoom: "客厅"
            property string pickDevice: "D1"
            source: "#Cylinder"
            position: Qt.vector3d(win.px(1143), Math.min(win.wallH, 115) + 26, win.pz(1237))
            scale: Qt.vector3d(0.22, 0.14, 0.22)
            materials: PrincipledMaterial {
                baseColor: win.frontDoorLocked ? Theme.accentSafe : Theme.accentAlarm
                emissiveFactor: win.frontDoorLocked
                    ? Qt.vector3d(0.2, 0.83, 0.6)
                    : Qt.vector3d(1.0, 0.3, 0.37)
                lighting: PrincipledMaterial.NoLighting
            }
        }

        Repeater3D {
            model: H.items
            delegate: Box {
                required property var modelData
                b: modelData
            }
        }
        Repeater3D {
            model: H.walls
            delegate: Seg {
                required property var modelData
                s: modelData
                t: modelData[4] || 25
            }
        }
        Repeater3D {
            model: H.doors
            delegate: Seg {
                required property var modelData
                s: modelData
                t: 5
                z1: Math.min(win.wallH, 210)
                col: "#8b5e3c"
            }
        }
        Repeater3D {
            model: H.windows
            delegate: Node {
                id: windowSegItem
                required property var modelData
                Seg { s: windowSegItem.modelData; z1: Math.min(win.wallH, windowSegItem.modelData[4]) }
                Seg { s: windowSegItem.modelData; t: 6; z0: Math.min(win.wallH, windowSegItem.modelData[4]); col: "#8ec5ee"; opacity: 0.35 }
            }
        }
    }

    // 3D Orbit drag + Click-to-pick room or device
    MouseArea {
        id: drag
        anchors.fill: parent
        enabled: win.isDefaultHouse && !win.editorActive && win.mode3d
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
            win.yaw -= (e.x - lx) * 0.4
            win.pitch = Math.max(-89, Math.min(-15, win.pitch - (e.y - ly) * 0.3))
            lx = e.x
            ly = e.y
        }
        onReleased: (e) => {
            if (Math.hypot(e.x - downX, e.y - downY) >= 6)
                return
            const hit = view3d.pick(e.x, e.y)
            if (hit.objectHit && hit.objectHit.pickRoom) {
                win.openPickedTarget(String(hit.objectHit.pickRoom), String(hit.objectHit.pickDevice || ""))
            }
        }
        onWheel: (w) => win.dist = Math.max(350, Math.min(4000, win.dist * (w.angleDelta.y > 0 ? 0.85 : 1.18)))
    }

    // Upgraded interactive dual-theme 2D blueprint with live state overlays
    Canvas {
        id: plan
        anchors.fill: parent
        opacity: win.isDefaultHouse && !win.editorActive && !win.mode3d ? 1 : 0
        visible: opacity > 0
        transform: Translate {
            x: -controlPanel.drawerVisualOffset * 0.5
        }
        Behavior on opacity { NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }

        function screenToBlueprint(sx, sy) {
            const s = Math.min(width / 1720, (height - 160) / 1100)
            const ox = width / 2 - 1155 * s
            const oy = height / 2 - 749 * s
            return { x: (sx - ox) / s, y: (sy - oy) / s }
        }

        onPaint: {
            const c = getContext("2d")
            c.reset()
            // The shared sky backdrop supplies the base colour so this Canvas
            // stays transparent and the meteor shower remains visible below it.
            c.clearRect(0, 0, width, height)

            // Subtle architectural dot grid in dark mode
            if (win.night) {
                c.fillStyle = "rgba(154,166,191,0.10)"
                for (let gx = 0; gx < width; gx += 40) {
                    for (let gy = 0; gy < height; gy += 40)
                        c.fillRect(gx, gy, 1.5, 1.5)
                }
            }

            const s = Math.min(width / 1720, (height - 160) / 1100)
            c.translate(width / 2 - 1155 * s, height / 2 - 749 * s)
            c.scale(s, s)
            const line = (w, t, color) => {
                c.strokeStyle = color; c.lineWidth = t
                c.beginPath(); c.moveTo(w[0], w[1]); c.lineTo(w[2], w[3]); c.stroke()
            }

            for (const b of H.items) {
                const w = b[2] - b[0], h = b[3] - b[1]
                c.save()
                c.translate(b[0] + w / 2, b[1] + h / 2)
                c.rotate(-(b[8] || 0) * Math.PI / 180)
                c.beginPath()
                if (b[7]) c.ellipse(-w / 2, -h / 2, w, h)
                else c.rect(-w / 2, -h / 2, w, h)
                c.fillStyle = b[6]; c.fill()
                if (b[5] !== 0) { c.lineWidth = 1; c.strokeStyle = win.night ? "#3a4a6b" : "#6d665e"; c.stroke() }
                c.restore()
            }

            // Live radial lighting glow per room following brightness + colorTemp
            for (let i = 0; i < H.rooms.length; ++i) {
                const r = H.rooms[i]
                const st = win.roomStates[i]
                if (!st || !st.lit)
                    continue
                const lCol = Theme.lightColorForTemp(st.colorTemp)
                const alpha = 0.14 + 0.36 * (st.brightness / 100.0)
                const grad = c.createRadialGradient(r[1], r[2], 12, r[1], r[2], 210)
                grad.addColorStop(0, Qt.rgba(lCol.r, lCol.g, lCol.b, alpha))
                grad.addColorStop(1, Qt.rgba(lCol.r, lCol.g, lCol.b, 0))
                c.fillStyle = grad
                c.fillRect(r[1] - 220, r[2] - 220, 440, 440)
            }

            H.walls.forEach(w => line(w, w[4] || 25, win.night ? "#6b7d9e" : "#8f8b8d"))
            H.windows.forEach(w => { line(w, 22, win.night ? "#465878" : "#8f8b8d"); line(w, 10, "#3ED6F5") })
            H.doors.forEach(d => line(d, 5, "#b88a62"))

            // Selected room highlight rectangle
            if (win.sel >= 0 && win.sel < H.rooms.length) {
                const selectedName = H.rooms[win.sel][0]
                const b = win.roomBounds[selectedName]
                if (b) {
                    c.strokeStyle = "#3ED6F5"
                    c.lineWidth = 6
                    c.strokeRect(b[0], b[1], b[2] - b[0], b[3] - b[1])
                }
            }

            // Door lock indicator dot on entrance door
            c.beginPath()
            c.arc(1143, 1237, 16, 0, Math.PI * 2)
            c.fillStyle = win.frontDoorLocked ? "#34D399" : "#FF4D5E"
            c.fill()
            c.strokeStyle = "#121826"
            c.lineWidth = 4
            c.stroke()

            // Room titles + live compact state summary
            c.textAlign = "center"
            for (let j = 0; j < H.rooms.length; ++j) {
                const r = H.rooms[j]
                const st = win.roomStates[j]
                const cx = r[1]
                const cy = r[2]

                c.fillStyle = win.night ? "rgba(18,24,38,0.78)" : "rgba(250,248,244,0.86)"
                c.fillRect(cx - 88, cy - 28, 176, st && (st.hasSensor || st.acOn || st.hasCurtain) ? 62 : 40)

                c.fillStyle = win.night ? "#F2F5FA" : "#17120d"
                c.font = "bold 21px sans-serif"
                c.fillText(r[0] + " " + r[3] + "㎡", cx, cy - 2)

                if (st) {
                    const parts = []
                    if (st.hasSensor)
                        parts.push(st.sensorTemp.toFixed(1) + "°C")
                    if (st.acOn)
                        parts.push(st.acMode + st.acTemp + "°")
                    if (st.hasCurtain)
                        parts.push("帘" + st.curtainOpen + "%")
                    if (parts.length > 0) {
                        c.fillStyle = win.night ? "#3ED6F5" : "#0b5c73"
                        c.font = "bold 17px sans-serif"
                        c.fillText(parts.join(" · "), cx, cy + 24)
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: win.isDefaultHouse && !win.editorActive && !win.mode3d
            cursorShape: Qt.PointingHandCursor
            onClicked: (e) => {
                const bp = plan.screenToBlueprint(e.x, e.y)
                for (let i = 0; i < H.rooms.length; ++i) {
                    const name = H.rooms[i][0]
                    const b = win.roomBounds[name]
                    if (b && bp.x >= b[0] && bp.x <= b[2] && bp.y >= b[1] && bp.y <= b[3]) {
                        win.openPickedTarget(name, "")
                        return
                    }
                }
            }
        }
    }

    // Data-driven 3D & 2D views for user-defined custom houses
    CustomHouseScene3D {
        id: customScene3d
        visible: !win.isDefaultHouse && !win.editorActive && win.mode3d
        layout: win.activeCustomLayout
        runtimeDevices: win.smartHome ? win.smartHome.devices : []
        night: win.night
        transparentBackground: win.night
        tall: win.tall
        selectedRoomName: win.customSelectedRoom
        cameraOffsetX: win.cameraOffsetX
        onItemPicked: (roomName, deviceId) => win.openPickedTarget(roomName, deviceId)
    }

    CustomHousePlan2D {
        id: customPlan2d
        visible: !win.isDefaultHouse && !win.editorActive && !win.mode3d
        layout: win.activeCustomLayout
        runtimeDevices: win.smartHome ? win.smartHome.devices : []
        night: win.night
        selectedRoomName: win.customSelectedRoom
        drawerOffset: controlPanel.drawerVisualOffset
        onItemPicked: (roomName, deviceId) => win.openPickedTarget(roomName, deviceId)
    }

    // Winter snow sits above both the 3D and 2D scenic views but below the
    // toolbar, pills, control drawer and dialogs.  HoverHandler is passive, so
    // clicks, drags, camera rotation and picking pass straight through it.
    SnowfallItem {
        id: snowLayer
        anchors.fill: parent
        active: !win.editorActive && win.snowfallOn
        fadeDuration: Theme.animSkyFade

        HoverHandler {
            id: snowPointer
            blocking: false
            onPointChanged: snowLayer.pointerMoved(point.position.x, point.position.y)
            onHoveredChanged: if (!hovered) snowLayer.clearPointer()
        }
    }
    }

    // Empty top-strip pixels drag the window; the toolbar stays on top of it.
    WindowDragArea {
        x: 0
        y: 0
        width: win.width
        height: Theme.windowDragHeight
        window: win
    }

    // Unified frosted-glass cockpit top toolbar
    GlassSurface {
        visible: !win.editorActive
        x: Theme.space4
        y: Theme.space4
        height: Theme.hitTarget + Theme.space2
        width: topBarRow.implicitWidth + Theme.space2
        cornerRadius: Theme.radiusPill
        highlightEnabled: false

        Row {
            id: topBarRow
            anchors.centerIn: parent
            spacing: Theme.space1

            CockpitButton {
                variant: "chip"
                iconPath: Icons.view2d
                text: "2D 平面"
                active: !win.mode3d
                accentColor: Theme.accentCool
                tooltipText: "切换到 2D 户型平面图（点击房间可直达控制卡）"
                onClicked: {
                    if (win.mode3d && win.soundManager)
                        win.soundManager.play(SoundManager.ViewSwitch)
                    win.mode3d = false
                    plan.requestPaint()
                }
            }
            CockpitButton {
                variant: "chip"
                iconPath: Icons.view3d
                text: "3D 立体"
                active: win.mode3d
                accentColor: Theme.accentCool
                tooltipText: "切换到 3D 剖面模型视图（点击房间可直达控制卡）"
                onClicked: {
                    if (!win.mode3d && win.soundManager)
                        win.soundManager.play(SoundManager.ViewSwitch)
                    win.mode3d = true
                }
            }
            CockpitButton {
                variant: "chip"
                iconPath: win.night ? Icons.moon : Icons.sun
                text: win.night ? "夜间" : "日间"
                active: win.night
                accentColor: Theme.accentCurtain
                tooltipText: "切换 3D/2D 环境昼夜光照"
                onClicked: {
                    win.night = !win.night
                    if (win.soundManager)
                        win.soundManager.play(win.night ? SoundManager.SwitchOn : SoundManager.SwitchOff)
                    if (!win.mode3d) {
                        plan.requestPaint()
                        customPlan2d.requestPaint()
                    }
                }
            }
            CockpitButton {
                variant: "chip"
                iconPath: Icons.wallHeight
                text: "全高墙"
                active: win.tall
                accentColor: Theme.accentLight
                tooltipText: "切换半高剖面墙与全高墙体"
                onClicked: {
                    win.tall = !win.tall
                    if (win.soundManager)
                        win.soundManager.play(win.tall ? SoundManager.SwitchOn : SoundManager.SwitchOff)
                }
            }
        }
    }

    // Bottom room focus pills — dynamically avoid right drawer so nothing overlaps
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: controlPanel.drawerVisualOffset
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.space4
        height: Theme.hitTarget + Theme.space2
        visible: !win.editorActive && win.mode3d

        GlassSurface {
            anchors.centerIn: parent
            height: Theme.hitTarget + Theme.space2
            width: Math.min(parent.width - Theme.space4 * 2, roomPillRow.implicitWidth + Theme.space2)
            cornerRadius: Theme.radiusPill
            highlightEnabled: false

            Flickable {
                anchors.fill: parent
                anchors.margins: Theme.space1
                contentWidth: roomPillRow.implicitWidth
                contentHeight: Theme.hitTarget
                clip: true
                flickableDirection: Flickable.HorizontalFlick

                Row {
                    id: roomPillRow
                    spacing: Theme.space1
                    height: Theme.hitTarget

                    CockpitButton {
                        variant: "chip"
                        text: "全屋"
                        active: win.isDefaultHouse ? (win.sel < 0) : (win.customSelectedRoom === "")
                        accentColor: Theme.accentCool
                        tooltipText: "重置 3D 视角到全屋总览"
                        onClicked: win.focusRoomByName("")
                    }
                    Repeater {
                        model: win.activeRoomList
                        delegate: CockpitButton {
                            id: bottomRoomPill
                            required property var modelData
                            variant: "chip"
                            text: String(modelData.name)
                            active: win.isDefaultHouse
                                ? (win.sel >= 0 && H.rooms[win.sel][0] === String(modelData.name))
                                : (win.customSelectedRoom === String(modelData.name))
                            accentColor: Theme.accentCool
                            tooltipText: "聚焦「" + String(modelData.name) + "」（" + String(modelData.area) + "㎡）"
                            onClicked: win.focusRoomByName(String(bottomRoomPill.modelData.name))
                        }
                    }
                }
            }
        }
    }

    ControlPanel {
        id: controlPanel
        visible: !win.editorActive
        backend: win.smartHome
        soundManager: win.soundManager
        skySettings: win.skySettings
        chromeRightInset: Theme.windowContentRightInset
        topChromeInset: Theme.windowChromeHeight
        externalEditingActive: win.editorActive || myHousesDialog.visible
        currentRoom: win.isDefaultHouse
            ? (win.sel >= 0 ? H.rooms[win.sel][0] : "")
            : win.customSelectedRoom
        onRoomRequested: (roomName) => win.focusRoomByName(roomName)
        onDeviceHighlightRequested: (roomName, deviceId) => {
            win.highlightedDeviceId = deviceId
            if (roomName !== "")
                win.focusRoomByName(roomName)
        }
        onReplaySplashRequested: {
            startupState.requestReplay()
        }
        onHousesPanelRequested: {
            if (!win.editorActive && !controlPanel.drawerOpen)
                myHousesDialog.open()
        }
    }

    MyHousesDialog {
        id: myHousesDialog
        library: win.houseLib
        soundManager: win.soundManager
        onNewHouseEditRequested: (name) => {
            if (win.houseEdit)
                win.houseEdit.openNewHouse(name)
        }
        onEditRequested: (houseId) => {
            if (win.houseEdit)
                win.houseEdit.openHouse(houseId)
        }
        onHouseActivated: (houseId) => {
            win.customSelectedRoom = ""
            if (houseId === "default")
                win.focusRoom(-1)
            else
                customScene3d.frameAll()
        }
    }

    HouseEditorOverlay {
        id: editorOverlay
        editor: win.houseEdit
        soundManager: win.soundManager
        onExitCompleted: (houseId) => {
            if (win.houseLib)
                win.houseLib.refresh()
        }
    }

    WindowChrome {
        parent: Overlay.overlay
        window: win
        z: 100000
        // Plain glyphs have no glass plate, so flip their ink when the bright
        // day scene is directly behind them. Dark surfaces keep light glyphs.
        glyphColor: (win.night || win.editorActive || myHousesDialog.visible
            || controlPanel.drawerVisualOffset > 1) ? Theme.textPrimary : Theme.panelSolid
    }

    onClosing: (close) => {
        if (win.editorActive && win.houseEdit && win.houseEdit.dirty) {
            close.accepted = false
            editorOverlay.requestExit()
            return
        }
        if (win.houseLib)
            win.houseLib.persistActiveCustomState()
    }

    Connections {
        target: startupState
        function onHandoverFinished() {
            win.playHouseIntro()
            console.log("SmartHome 启动完成")
        }
    }
}
