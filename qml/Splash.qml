pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import SmartHomeHouse
import "house.js" as H

// GPU-accelerated startup blueprint animation using Theme tokens and QtQuick.Shapes.
// Avoids per-frame Canvas repaints, supports click / key skip, and emits
// introStarted() right as the curtain lifts so Main.qml's 3D walls rise visibly.
Rectangle {
    id: splash
    anchors.fill: parent
    color: Theme.panelSolid
    focus: visible

    property SoundManager soundManager: null
    property real timeline: 0
    property bool finishedEmitted: false

    signal introStarted()
    signal finished()

    readonly property string stageText: {
        if (timeline < 0.30)
            return "正在加载建筑户型…"
        if (timeline < 0.62)
            return "正在初始化智能设备…"
        if (timeline < 0.90)
            return "正在同步 3D 数字孪生…"
        return "准备就绪"
    }

    function clamp01(v) {
        return Math.max(0, Math.min(1, v))
    }

    function easeOutCubic(v) {
        const t = clamp01(v)
        return 1 - Math.pow(1 - t, 3)
    }

    function replay() {
        finishedEmitted = false
        opacity = 1
        visible = true
        timeline = 0
        focus = true
        if (soundManager)
            soundManager.play(SoundManager.Startup)
        fadeOut.stop()
        timelineAnim.restart()
    }

    function skip() {
        if (!visible || fadeOut.running)
            return
        if (soundManager)
            soundManager.play(SoundManager.Click)
        timelineAnim.stop()
        timeline = 1
        startExit()
    }

    function startExit() {
        if (!finishedEmitted) {
            finishedEmitted = true
            splash.introStarted()
        }
        fadeOut.restart()
    }

    onSoundManagerChanged: if (soundManager && visible) soundManager.playStartupOnce()
    Component.onCompleted: if (soundManager && visible) soundManager.playStartupOnce()

    Keys.onPressed: (event) => {
        if (visible) {
            event.accepted = true
            skip()
        }
    }

    NumberAnimation {
        id: timelineAnim
        target: splash
        property: "timeline"
        from: 0
        to: 1
        duration: 2800
        easing.type: Easing.InOutQuad
        running: true
        onFinished: splash.startExit()
    }

    SequentialAnimation {
        id: fadeOut
        PauseAnimation { duration: 180 }
        NumberAnimation {
            target: splash
            property: "opacity"
            to: 0
            duration: 620
            easing.type: Easing.OutCubic
        }
        PropertyAction {
            target: splash
            property: "visible"
            value: false
        }
        ScriptAction {
            script: splash.finished()
        }
    }

    // Subtle cockpit radial vignette backdrop
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#131C30" }
            GradientStop { position: 0.55; color: Theme.panelSolid }
            GradientStop { position: 1.0; color: "#090D16" }
        }
    }

    // Architectural blueprint stage centered cleanly across 1280x720 / 1920x1080
    Item {
        id: stage
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -42
        width: Math.min(parent.width * 0.84, 960)
        height: Math.min(parent.height * 0.62, 540)

        readonly property real scaleFactor: Math.min(width / 1720, height / 1120)
        readonly property real ox: width / 2 - 1155 * scaleFactor
        readonly property real oy: height / 2 - 749 * scaleFactor

        function bx(x) { return ox + x * scaleFactor }
        function by(y) { return oy + y * scaleFactor }

        // Soft glowing room pools appearing sequentially
        Repeater {
            model: H.rooms
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property real localP: splash.easeOutCubic((splash.timeline - 0.36 - index * 0.045) * 3.8)
                readonly property real poolSize: 290 * stage.scaleFactor

                x: stage.bx(modelData[1]) - poolSize / 2
                y: stage.by(modelData[2]) - poolSize / 2
                width: poolSize
                height: poolSize
                radius: poolSize / 2
                opacity: localP * 0.24
                scale: 0.6 + 0.4 * localP
                color: index % 2 === 0 ? Theme.accentLight : Theme.accentCool
            }
        }

        // Progressive vector blueprint walls & windows via QtQuick.Shapes
        Repeater {
            model: H.walls.concat(H.windows)
            delegate: Shape {
                id: wallLine
                required property var modelData
                required property int index
                readonly property int totalLines: H.walls.length + H.windows.length
                readonly property bool isWindow: index >= H.walls.length
                readonly property real localP: splash.easeOutCubic(
                    (splash.timeline - 0.42 * (index / totalLines)) * 5.2
                )
                readonly property real x1: stage.bx(modelData[0])
                readonly property real y1: stage.by(modelData[1])
                readonly property real x2: stage.bx(modelData[2])
                readonly property real y2: stage.by(modelData[3])

                anchors.fill: parent
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer
                visible: localP > 0.01

                ShapePath {
                    strokeColor: wallLine.isWindow ? Theme.accentLight : Theme.accentCool
                    strokeWidth: wallLine.isWindow ? 2.6 : 3.2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    strokeStyle: ShapePath.SolidLine

                    startX: wallLine.x1
                    startY: wallLine.y1
                    PathLine {
                        x: wallLine.x1 + (wallLine.x2 - wallLine.x1) * wallLine.localP
                        y: wallLine.y1 + (wallLine.y2 - wallLine.y1) * wallLine.localP
                    }
                }
            }
        }

        // Smart node dots lighting up in every room center
        Repeater {
            model: H.rooms
            delegate: Item {
                required property var modelData
                required property int index
                readonly property real localP: splash.easeOutCubic((splash.timeline - 0.48 - index * 0.04) * 5.0)
                x: stage.bx(modelData[1])
                y: stage.by(modelData[2])
                opacity: localP
                scale: 0.5 + 0.5 * localP

                Rectangle {
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    radius: 12
                    color: Theme.withAlpha(Theme.accentCool, 0.22)
                    border.width: 1
                    border.color: Theme.accentCool
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.textPrimary
                }
            }
        }
    }

    // Bottom brand crest + eased progress bar + stage label + skip hint
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.space6 + Theme.space3
        spacing: Theme.space3

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.space3
            opacity: splash.easeOutCubic((splash.timeline - 0.14) * 3.2)

            Rectangle {
                width: 40
                height: 40
                radius: Theme.radiusControl
                color: Theme.tintCool
                border.width: 1
                border.color: Theme.withAlpha(Theme.accentCool, 0.55)
                anchors.verticalCenter: parent.verticalCenter

                SvgIcon {
                    anchors.centerIn: parent
                    pathData: Icons.view3d
                    size: 22
                    color: Theme.accentCool
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Text {
                    text: "SmartHome"
                    font.family: Theme.fontFamily
                    font.pixelSize: 28
                    font.weight: Font.Bold
                    color: Theme.textPrimary
                    textFormat: Text.PlainText
                }

                Text {
                    text: "全屋智能控制驾驶舱"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontCaption
                    color: Theme.textSecondary
                    textFormat: Text.PlainText
                }
            }
        }

        // Progress bar track
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            height: 4
            radius: 2
            color: Theme.elevatedBg
            clip: true

            Rectangle {
                height: parent.height
                width: parent.width * splash.timeline
                radius: 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Theme.accentCool }
                    GradientStop { position: 1.0; color: Theme.accentLight }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.space3

            Text {
                text: splash.stageText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontCaption
                color: Theme.accentCool
                textFormat: Text.PlainText
            }

            Text {
                text: "·  点击屏幕或按任意键跳过"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontCaption
                color: Theme.textSecondary
                textFormat: Text.PlainText
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: splash.skip()
    }
}
