pragma ComponentBehavior: Bound

import QtQuick
import QtQuick3D
import QtQuick3D.Helpers
import SmartHomeHouse
import "../house.js" as H

// Mobile copy of the default-house scene in qml/Main.qml. The desktop file
// stays the reference; this component adds a portrait-first camera and the
// small public surface the mobile shell uses in Step 2.
Item {
    id: scene

    // Public camera, lighting and picking interface.
    property real yaw: 90
    property real pitch: -89
    // Filled in from the viewport aspect ratio and uncovered area above the sheet.
    property real distance: framedDistanceFor(90, -55, width, height, uncoveredHeight)
    property bool nightMode: true
    property bool fullWalls: false
    // Looping effects pause while the Android window is not in the foreground.
    property bool active: true
    // Set false when MobileMain owns the shared sky backdrop behind both 3D and 2D views.
    property bool showSkyBackdrop: true
    // Insets used to keep the house framed in the area uncovered by the bottom sheet.
    property real topInset: 0
    property real coveredHeight: 0
    property bool userZoomed: false

    readonly property real uncoveredHeight: Math.max(120, height - topInset - coveredHeight)
    readonly property real visibleWorldHeight: 2 * distance * Math.tan(cameraFieldOfViewDegrees * 0.5 * Math.PI / 180)
    // Shift camera down in its local Y axis so the house rises into the band above the sheet.
    readonly property real cameraOffsetY: height > 0
        ? -((coveredHeight - topInset) * 0.5) * (visibleWorldHeight / height)
        : 0

    readonly property real k: 0.972          // cm per blueprint pixel
    readonly property real cameraFieldOfViewDegrees: 60
    // Leave a small frame around the house for perspective overhang and the
    // floating mobile controls, which sit in the safe area above the scene.
    readonly property real framingFill: 0.88
    readonly property real standardWallHeightCm: 120
    readonly property real fullWallHeightCm: 280
    readonly property real cameraNearClipCm: 10
    readonly property real cameraFarClipCm: 20000
    readonly property real roomFocusDistanceCm: 880

    property real grow: 0
    property real maxH: fullWalls ? fullWallHeightCm : standardWallHeightCm
    readonly property real wallH: grow * maxH
    readonly property int _selectedRoom: -1
    property int selectedRoom: -1
    property vector3d target: Qt.vector3d(0, 0, 0)
    property bool cameraFocusTransition: false

    // Rich real-time per-room state snapshots computed from the shared backend.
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
    readonly property bool meteorShowerOn: skySettings ? skySettings.meteorShowerEnabled : true

    // Pickable 2D hit-boxes (blueprint coords) derived from room floor regions.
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

    // Outer blueprint footprint, derived from the same room rectangles that
    // define the pickable floor. This keeps the camera framing tied to the
    // model rather than to a separate set of screen-size constants.
    readonly property var footprint: {
        let minX = Infinity
        let maxX = -Infinity
        let minY = Infinity
        let maxY = -Infinity
        for (const roomName in roomBounds) {
            const b = roomBounds[roomName]
            minX = Math.min(minX, b[0])
            maxX = Math.max(maxX, b[2])
            minY = Math.min(minY, b[1])
            maxY = Math.max(maxY, b[3])
        }
        return { minX: minX, maxX: maxX, minZ: minY, maxZ: maxY }
    }

    // For each bounding-box corner, solve the minimum camera distance that
    // keeps it inside the vertical and horizontal frustum. The camera orbits
    // target (the centre of the floor), so a corner at camera-space depth z
    // needs distance >= z + |x| / tan(half horizontal fov) and likewise for y.
    // viewWidth/viewHeight must be the full View3D size; usableHeight limits
    // the vertical fit to the band uncovered by the bottom sheet.
    function framedDistanceFor(cameraYaw, cameraPitch, viewWidth, viewHeight, usableHeight) {
        if (viewWidth <= 0 || viewHeight <= 0)
            return 2000

        const safeUsableHeight = Math.max(120, usableHeight !== undefined ? usableHeight : viewHeight)
        const halfFov = cameraFieldOfViewDegrees * 0.5 * Math.PI / 180
        const tanVertical = Math.tan(halfFov)
        const tanHorizontal = tanVertical * (viewWidth / viewHeight)
        const tanVerticalUsable = tanVertical * (safeUsableHeight / viewHeight)
        const yawRadians = cameraYaw * Math.PI / 180
        const pitchRadians = cameraPitch * Math.PI / 180
        const cosYaw = Math.cos(yawRadians)
        const sinYaw = Math.sin(yawRadians)
        const cosPitch = Math.cos(pitchRadians)
        const sinPitch = Math.sin(pitchRadians)

        const xs = [px(footprint.minX), px(footprint.maxX)]
        const zs = [pz(footprint.minZ), pz(footprint.maxZ)]
        const ys = [0, fullWallHeightCm]
        let required = 0

        for (let xi = 0; xi < xs.length; ++xi) {
            for (let zi = 0; zi < zs.length; ++zi) {
                for (let yi = 0; yi < ys.length; ++yi) {
                    const dx = xs[xi]
                    const dz = zs[zi]
                    const dy = ys[yi]
                    // Inverse yaw, then inverse pitch, matching the camera
                    // node's eulerRotation (pitch, yaw, 0).
                    const xYaw = dx * cosYaw - dz * sinYaw
                    const zYaw = dx * sinYaw + dz * cosYaw
                    const yPitch = dy * cosPitch + zYaw * sinPitch
                    const zPitch = -dy * sinPitch + zYaw * cosPitch
                    const horizontal = Math.abs(xYaw) / (tanHorizontal * framingFill)
                    const vertical = Math.abs(yPitch) / (tanVerticalUsable * framingFill)
                    required = Math.max(required, zPitch + Math.max(horizontal, vertical))
                }
            }
        }
        return Math.max(required, cameraNearClipCm * 2)
    }

    Behavior on maxH {
        NumberAnimation {
            duration: Theme.motionStandardMs
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on yaw {
        enabled: !orbitDrag.active
        NumberAnimation {
            duration: scene.cameraFocusTransition ? Theme.motionCameraMs : Theme.animCamera
            easing.type: scene.cameraFocusTransition ? Easing.BezierSpline : Easing.InOutCubic
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on pitch {
        enabled: !orbitDrag.active
        NumberAnimation {
            duration: scene.cameraFocusTransition ? Theme.motionCameraMs : Theme.animCamera
            easing.type: scene.cameraFocusTransition ? Easing.BezierSpline : Easing.InOutCubic
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on distance {
        enabled: !pinchZoom.active && !orbitDrag.active
        NumberAnimation {
            duration: scene.cameraFocusTransition ? Theme.motionCameraMs : 520
            easing.type: scene.cameraFocusTransition ? Easing.BezierSpline : Easing.OutCubic
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on target {
        enabled: !pinchZoom.active
        Vector3dAnimation {
            duration: scene.cameraFocusTransition ? Theme.motionCameraMs : Theme.animCamera
            easing.type: scene.cameraFocusTransition ? Easing.BezierSpline : Easing.InOutCubic
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }

    // Camera grow-in. The wall rise and camera lift are kept from Main.qml.
    NumberAnimation {
        id: growIntroAnim
        target: scene
        property: "grow"
        from: 0
        to: 1
        duration: 1600
        easing.type: Easing.OutCubic
    }

    Timer {
        id: introCameraDelay
        interval: 120
        onTriggered: scene.pitch = -55
    }

    Timer {
        id: focusCameraTimer
        interval: Theme.motionCameraMs
        onTriggered: scene.cameraFocusTransition = false
    }

    signal roomPicked(string name)
    signal devicePicked(string roomName, string deviceId)
    signal viewReset()

    function px(x) { return (x - 1155) * k }
    function pz(y) { return (y - 749) * k }

    function refitWholeHouse() {
        if (selectedRoom >= 0 || userZoomed || width <= 0 || height <= 0)
            return
        distance = framedDistanceFor(yaw, pitch, width, height, uncoveredHeight)
    }

    function resetView() {
        userZoomed = false
        cameraFocusTransition = true
        focusCameraTimer.restart()
        selectedRoom = -1
        yaw = 90
        pitch = -55
        target = Qt.vector3d(0, 0, 0)
        distance = framedDistanceFor(90, -55, width, height, uncoveredHeight)
        viewReset()
    }

    // Called by the mobile startup flow when the splash hands over. The
    // camera stays covered until then, so the grow-in is never seen early.
    function playIntro() {
        resetView()
        if (Theme.motionReduced) {
            grow = 1
            pitch = -55
            return
        }
        grow = 0
        introCameraDelay.restart()
        growIntroAnim.restart()
    }

    // Moves the orbit target to a room centre, or back to the whole house for
    // an empty name. Unknown names do nothing.
    function focusRoom(name) {
        const index = name === "" ? -1 : H.rooms.findIndex(r => r[0] === name)
        if (name !== "" && index < 0)
            return

        userZoomed = false
        cameraFocusTransition = true
        focusCameraTimer.restart()
        selectedRoom = index
        yaw = 90
        pitch = -55
        if (index < 0) {
            target = Qt.vector3d(0, 0, 0)
            distance = framedDistanceFor(90, -55, width, height, uncoveredHeight)
        } else {
            target = Qt.vector3d(px(H.rooms[index][1]), 0, pz(H.rooms[index][2]))
            distance = roomFocusDistanceCm
        }
    }

    onUncoveredHeightChanged: {
        if (!orbitDrag.active && !pinchZoom.active && selectedRoom < 0 && !userZoomed)
            distance = framedDistanceFor(yaw, pitch, width, height, uncoveredHeight)
    }

    // Returns { room, deviceId } for a hit, or null for the sky/background.
    // A floor hit emits roomPicked; a device hit emits devicePicked.
    function pick(x, y) {
        const hit = view3d.pick(x, y)
        if (!hit || !hit.objectHit || !hit.objectHit.pickRoom)
            return null

        const roomName = String(hit.objectHit.pickRoom)
        const deviceId = String(hit.objectHit.pickDevice || "")
        if (deviceId === "")
            roomPicked(roomName)
        else
            devicePicked(roomName, deviceId)
        return { room: roomName, deviceId: deviceId }
    }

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
        target: scene.smartHome
        function onStateChanged() { scene.syncRoomStates() }
    }

    Component.onCompleted: {
        scene.syncRoomStates()
    }

    component Box: Model {
        id: box
        property var b
        readonly property real top: b[5] < 0 ? scene.wallH : b[5]
        source: "#" + (b[7] || "Cube")
        position: Qt.vector3d(scene.px((b[0] + b[2]) / 2), (b[4] + top) / 2, scene.pz((b[1] + b[3]) / 2))
        scale: Qt.vector3d((b[2] - b[0]) * scene.k / 100, (top - b[4]) / 100, (b[3] - b[1]) * scene.k / 100)
        eulerRotation.y: b[8] || 0
        materials: PrincipledMaterial { baseColor: box.b[6]; roughness: 0.75 }
    }

    component Seg: Model {
        id: seg
        property var s
        property real t: 25
        property real z0: 0
        property real z1: scene.wallH
        property color col: "#efe9df"
        readonly property real dx: (s[2] - s[0]) * scene.k
        readonly property real dz: (s[3] - s[1]) * scene.k
        source: "#Cube"
        position: Qt.vector3d(scene.px((s[0] + s[2]) / 2), (z0 + z1) / 2, scene.pz((s[1] + s[3]) / 2))
        eulerRotation.y: -Math.atan2(dz, dx) * 180 / Math.PI
        scale: Qt.vector3d(Math.hypot(dx, dz) / 100, (z1 - z0) / 100, t * scene.k / 100)
        materials: PrincipledMaterial { baseColor: seg.col; roughness: 0.85 }
    }

    // Live 3D sliding curtain pair mounted on a window segment.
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
        readonly property real curH: Math.max(4, scene.wallH - sill)

        Behavior on openingPct {
            NumberAnimation {
                duration: Theme.motionStandardMs
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.motionStandardCurve
            }
        }

        Model {
            pickable: true
            property string pickRoom: curtainNode.roomName
            property string pickDevice: curtainNode.deviceId
            source: "#Cube"
            position: Qt.vector3d(
                scene.px(curtainNode.wx),
                curtainNode.sill + curtainNode.curH / 2,
                scene.pz(curtainNode.wy1 + curtainNode.panelLen / 2)
            )
            scale: Qt.vector3d(0.08, curtainNode.curH / 100, curtainNode.panelLen * scene.k / 100)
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
                scene.px(curtainNode.wx),
                curtainNode.sill + curtainNode.curH / 2,
                scene.pz(curtainNode.wy2 - curtainNode.panelLen / 2)
            )
            scale: Qt.vector3d(0.08, curtainNode.curH / 100, curtainNode.panelLen * scene.k / 100)
            materials: PrincipledMaterial {
                baseColor: Theme.accentCurtain
                roughness: 0.72
            }
        }
    }

    // Scenic backdrop behind the transparent night view (used only standalone;
    // MobileMain supplies a shared sky backdrop behind both 3D and 2D views).
    Rectangle {
        id: skyBackdrop
        anchors.fill: parent
        visible: scene.showSkyBackdrop
        color: scene.nightMode ? Theme.skyNight : Theme.skyDay3d
        Behavior on color {
            ColorAnimation {
                duration: Theme.motionStandardMs
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.motionStandardCurve
            }
        }

        MeteorShowerItem {
            anchors.fill: parent
            active: scene.showSkyBackdrop && scene.nightMode && scene.meteorShowerOn && scene.active
            paused: !scene.active
            fadeDuration: Theme.animSkyFade
        }
    }

    View3D {
        id: view3d
        anchors.fill: parent
        environment: ExtendedSceneEnvironment {
            // Transparent when hosted inside MobileMain's shared sky backdrop so
            // night meteors show behind the house. Day lighting stays unchanged.
            backgroundMode: (!scene.showSkyBackdrop || scene.nightMode) ? SceneEnvironment.Transparent : SceneEnvironment.Color
            clearColor: Theme.skyDay3d
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.High
            aoEnabled: true
            aoStrength: 70
            aoDistance: 18
        }
        Node {
            position: scene.target
            eulerRotation: Qt.vector3d(scene.pitch, scene.yaw, 0)
            PerspectiveCamera {
                y: scene.cameraOffsetY
                z: scene.distance
                fieldOfView: scene.cameraFieldOfViewDegrees
                fieldOfViewOrientation: PerspectiveCamera.Vertical
                clipNear: scene.cameraNearClipCm
                clipFar: scene.cameraFarClipCm
            }
        }
        DirectionalLight {
            eulerRotation: Qt.vector3d(-55, -35, 0)
            brightness: scene.nightMode ? 0.18 : 0.9
            ambientColor: scene.nightMode ? "#1c2030" : "#60584f"
            castsShadow: true
            shadowFactor: 60
            shadowMapQuality: Light.ShadowMapQualityVeryHigh
            shadowMapFar: 5000
        }

        // Real-time room point lights driven by Light brightness and Kelvin temp.
        Repeater3D {
            model: H.rooms
            delegate: PointLight {
                required property var modelData
                required property int index
                readonly property var st: scene.roomStates[index]
                readonly property real brightRatio: st && st.lit ? Math.max(0.12, st.brightness / 100.0) : 0
                position: Qt.vector3d(scene.px(modelData[1]), 210, scene.pz(modelData[2]))
                color: st ? Theme.lightColorForTemp(st.colorTemp) : "#ffc47f"
                brightness: brightRatio > 0
                    ? (scene.nightMode ? (0.35 + 2.65 * brightRatio) : (0.12 + 0.55 * brightRatio))
                    : 0
            }
        }

        // Pickable room floor pads plus the subtle selection highlight border.
        Repeater3D {
            model: H.rooms
            delegate: Model {
                id: roomPad
                required property var modelData
                required property int index
                readonly property var roomRect: scene.roomBounds[modelData[0]] || [modelData[1] - 100, modelData[2] - 100, modelData[1] + 100, modelData[2] + 100]
                readonly property bool isSelected: scene.selectedRoom === index
                property string pickRoom: modelData[0]
                property string pickDevice: ""

                pickable: true
                source: "#Cube"
                position: Qt.vector3d(scene.px((roomRect[0] + roomRect[2]) / 2), 2.5, scene.pz((roomRect[1] + roomRect[3]) / 2))
                scale: Qt.vector3d((roomRect[2] - roomRect[0]) * scene.k / 100, 0.04, (roomRect[3] - roomRect[1]) * scene.k / 100)
                materials: PrincipledMaterial {
                    baseColor: Theme.accentCool
                    emissiveFactor: roomPad.isSelected ? Qt.vector3d(0.24, 0.84, 0.96) : Qt.vector3d(0, 0, 0)
                    opacity: roomPad.isSelected ? 0.20 : 0.002
                    lighting: PrincipledMaterial.NoLighting
                }
            }
        }

        // Live AC airflow halo rings above rooms with active AC.
        Repeater3D {
            model: H.rooms
            delegate: Model {
                id: acHalo
                required property var modelData
                required property int index
                readonly property var st: scene.roomStates[index]
                readonly property bool active: st !== null && st.acOn
                readonly property color modeCol: st ? Theme.accentForDeviceType("AirConditioner", st.acMode) : Theme.accentCool
                property string pickRoom: modelData[0]
                property string pickDevice: st ? st.acId : ""

                visible: active
                pickable: active
                source: "#Cylinder"
                position: Qt.vector3d(scene.px(modelData[1]), scene.wallH + 38, scene.pz(modelData[2]))
                scale: Qt.vector3d(0.95, 0.03, 0.95)
                opacity: 0.42
                materials: PrincipledMaterial {
                    baseColor: acHalo.modeCol
                    emissiveFactor: Qt.vector3d(acHalo.modeCol.r, acHalo.modeCol.g, acHalo.modeCol.b)
                    lighting: PrincipledMaterial.NoLighting
                }

                SequentialAnimation on scale {
                    running: scene.active && acHalo.active
                    loops: Animation.Infinite
                    Vector3dAnimation { to: Qt.vector3d(1.22, 0.03, 1.22); duration: 1100; easing.type: Easing.InOutSine }
                    Vector3dAnimation { to: Qt.vector3d(0.92, 0.03, 0.92); duration: 1100; easing.type: Easing.InOutSine }
                }
            }
        }

        // Live 3D sliding curtains for 客厅 (C1) and 主卧 (C2).
        LiveCurtainPair {
            wx: 392
            wy1: 932
            wy2: 1246
            sill: 15
            openingPct: scene.livingCurtainOpen
            roomName: "客厅"
            deviceId: "C1"
        }
        LiveCurtainPair {
            wx: 554
            wy1: 512
            wy2: 606
            sill: 45
            openingPct: scene.masterCurtainOpen
            roomName: "主卧"
            deviceId: "C2"
        }

        // Front door lock status pillar (green = locked, red = unlocked).
        Model {
            pickable: true
            property string pickRoom: "客厅"
            property string pickDevice: "D1"
            source: "#Cylinder"
            position: Qt.vector3d(scene.px(1143), Math.min(scene.wallH, 115) + 26, scene.pz(1237))
            scale: Qt.vector3d(0.22, 0.14, 0.22)
            materials: PrincipledMaterial {
                baseColor: scene.frontDoorLocked ? Theme.accentSafe : Theme.accentAlarm
                emissiveFactor: scene.frontDoorLocked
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
                z1: Math.min(scene.wallH, 210)
                col: "#8b5e3c"
            }
        }
        Repeater3D {
            model: H.windows
            delegate: Node {
                id: windowSegItem
                required property var modelData
                Seg { s: windowSegItem.modelData; z1: Math.min(scene.wallH, windowSegItem.modelData[4]) }
                Seg {
                    s: windowSegItem.modelData
                    t: 6
                    z0: Math.min(scene.wallH, windowSegItem.modelData[4])
                    col: "#8ec5ee"
                    opacity: 0.35
                }
            }
        }
    }

    // Pointer handlers live in a surface that stops at the top of the bottom
    // sheet. Touches on the sheet then belong to the page's Flickable instead
    // of orbiting or picking the scene behind it.
    Item {
        id: gestureSurface
        x: 0
        y: 0
        width: scene.width
        height: Math.max(0, scene.height - scene.coveredHeight)

        // Multi-touch gesture layer: 1-finger orbit, 2-finger pinch zoom & pan,
        // double-tap reset, and single-tap picking (drags never count as taps).
        DragHandler {
            id: orbitDrag
            target: null
            minimumPointCount: 1
            maximumPointCount: 1
            dragThreshold: 8
            property real lastX: 0
            property real lastY: 0
            onActiveChanged: {
                if (active) {
                    scene.cameraFocusTransition = false
                    focusCameraTimer.stop()
                    lastX = centroid.position.x
                    lastY = centroid.position.y
                }
            }
            onCentroidChanged: {
                if (!active)
                    return
                const dx = centroid.position.x - lastX
                const dy = centroid.position.y - lastY
                lastX = centroid.position.x
                lastY = centroid.position.y
                scene.yaw -= dx * 0.4
                scene.pitch = Math.max(-89, Math.min(-15, scene.pitch - dy * 0.3))
                // Keep the rotated footprint inside the visible portrait band when
                // the user has not manually zoomed in.
                if (!scene.userZoomed && scene.selectedRoom < 0) {
                    const fitted = scene.framedDistanceFor(scene.yaw, scene.pitch, scene.width, scene.height, scene.uncoveredHeight)
                    scene.distance = fitted
                }
            }
        }

        PinchHandler {
            id: pinchZoom
            target: null
            minimumPointCount: 2
            maximumPointCount: 2
            property real startDistance: 2000
            property real lastCx: 0
            property real lastCy: 0
            onActiveChanged: {
                if (active) {
                    scene.cameraFocusTransition = false
                    focusCameraTimer.stop()
                    scene.userZoomed = true
                    startDistance = scene.distance
                    lastCx = centroid.position.x
                    lastCy = centroid.position.y
                }
            }
            onActiveScaleChanged: {
                if (!active || activeScale <= 0.01)
                    return
                scene.distance = Math.max(350, Math.min(4500, startDistance / activeScale))
            }
            onCentroidChanged: {
                if (!active || scene.height <= 0)
                    return
                const dx = centroid.position.x - lastCx
                const dy = centroid.position.y - lastCy
                lastCx = centroid.position.x
                lastCy = centroid.position.y

                const worldPerPx = scene.visibleWorldHeight / scene.height
                const yawRad = scene.yaw * Math.PI / 180
                const pitchRad = scene.pitch * Math.PI / 180
                const cosYaw = Math.cos(yawRad)
                const sinYaw = Math.sin(yawRad)
                const pitchFactor = Math.max(0.35, -Math.sin(pitchRad))

                // Pan across the ground XZ plane in screen-aligned directions.
                const moveRight = -dx * worldPerPx
                const moveUp = -dy * worldPerPx / pitchFactor
                const nextX = scene.target.x + moveRight * cosYaw - moveUp * sinYaw
                const nextZ = scene.target.z + moveRight * (-sinYaw) - moveUp * cosYaw
                const minX = scene.px(scene.footprint.minX) - 200
                const maxX = scene.px(scene.footprint.maxX) + 200
                const minZ = scene.pz(scene.footprint.minZ) - 200
                const maxZ = scene.pz(scene.footprint.maxZ) + 200
                scene.target = Qt.vector3d(
                    Math.max(minX, Math.min(maxX, nextX)),
                    0,
                    Math.max(minZ, Math.min(maxZ, nextZ))
                )
            }
        }

        TapHandler {
            id: sceneTap
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onSingleTapped: (eventPoint) => {
                if (orbitDrag.active || pinchZoom.active)
                    return
                scene.pick(eventPoint.position.x, eventPoint.position.y)
            }
            onDoubleTapped: {
                scene.resetView()
            }
        }
    }
}
