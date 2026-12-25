pragma ComponentBehavior: Bound

import QtQuick
import QtQuick3D
import QtQuick3D.Helpers
import SmartHomeHouse
import "house.js" as H
import "components/common"
import "components/controlpanel"

Window {
    id: win
    width: 1280
    height: 720
    minimumWidth: 960
    minimumHeight: 600
    visible: true
    title: "SmartHome 全屋智能驾驶舱"
    color: Theme.panelSolid

    readonly property real k: 0.972          // cm per blueprint pixel
    property bool mode3d: true
    property bool night: true
    property bool tall: false
    property int sel: -1
    property real grow: 0
    property real maxH: tall ? 280 : 120
    readonly property real wallH: grow * maxH
    property var lamps: H.rooms.map(r => true)
    readonly property var smartHome: homeBackend
    property SoundManager soundManager: null

    property real yaw: 0
    property real pitch: -89
    property real dist: 2700
    property vector3d target: Qt.vector3d(0, 0, 0)

    // Smooth camera horizontal offset keeps the house centered in the uncovered
    // left region when the right-side drawer slides open (zero FBO resize cost).
    readonly property real visibleWorldHeight: 2 * dist * Math.tan(Math.PI / 6)
    readonly property real cameraOffsetX: height > 0
        ? (controlPanel.drawerVisualOffset * 0.5) * (visibleWorldHeight / height)
        : 0

    Behavior on maxH { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    Behavior on yaw { enabled: !drag.pressed; NumberAnimation { duration: Theme.animCamera; easing.type: Easing.InOutCubic } }
    Behavior on pitch { enabled: !drag.pressed; NumberAnimation { duration: Theme.animCamera; easing.type: Easing.InOutCubic } }
    Behavior on dist { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Behavior on target { Vector3dAnimation { duration: Theme.animCamera; easing.type: Easing.InOutCubic } }

    SequentialAnimation on grow {
        PauseAnimation { duration: 1200 }
        NumberAnimation { to: 1; duration: 1800; easing.type: Easing.OutCubic }
    }
    Timer { running: true; interval: 1200; onTriggered: { win.pitch = -55; win.dist = 2000 } }

    function px(x) { return (x - 1155) * k }
    function pz(y) { return (y - 749) * k }
    function focusRoom(i) {
        if (i !== sel && soundManager)
            soundManager.play(SoundManager.ViewSwitch)
        sel = i
        target = i < 0 ? Qt.vector3d(0, 0, 0) : Qt.vector3d(px(H.rooms[i][1]), 0, pz(H.rooms[i][2]))
        dist = i < 0 ? 2000 : 850
        pitch = -55
        yaw = 0
    }
    function focusRoomByName(name) {
        if (name === "") {
            focusRoom(-1)
            return
        }
        const idx = H.rooms.findIndex(r => r[0] === name)
        if (idx >= 0)
            focusRoom(idx)
    }
    function syncLamps() {
        lamps = H.rooms.map(r => smartHome.roomLit(r[0]))
    }

    Connections {
        target: win.smartHome
        function onStateChanged() { win.syncLamps() }
    }
    Component.onCompleted: win.syncLamps()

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

    View3D {
        anchors.fill: parent
        environment: ExtendedSceneEnvironment {
            backgroundMode: SceneEnvironment.Color
            clearColor: win.night ? "#0f1422" : "#e7dfd2"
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
        Repeater3D {
            model: H.rooms
            delegate: PointLight {
                required property var modelData
                required property int index
                position: Qt.vector3d(win.px(modelData[1]), 210, win.pz(modelData[2]))
                color: "#ffc47f"
                brightness: win.lamps[index] ? (win.night ? 2.6 : 0.45) : 0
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

    MouseArea {
        id: drag
        anchors.fill: parent
        enabled: win.mode3d
        property real lx
        property real ly
        onPressed: (e) => { lx = e.x; ly = e.y }
        onPositionChanged: (e) => {
            win.yaw -= (e.x - lx) * 0.4
            win.pitch = Math.max(-89, Math.min(-15, win.pitch - (e.y - ly) * 0.3))
            lx = e.x; ly = e.y
        }
        onWheel: (w) => win.dist = Math.max(350, Math.min(4000, win.dist * (w.angleDelta.y > 0 ? 0.85 : 1.18)))
    }

    Canvas {
        id: plan
        anchors.fill: parent
        opacity: win.mode3d ? 0 : 1
        visible: opacity > 0
        transform: Translate {
            x: -controlPanel.drawerVisualOffset * 0.5
        }
        Behavior on opacity { NumberAnimation { duration: Theme.animView } }
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.fillStyle = win.night ? "#0f1422" : "#faf8f4"
            c.fillRect(0, 0, width, height)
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
            H.walls.forEach(w => line(w, w[4] || 25, win.night ? "#6b7d9e" : "#8f8b8d"))
            H.windows.forEach(w => { line(w, 22, win.night ? "#465878" : "#8f8b8d"); line(w, 10, "#3ED6F5") })
            H.doors.forEach(d => line(d, 5, "#b88a62"))
            c.fillStyle = win.night ? "#F2F5FA" : "#17120d"
            c.textAlign = "center"
            c.font = "bold 22px sans-serif"
            H.rooms.forEach(r => c.fillText(r[0] + " " + r[3] + "㎡", r[1], r[2]))
        }
    }

    // Unified dark cockpit top toolbar
    Rectangle {
        x: Theme.space4
        y: Theme.space4
        height: Theme.hitTarget + Theme.space2
        width: topBarRow.implicitWidth + Theme.space2
        radius: Theme.radiusPill
        color: Theme.pillOverlayBg
        border.width: 1
        border.color: Theme.borderSubtle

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
                tooltipText: "切换到 2D 户型平面图"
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
                tooltipText: "切换到 3D 剖面模型视图"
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
                    if (!win.mode3d)
                        plan.requestPaint()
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
        visible: win.mode3d

        Rectangle {
            anchors.centerIn: parent
            height: Theme.hitTarget + Theme.space2
            width: Math.min(parent.width - Theme.space4 * 2, roomPillRow.implicitWidth + Theme.space2)
            radius: Theme.radiusPill
            color: Theme.pillOverlayBg
            border.width: 1
            border.color: Theme.borderSubtle
            clip: true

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
                        active: win.sel < 0
                        accentColor: Theme.accentCool
                        tooltipText: "重置 3D 视角到全屋总览"
                        onClicked: win.focusRoom(-1)
                    }
                    Repeater {
                        model: H.rooms
                        delegate: CockpitButton {
                            required property var modelData
                            required property int index
                            variant: "chip"
                            text: modelData[0]
                            active: win.sel === index
                            accentColor: Theme.accentCool
                            tooltipText: "聚焦「" + modelData[0] + "」（" + modelData[3] + "㎡）"
                            onClicked: win.focusRoom(index)
                        }
                    }
                }
            }
        }
    }

    ControlPanel {
        id: controlPanel
        backend: win.smartHome
        soundManager: win.soundManager
        currentRoom: win.sel >= 0 ? H.rooms[win.sel][0] : ""
        onRoomRequested: (roomName) => win.focusRoomByName(roomName)
    }

    Splash {
        id: splashScreen
        anchors.fill: parent
        z: 999
        soundManager: win.soundManager
        onFinished: {
            console.log("SmartHome 启动完成")
        }
    }
}
