// qmllint disable unqualified
// startupState is the StartupFlow object injected by the application engine.
pragma ComponentBehavior: Bound

import QtQuick
import SmartHomeHouse

// Copilot startup splash: a dedicated frameless, transparent window. The
// first window shows a blueprint sketch, then a left-to-right light sweep
// reveals the rendered 3D house. All loading happens in StartupFlow and the
// status/progress properties below reflect those real stages.
Window {
    id: splashRoot
    width: 720
    height: 450
    visible: false
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    title: "SmartHomeHouse · Copilot"

    property real reveal: 0
    readonly property bool revealing: reveal > 0 && reveal < 1

    function startShow() {
        introAnim.stop()
        wipeAnim.stop()
        reveal = 0
        cardRoot.opacity = 0
        introAnim.restart()
        cardRoot.forceActiveFocus()
    }

    onActiveChanged: {
        if (active)
            cardRoot.forceActiveFocus()
    }
    onClosing: (close) => {
        close.accepted = false
        startupState.requestSkip()
    }

    Connections {
        target: startupState
        function onSplashShown() {
            splashRoot.startShow()
        }
    }

    // Soft layered rim around the floating card (transparent Window corners).
    Rectangle {
        x: 2
        y: 1
        width: 716
        height: 447
        radius: 30
        color: "#23000000"
        antialiasing: true
    }
    Rectangle {
        x: 6
        y: 4
        width: 708
        height: 441
        radius: 26
        color: "#45000000"
        antialiasing: true
    }

    Rectangle {
        id: cardRoot
        x: 10
        y: 8
        width: 700
        height: 432
        radius: 22
        opacity: 0
        border.width: 1
        border.color: "#2B3B56"
        antialiasing: true
        focus: true

        gradient: Gradient {
            GradientStop { position: 0.0; color: "#152238" }
            GradientStop { position: 0.52; color: "#0D182B" }
            GradientStop { position: 1.0; color: "#080F1D" }
        }

        Keys.onPressed: (event) => {
            startupState.requestSkip()
            event.accepted = true
        }

        // Title block
        Text {
            id: titleText
            x: 42
            y: 15
            text: "SmartHomeHouse"
            color: Theme.textPrimary
            font.pixelSize: Theme.fontDisplay
            lineHeight: Theme.lineDisplay
            lineHeightMode: Text.FixedHeight
            height: 48
            verticalAlignment: Text.AlignVCenter
            font.features: ({ "tnum": 1 })
            font.weight: Font.Medium
            font.letterSpacing: 0.2
        }
        Row {
            x: 44
            y: 72
            spacing: 8
            Text {
                text: "Copilot"
                color: Theme.accentCool
                font.pixelSize: Theme.fontSection
                lineHeight: Theme.lineSection
                lineHeightMode: Text.FixedHeight
                height: 20
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                font.weight: Font.Medium
                font.letterSpacing: 0.4
            }
            Rectangle {
                width: 3
                height: 3
                radius: 1.5
                color: "#607089"
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: "v" + startupState.version
                color: Theme.textSecondary
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // A restrained accent rule opposite the title.
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 42
            y: 31
            width: 76
            height: 2
            radius: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#003ED6F5" }
                GradientStop { position: 1.0; color: "#CC3ED6F5" }
            }
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 42
            y: 41
            text: "DIGITAL TWIN"
            color: "#7D96BD"
            font.pixelSize: Theme.fontCaption
            lineHeight: Theme.lineCaption
            lineHeightMode: Text.FixedHeight
            height: 16
            verticalAlignment: Text.AlignVCenter
            font.features: ({ "tnum": 1 })
            font.weight: Font.Medium
            font.letterSpacing: 2.2
        }

        // Sketch -> render reveal.
        Item {
            id: heroArea
            x: 87
            y: 92
            width: 526
            height: 290

            Image {
                id: blueprintImage
                anchors.fill: parent
                source: "qrc:/splash/blueprint.png"
                fillMode: Image.Stretch
                smooth: true
                mipmap: true
                opacity: 1 - splashRoot.reveal
            }

            Rectangle {
                id: scanGlow
                x: heroArea.width * splashRoot.reveal - width
                y: 0
                width: 44
                height: heroArea.height
                visible: splashRoot.revealing
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#003ED6F5" }
                    GradientStop { position: 1.0; color: "#443ED6F5" }
                }
            }

            Item {
                id: renderClip
                x: 0
                y: 0
                height: heroArea.height
                width: heroArea.width * splashRoot.reveal
                clip: true

                Image {
                    id: heroImage
                    width: heroArea.width
                    height: heroArea.height
                    source: "qrc:/splash/hero-house.png"
                    fillMode: Image.Stretch
                    smooth: true
                    mipmap: true
                }
            }

            Rectangle {
                id: scanLine
                x: heroArea.width * splashRoot.reveal - width / 2
                y: 0
                width: 2
                height: heroArea.height
                radius: 1
                color: "#D9ECFBFF"
                visible: splashRoot.revealing
            }
        }

        // Honest, live loading state.
        Row {
            x: 42
            y: 387
            spacing: 9
            Rectangle {
                id: statusDot
                width: 6
                height: 6
                radius: 3
                color: Theme.accentCool
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                id: statusText
                text: startupState.status
                color: Theme.textSecondary
                font.pixelSize: Theme.fontBody
                lineHeight: Theme.lineBody
                lineHeightMode: Text.FixedHeight
                height: 17
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Text {
            id: metaText
            anchors.right: parent.right
            anchors.rightMargin: 42
            y: 389
            text: "v" + startupState.version + "  ·  Qt " + startupState.qtVersion + "  ·  © 2026 Storm-lu"
            color: Theme.textSecondary
            opacity: 0.72
            font.pixelSize: Theme.fontCaption
            lineHeight: Theme.lineCaption
            lineHeightMode: Text.FixedHeight
            height: 16
            verticalAlignment: Text.AlignVCenter
            font.features: ({ "tnum": 1 })
        }

        Rectangle {
            id: progressTrack
            x: 42
            y: 413
            width: parent.width - 84
            height: 3
            radius: 1.5
            color: "#23324A"

            Rectangle {
                id: progressFill
                width: Math.max(2, progressTrack.width * startupState.progress)
                height: parent.height
                radius: parent.radius
                color: Theme.accentCool

                Behavior on width {
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    NumberAnimation {
        id: introAnim
        target: cardRoot
        property: "opacity"
        from: 0
        to: 1
        duration: 250
        easing.type: Easing.OutCubic
        onFinished: wipeAnim.restart()
    }
    NumberAnimation {
        id: wipeAnim
        target: splashRoot
        property: "reveal"
        from: 0
        to: 1
        duration: 1200
        easing.type: Easing.InOutCubic
    }

    MouseArea {
        anchors.fill: parent
        z: 100
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        onPressed: (mouse) => {
            cardRoot.forceActiveFocus()
            startupState.requestSkip()
        }
    }
}
