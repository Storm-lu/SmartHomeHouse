import QtQuick
import QtQuick.Controls.Basic
import QtQuick3D
import QtQuick3D.Helpers
import "house.js" as H
import "components/controlpanel"

Window {
    id: win
    width: 1280; height: 800; visible: true
    title: "SmartHome 法式中古风"
    readonly property real k: 0.972          // cm per blueprint pixel
    property bool mode3d: true
    property bool night: false
    property bool tall: false
    property int sel: -1
    property real grow: 0
    property real maxH: tall ? 280 : 120
    readonly property real wallH: grow * maxH
    property var lamps: H.rooms.map(r => true)
    readonly property var smartHome: homeBackend
    property real yaw: 0
    property real pitch: -89
    property real dist: 2700
    property vector3d target: Qt.vector3d(0, 0, 0)

    Behavior on maxH { NumberAnimation { duration: 500 } }
    Behavior on yaw { enabled: !drag.pressed; NumberAnimation { duration: 1200; easing.type: Easing.InOutCubic } }
    Behavior on pitch { enabled: !drag.pressed; NumberAnimation { duration: 1200; easing.type: Easing.InOutCubic } }
    Behavior on dist { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Behavior on target { Vector3dAnimation { duration: 1200; easing.type: Easing.InOutCubic } }
    SequentialAnimation on grow {
        PauseAnimation { duration: 1200 }
        NumberAnimation { to: 1; duration: 1800; easing.type: Easing.OutCubic }
    }
    Timer { running: true; interval: 1200; onTriggered: { win.pitch = -55; win.dist = 2000 } }

    function px(x) { return (x - 1155) * k }
    function pz(y) { return (y - 749) * k }
    function focusRoom(i) {
        sel = i
        target = i < 0 ? Qt.vector3d(0, 0, 0) : Qt.vector3d(px(H.rooms[i][1]), 0, pz(H.rooms[i][2]))
        dist = i < 0 ? 2000 : 850
        pitch = -55
        yaw = 0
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
    component Pill: Button {
        id: p
        property bool lit: false
        padding: 12
        contentItem: Text { text: p.text; color: p.lit ? "#241a0c" : "#f3e9d8"; font.pixelSize: 15 }
        background: Rectangle { radius: height / 2; color: p.lit ? "#e3b765" : "#e62b231c" }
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
            PerspectiveCamera { z: win.dist; clipNear: 10; clipFar: 20000 }
        }
        DirectionalLight {
            eulerRotation: Qt.vector3d(-55, -35, 0)
            brightness: win.night ? 0.15 : 0.9
            ambientColor: win.night ? "#1c2030" : "#60584f"
            castsShadow: true
            shadowFactor: 60
            shadowMapQuality: Light.ShadowMapQualityVeryHigh
            shadowMapFar: 5000
        }
        Repeater3D {
            model: H.rooms
            delegate: PointLight {
                position: Qt.vector3d(win.px(modelData[1]), 210, win.pz(modelData[2]))
                color: "#ffc47f"
                brightness: win.lamps[index] ? (win.night ? 2.5 : 0.4) : 0
            }
        }
        Repeater3D { model: H.items; delegate: Box { b: modelData } }
        Repeater3D { model: H.walls; delegate: Seg { s: modelData; t: modelData[4] || 25 } }
        Repeater3D { model: H.doors; delegate: Seg { s: modelData; t: 5; z1: Math.min(win.wallH, 210); col: "#8b5e3c" } }
        Repeater3D {
            model: H.windows
            delegate: Node {
                Seg { s: modelData; z1: Math.min(win.wallH, modelData[4]) }
                Seg { s: modelData; t: 6; z0: Math.min(win.wallH, modelData[4]); col: "#8ec5ee"; opacity: 0.35 }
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
        Behavior on opacity { NumberAnimation { duration: 600 } }
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.fillStyle = "#faf8f4"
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
                if (b[5] !== 0) { c.lineWidth = 1; c.strokeStyle = "#6d665e"; c.stroke() }
                c.restore()
            }
            H.walls.forEach(w => line(w, w[4] || 25, "#8f8b8d"))
            H.windows.forEach(w => { line(w, 22, "#8f8b8d"); line(w, 10, "#cfe8fb") })
            H.doors.forEach(d => line(d, 5, "#8b5e3c"))
            c.fillStyle = "#17120d"; c.textAlign = "center"; c.font = "bold 22px sans-serif"
            H.rooms.forEach(r => c.fillText(r[0] + " " + r[3] + "㎡", r[1], r[2]))
        }
    }

    Row {
        x: 20; y: 20; spacing: 8
        Pill { text: "2D 平面"; lit: !win.mode3d; onClicked: { win.mode3d = false; plan.requestPaint() } }
        Pill { text: "3D 立体"; lit: win.mode3d; onClicked: win.mode3d = true }
        Pill { text: "夜间"; lit: win.night; onClicked: win.night = !win.night }
        Pill { text: "全高墙"; lit: win.tall; onClicked: win.tall = !win.tall }
    }
    Row {
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 20 }
        spacing: 6
        visible: win.mode3d
        Pill { text: "全屋"; lit: win.sel < 0; onClicked: win.focusRoom(-1) }
        Repeater {
            model: H.rooms
            delegate: Pill { text: modelData[0]; lit: win.sel === index; onClicked: win.focusRoom(index) }
        }
    }

    // The drawer is the single place where devices, rooms, scenes, logs and
    // configuration are operated.  Its bottom row owns the light switches
    // that used to live at the bottom of the scene.
    ControlPanel {
        id: controlPanel
        backend: win.smartHome
        currentRoom: win.sel >= 0 ? H.rooms[win.sel][0] : ""
    }

    Splash{
        id: splashScreen

        anchors.fill: parent

        z: 999

        onFinished: {
            console.log("SmartHome 启动完成")
        }
    }
}
