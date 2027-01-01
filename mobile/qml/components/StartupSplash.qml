pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import SmartHomeHouse

// Portrait presentation of the desktop Splash.qml engineering blueprint.
// It stays inside MobileMain as an app overlay, uses the same StartupFlow-
// compatible contract, and keeps the same six storyboard acts and sound cues.
Item {
    id: splashRoot

    property bool appActive: true
    property real topInset: 0
    property real bottomInset: 0

    // Normalized storyboard progress properties (0..1), same names as desktop.
    property real gridProgress: 0
    property real wallProgress: 0
    property real roofProgress: 0
    property real glowProgress: 0
    property real hubProgress: 0
    property real titleProgress: 0
    property real pushProgress: 0
    property real pulsePhase: 0
    property real contentOpacity: 0

    readonly property real sideMargin: Math.max(24, width * 0.075)
    readonly property real heroWidth: Math.min(width - sideMargin * 2, 460)
    readonly property real heroHeight: heroWidth * 264 / 480
    readonly property real titleGap: Math.max(24, Math.min(50, height * 0.055))
    readonly property real titleBlockHeight: 74

    function strokeDashOffset(len, strokeW, prog) {
        const clamped = Math.max(0, Math.min(1, prog))
        return (1.0 - clamped) * (len / strokeW)
    }

    function startShow() {
        storyAnim.stop()
        pulseAnim.stop()
        presentationTimer.restart()
        splashRoot.opacity = 1
        if (Theme.motionReduced) {
            gridProgress = 1
            wallProgress = 1
            roofProgress = 1
            glowProgress = 1
            hubProgress = 1
            titleProgress = 1
            pushProgress = 0
            pulsePhase = 0
            contentOpacity = 1
            return
        }
        gridProgress = 0
        wallProgress = 0
        roofProgress = 0
        glowProgress = 0
        hubProgress = 0
        titleProgress = 0
        pushProgress = 0
        pulsePhase = 0
        contentOpacity = 0
        storyAnim.restart()
        if (!appActive)
            storyAnim.pause()
    }

    onAppActiveChanged: {
        if (!appActive) {
            if (storyAnim.running && !storyAnim.paused)
                storyAnim.pause()
            if (pulseAnim.running && !pulseAnim.paused)
                pulseAnim.pause()
            if (splashFade.running && !splashFade.paused)
                splashFade.pause()
        } else {
            if (storyAnim.paused)
                storyAnim.resume()
            if (pulseAnim.paused)
                pulseAnim.resume()
            if (splashFade.paused)
                splashFade.resume()
        }
    }

    Connections {
        target: startupState
        function onSplashShown() {
            splashRoot.startShow()
        }
        function onHandoverStarted() {
            splashFade.restart()
        }
    }

    Timer {
        id: presentationTimer
        interval: 50
        repeat: false
        onTriggered: startupState.notifySplashPresented()
    }

    Component.onCompleted: {
        if (startupState.active)
            startShow()
    }

    // Opaque cockpit-blue canvas replaces the desktop floating card. It is
    // already dark on the very first frame, so no white window can flash.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#152238" }
            GradientStop { position: 0.52; color: "#0D182B" }
            GradientStop { position: 1.0; color: "#080F1D" }
        }
    }

    // Soft drafting glow behind the hero, kept subtle so the blueprint leads.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: splashRoot.height * 0.28
        width: splashRoot.width * 1.15
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: "#163ED6F5"
        opacity: 0.42 + 0.28 * splashRoot.gridProgress
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: splashRoot.height * 0.21
        width: splashRoot.width * 0.84
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1
        border.color: "#103ED6F5"
        opacity: 0.35 + 0.25 * splashRoot.gridProgress
    }

    Item {
        anchors.fill: parent
        opacity: splashRoot.contentOpacity

        Item {
            id: heroBlock
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -splashRoot.height * 0.045
            width: splashRoot.heroWidth
            height: splashRoot.heroHeight + splashRoot.titleGap + splashRoot.titleBlockHeight

            Item {
                id: heroArea
                width: parent.width
                height: splashRoot.heroHeight
                clip: true

                Item {
                    id: blueprintCanvas
                    width: 480
                    height: 264
                    anchors.centerIn: parent
                    transformOrigin: Item.Center
                    scale: Math.min(heroArea.width / 480, heroArea.height / 264)
                        * (1.0 + 0.11 * splashRoot.pushProgress)

                // ── Act 1: Faint drafting grid & corner registration marks ──
                Shape {
                    id: gridShape
                    anchors.fill: parent
                    opacity: splashRoot.gridProgress * 0.42
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeColor: "#3A557A"
                        strokeWidth: 0.7
                        fillColor: "transparent"
                        // Subtle isometric guide lines
                        startX: 40; startY: 132
                        PathLine { x: 440; y: 132 }
                        PathMove { x: 240; y: 6 }
                        PathLine { x: 240; y: 258 }
                        // Parallel iso-X guides
                        PathMove { x: 64; y: 92 }
                        PathLine { x: 356; y: 232 }
                        PathMove { x: 124; y: 52 }
                        PathLine { x: 416; y: 192 }
                        PathMove { x: 64; y: 172 }
                        PathLine { x: 236; y: 254 }
                        // Parallel iso-Y guides
                        PathMove { x: 416; y: 92 }
                        PathLine { x: 124; y: 232 }
                        PathMove { x: 356; y: 52 }
                        PathLine { x: 64; y: 192 }
                        PathMove { x: 416; y: 172 }
                        PathLine { x: 244; y: 254 }
                    }

                    // Blueprint corner ticks
                    ShapePath {
                        strokeColor: "#3ED6F5"
                        strokeWidth: 1.1
                        fillColor: "transparent"
                        startX: 14; startY: 26
                        PathLine { x: 14; y: 14 }
                        PathLine { x: 26; y: 14 }
                        PathMove { x: 454; y: 14 }
                        PathLine { x: 466; y: 14 }
                        PathLine { x: 466; y: 26 }
                        PathMove { x: 14; y: 238 }
                        PathLine { x: 14; y: 250 }
                        PathLine { x: 26; y: 250 }
                        PathMove { x: 454; y: 250 }
                        PathLine { x: 466; y: 250 }
                        PathLine { x: 466; y: 238 }
                    }
                }

                // ── Act 4a: Subtle translucent wall fills & warm glowing windows ──
                Shape {
                    id: fillShape
                    anchors.fill: parent
                    opacity: splashRoot.glowProgress
                    preferredRendererType: Shape.CurveRenderer

                    // Left facade subtle blueprint shade
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#163ED6F5"
                        startX: 120; startY: 170.5
                        PathLine { x: 264; y: 239.5 }
                        PathLine { x: 264; y: 144.9 }
                        PathLine { x: 120; y: 75.9 }
                        PathLine { x: 120; y: 170.5 }
                    }

                    // Right gable facade slightly darker shade for 3D depth
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#0D3ED6F5"
                        startX: 264; startY: 239.5
                        PathLine { x: 360; y: 193.5 }
                        PathLine { x: 360; y: 98.9 }
                        PathLine { x: 312; y: 88.9 }
                        PathLine { x: 264; y: 144.9 }
                        PathLine { x: 264; y: 239.5 }
                    }

                    // Front roof plane tint
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#1E2D4C"
                        startX: 103.2; startY: 79.2
                        PathLine { x: 264; y: 156.2 }
                        PathLine { x: 320.4; y: 89.6 }
                        PathLine { x: 159.6; y: 12.6 }
                        PathLine { x: 103.2; y: 79.2 }
                    }

                    // Warm glowing windows (amber)
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#D9FFB547"
                        startX: 138; startY: 164.8
                        PathLine { x: 138; y: 143.9 }
                        PathLine { x: 162; y: 155.4 }
                        PathLine { x: 162; y: 176.3 }
                        PathLine { x: 138; y: 164.8 }
                    }
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#E6FFC66B"
                        startX: 219.6; startY: 203.9
                        PathLine { x: 219.6; y: 183.0 }
                        PathLine { x: 244.8; y: 195.1 }
                        PathLine { x: 244.8; y: 216.0 }
                        PathLine { x: 219.6; y: 203.9 }
                    }
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#CCFFB547"
                        startX: 138; startY: 118.6
                        PathLine { x: 138; y: 97.7 }
                        PathLine { x: 166.8; y: 111.5 }
                        PathLine { x: 166.8; y: 132.4 }
                        PathLine { x: 138; y: 118.6 }
                    }
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#E6FFC66B"
                        startX: 207.6; startY: 152.0
                        PathLine { x: 207.6; y: 131.1 }
                        PathLine { x: 244.8; y: 148.9 }
                        PathLine { x: 244.8; y: 169.8 }
                        PathLine { x: 207.6; y: 152.0 }
                    }
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#B8FFB547"
                        startX: 282; startY: 216.6
                        PathLine { x: 282; y: 195.7 }
                        PathLine { x: 332.4; y: 171.5 }
                        PathLine { x: 332.4; y: 192.4 }
                        PathLine { x: 282; y: 216.6 }
                    }
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#C8FFC66B"
                        startX: 282; startY: 170.4
                        PathLine { x: 282; y: 149.5 }
                        PathLine { x: 332.4; y: 125.3 }
                        PathLine { x: 332.4; y: 146.2 }
                        PathLine { x: 282; y: 170.4 }
                    }
                    ShapePath {
                        strokeColor: "transparent"
                        fillColor: "#B8FFC66B"
                        startX: 301.2; startY: 121.6
                        PathLine { x: 301.2; y: 108.4 }
                        PathLine { x: 322.8; y: 98.0 }
                        PathLine { x: 322.8; y: 111.2 }
                        PathLine { x: 301.2; y: 121.6 }
                    }
                }

                // ── Act 2: Footprint & two-storey walls drawn stroke by stroke ──
                Shape {
                    id: wallShape
                    anchors.fill: parent
                    visible: splashRoot.wallProgress > 0.004
                    preferredRendererType: Shape.CurveRenderer

                    // Ground pad
                    ShapePath {
                        strokeColor: "#4A729D"
                        strokeWidth: 1.0
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [650.0, 650.0]
                        dashOffset: splashRoot.strokeDashOffset(650.0, 1.0, Math.min(1, splashRoot.wallProgress * 1.35))
                        startX: 213.6; startY: 111.9
                        PathLine { x: 386.4; y: 194.7 }
                        PathLine { x: 266.4; y: 252.1 }
                        PathLine { x: 93.6; y: 169.3 }
                        PathLine { x: 213.6; y: 111.9 }
                    }

                    // Base wall line
                    ShapePath {
                        strokeColor: "#3ED6F5"
                        strokeWidth: 1.7
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [267.0 / 1.7, 267.0 / 1.7]
                        dashOffset: splashRoot.strokeDashOffset(267.0, 1.7, Math.min(1, splashRoot.wallProgress * 1.25))
                        startX: 120.0; startY: 170.5
                        PathLine { x: 264.0; y: 239.5 }
                        PathLine { x: 360.0; y: 193.5 }
                    }

                    // Second floor slab line
                    ShapePath {
                        strokeColor: "#63B3D9"
                        strokeWidth: 1.1
                        capStyle: ShapePath.RoundCap
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [267.0 / 1.1, 267.0 / 1.1]
                        dashOffset: splashRoot.strokeDashOffset(267.0, 1.1, Math.max(0, (splashRoot.wallProgress - 0.25) / 0.75))
                        startX: 120.0; startY: 122.1
                        PathLine { x: 264.0; y: 191.1 }
                        PathLine { x: 360.0; y: 145.1 }
                    }

                    // Top wall line
                    ShapePath {
                        strokeColor: "#3ED6F5"
                        strokeWidth: 1.6
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [267.0 / 1.6, 267.0 / 1.6]
                        dashOffset: splashRoot.strokeDashOffset(267.0, 1.6, Math.max(0, (splashRoot.wallProgress - 0.35) / 0.65))
                        startX: 120.0; startY: 75.9
                        PathLine { x: 264.0; y: 144.9 }
                        PathLine { x: 360.0; y: 98.9 }
                    }

                    // Three vertical corner columns
                    ShapePath {
                        strokeColor: "#3ED6F5"
                        strokeWidth: 1.7
                        capStyle: ShapePath.RoundCap
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [96.0 / 1.7, 96.0 / 1.7]
                        dashOffset: splashRoot.strokeDashOffset(96.0, 1.7, Math.max(0, (splashRoot.wallProgress - 0.15) / 0.65))
                        startX: 120.0; startY: 170.5
                        PathLine { x: 120.0; y: 75.9 }
                    }
                    ShapePath {
                        strokeColor: "#7AE8FF"
                        strokeWidth: 1.8
                        capStyle: ShapePath.RoundCap
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [96.0 / 1.8, 96.0 / 1.8]
                        dashOffset: splashRoot.strokeDashOffset(96.0, 1.8, Math.max(0, (splashRoot.wallProgress - 0.20) / 0.65))
                        startX: 264.0; startY: 239.5
                        PathLine { x: 264.0; y: 144.9 }
                    }
                    ShapePath {
                        strokeColor: "#3ED6F5"
                        strokeWidth: 1.7
                        capStyle: ShapePath.RoundCap
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [96.0 / 1.7, 96.0 / 1.7]
                        dashOffset: splashRoot.strokeDashOffset(96.0, 1.7, Math.max(0, (splashRoot.wallProgress - 0.25) / 0.65))
                        startX: 360.0; startY: 193.5
                        PathLine { x: 360.0; y: 98.9 }
                    }
                }

                // ── Act 3: Pitched roof, balcony, door & windows draw ──
                Shape {
                    id: roofShape
                    anchors.fill: parent
                    visible: splashRoot.roofProgress > 0.004
                    preferredRendererType: Shape.CurveRenderer

                    // Front pitched roof plane
                    ShapePath {
                        strokeColor: "#8CEBFF"
                        strokeWidth: 1.9
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [532.0 / 1.9, 532.0 / 1.9]
                        dashOffset: splashRoot.strokeDashOffset(532.0, 1.9, Math.min(1, splashRoot.roofProgress * 1.25))
                        startX: 103.2; startY: 79.2
                        PathLine { x: 264.0; y: 156.2 }
                        PathLine { x: 320.4; y: 89.6 }
                        PathLine { x: 159.6; y: 12.6 }
                        PathLine { x: 103.2; y: 79.2 }
                    }

                    // Back pitched roof slope
                    ShapePath {
                        strokeColor: "#5DAFC9"
                        strokeWidth: 1.5
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [295.0 / 1.5, 295.0 / 1.5]
                        dashOffset: splashRoot.strokeDashOffset(295.0, 1.5, Math.max(0, (splashRoot.roofProgress - 0.15) / 0.7))
                        startX: 320.4; startY: 89.6
                        PathLine { x: 376.8; y: 102.2 }
                        PathLine { x: 216.0; y: 25.1 }
                        PathLine { x: 159.6; y: 12.6 }
                    }

                    // Right gable peak outline
                    ShapePath {
                        strokeColor: "#63B3D9"
                        strokeWidth: 1.2
                        capStyle: ShapePath.RoundCap
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [125.0 / 1.2, 125.0 / 1.2]
                        dashOffset: splashRoot.strokeDashOffset(125.0, 1.2, Math.max(0, (splashRoot.roofProgress - 0.2) / 0.6))
                        startX: 264.0; startY: 146.0
                        PathLine { x: 312.0; y: 88.9 }
                        PathLine { x: 360.0; y: 100.0 }
                    }

                    // Door
                    ShapePath {
                        strokeColor: "#7AE8FF"
                        strokeWidth: 1.4
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [95.0 / 1.4, 95.0 / 1.4]
                        dashOffset: splashRoot.strokeDashOffset(95.0, 1.4, Math.max(0, (splashRoot.roofProgress - 0.25) / 0.6))
                        startX: 180.0; startY: 199.2
                        PathLine { x: 180.0; y: 165.2 }
                        PathLine { x: 202.8; y: 176.1 }
                        PathLine { x: 202.8; y: 210.2 }
                    }

                    // Balcony terrace & railing
                    ShapePath {
                        strokeColor: "#5DAFC9"
                        strokeWidth: 1.1
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [190.0 / 1.1, 190.0 / 1.1]
                        dashOffset: splashRoot.strokeDashOffset(190.0, 1.1, Math.max(0, (splashRoot.roofProgress - 0.35) / 0.65))
                        startX: 188.4; startY: 154.9
                        PathLine { x: 175.2; y: 161.2 }
                        PathLine { x: 235.2; y: 189.9 }
                        PathLine { x: 248.4; y: 183.6 }
                        PathMove { x: 175.2; y: 161.2 }
                        PathLine { x: 175.2; y: 150.2 }
                        PathLine { x: 235.2; y: 178.9 }
                        PathLine { x: 235.2; y: 189.9 }
                    }

                    // Windows (front-left & right gable + attic)
                    Shape {
                        anchors.fill: parent
                        opacity: Math.max(0, Math.min(1, (splashRoot.roofProgress - 0.25) / 0.55))
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: "#8CEBFF"
                            strokeWidth: 1.2
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin
                            fillColor: "transparent"
                            startX: 138; startY: 164.8
                            PathLine { x: 138; y: 143.9 }
                            PathLine { x: 162; y: 155.4 }
                            PathLine { x: 162; y: 176.3 }
                            PathLine { x: 138; y: 164.8 }
                            PathMove { x: 219.6; y: 203.9 }
                            PathLine { x: 219.6; y: 183.0 }
                            PathLine { x: 244.8; y: 195.1 }
                            PathLine { x: 244.8; y: 216.0 }
                            PathLine { x: 219.6; y: 203.9 }
                            PathMove { x: 138; y: 118.6 }
                            PathLine { x: 138; y: 97.7 }
                            PathLine { x: 166.8; y: 111.5 }
                            PathLine { x: 166.8; y: 132.4 }
                            PathLine { x: 138; y: 118.6 }
                            PathMove { x: 207.6; y: 152.0 }
                            PathLine { x: 207.6; y: 131.1 }
                            PathLine { x: 244.8; y: 148.9 }
                            PathLine { x: 244.8; y: 169.8 }
                            PathLine { x: 207.6; y: 152.0 }
                            PathMove { x: 282; y: 216.6 }
                            PathLine { x: 282; y: 195.7 }
                            PathLine { x: 332.4; y: 171.5 }
                            PathLine { x: 332.4; y: 192.4 }
                            PathLine { x: 282; y: 216.6 }
                            PathMove { x: 282; y: 170.4 }
                            PathLine { x: 282; y: 149.5 }
                            PathLine { x: 332.4; y: 125.3 }
                            PathLine { x: 332.4; y: 146.2 }
                            PathLine { x: 282; y: 170.4 }
                            PathMove { x: 301.2; y: 121.6 }
                            PathLine { x: 301.2; y: 108.4 }
                            PathLine { x: 322.8; y: 98.0 }
                            PathLine { x: 322.8; y: 111.2 }
                            PathLine { x: 301.2; y: 121.6 }
                        }
                    }
                }

                // ── Act 4b: Signal links from 5 device nodes to central hub ──
                Shape {
                    id: wiringShape
                    anchors.fill: parent
                    opacity: splashRoot.hubProgress
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeColor: "#663ED6F5"
                        strokeWidth: 1.2
                        fillColor: "transparent"
                        strokeStyle: ShapePath.DashLine
                        dashPattern: [4, 4]
                        // Light -> Hub
                        startX: 62; startY: 66
                        PathQuad { x: 235.2; y: 137.0; controlX: 150; controlY: 68 }
                        // Curtain -> Hub
                        PathMove { x: 46; y: 152 }
                        PathQuad { x: 235.2; y: 137.0; controlX: 136; controlY: 168 }
                        // Lock -> Hub
                        PathMove { x: 96; y: 222 }
                        PathQuad { x: 235.2; y: 137.0; controlX: 162; controlY: 220 }
                        // AC -> Hub
                        PathMove { x: 418; y: 72 }
                        PathQuad { x: 235.2; y: 137.0; controlX: 330; controlY: 72 }
                        // Sensor -> Hub
                        PathMove { x: 422; y: 180 }
                        PathQuad { x: 235.2; y: 137.0; controlX: 336; controlY: 186 }
                    }
                }

                // Central smart hub beacon inside the house
                Item {
                    x: 235.2 - width / 2
                    y: 137.0 - height / 2
                    width: 28
                    height: 28
                    opacity: splashRoot.hubProgress

                    Rectangle {
                        anchors.centerIn: parent
                        width: 14 + 18 * splashRoot.pulsePhase
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 1.4
                        border.color: Theme.withAlpha(Theme.accentCool, Math.max(0, 0.72 * (1 - splashRoot.pulsePhase)))
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        radius: 7
                        color: "#0D182B"
                        border.width: 1.6
                        border.color: Theme.accentCool
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 6
                        height: 6
                        radius: 3
                        color: Theme.accentCool
                    }
                }

                // Soft moving pulse dots along each wire
                Repeater {
                    model: [
                        { x0: 62, y0: 66, cx: 150, cy: 68, col: Theme.accentLight },
                        { x0: 46, y0: 152, cx: 136, cy: 168, col: Theme.accentCurtain },
                        { x0: 96, y0: 222, cx: 162, cy: 220, col: Theme.accentSafe },
                        { x0: 418, y0: 72, cx: 330, cy: 72, col: Theme.accentCool },
                        { x0: 422, y0: 180, cx: 336, cy: 186, col: Theme.accentSafe }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property real t: (splashRoot.pulsePhase + index * 0.2) % 1.0
                        readonly property real inv: 1.0 - t
                        width: 5
                        height: 5
                        radius: 2.5
                        visible: splashRoot.hubProgress > 0.25 && !Theme.motionReduced
                        opacity: Math.sin(t * Math.PI) * splashRoot.hubProgress
                        color: modelData.col
                        x: inv * inv * modelData.x0 + 2 * inv * t * modelData.cx + t * t * 235.2 - 2.5
                        y: inv * inv * modelData.y0 + 2 * inv * t * modelData.cy + t * t * 137.0 - 2.5
                    }
                }

                // 5 Smart device vector icon badges
                Repeater {
                    model: [
                        { px: 62, py: 66, icon: Icons.light, col: Theme.accentLight },
                        { px: 46, py: 152, icon: Icons.curtain, col: Theme.accentCurtain },
                        { px: 96, py: 222, icon: Icons.lock, col: Theme.accentSafe },
                        { px: 418, py: 72, icon: Icons.ac, col: Theme.accentCool },
                        { px: 422, py: 180, icon: Icons.sensor, col: Theme.accentSafe }
                    ]
                    delegate: Rectangle {
                        id: nodeBadge
                        required property var modelData
                        width: 30
                        height: 30
                        radius: 15
                        x: modelData.px - 15
                        y: modelData.py - 15
                        color: "#111D33"
                        border.width: 1.4
                        border.color: Theme.withAlpha(modelData.col, 0.85)
                        opacity: splashRoot.hubProgress
                        scale: 0.72 + 0.28 * splashRoot.hubProgress

                        SvgIcon {
                            anchors.centerIn: parent
                            pathData: nodeBadge.modelData.icon
                            size: Theme.iconSm
                            color: nodeBadge.modelData.col
                        }
                    }
                }
                }
            }

            // App name locks in crisply below the house, as on the desktop card.
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: splashRoot.heroHeight + splashRoot.titleGap
                    + (1 - splashRoot.titleProgress) * 10
                spacing: 2
                opacity: splashRoot.titleProgress

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "SmartHomeHouse"
                    color: Theme.textPrimary
                    font.pixelSize: 30
                    font.weight: Font.Medium
                    font.letterSpacing: 0.4
                    lineHeight: 38
                    lineHeightMode: Text.FixedHeight
                    height: 38
                    verticalAlignment: Text.AlignVCenter
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "全屋智能控制驾驶舱"
                    color: Theme.accentCool
                    font.pixelSize: Theme.fontCaption
                    font.letterSpacing: 2.0
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: Theme.lineCaption
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    // Header metadata sits inside the top safe area.
    Row {
        x: splashRoot.sideMargin
        y: splashRoot.topInset + 20
        spacing: 8
        opacity: 0.25 + 0.75 * splashRoot.gridProgress

        Rectangle {
            width: 8
            height: 8
            radius: 4
            color: Theme.accentCool
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: "DIGITAL TWIN · ARCHITECTURAL BLUEPRINT"
            color: "#7D96BD"
            font.pixelSize: Theme.fontCaption
            font.weight: Font.Medium
            font.letterSpacing: 1.0
            lineHeight: Theme.lineCaption
            lineHeightMode: Text.FixedHeight
            height: Theme.lineCaption
            verticalAlignment: Text.AlignVCenter
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    Rectangle {
        x: splashRoot.sideMargin
        y: splashRoot.topInset + 43
        width: 68
        height: 2
        radius: 1
        opacity: 0.35 + 0.65 * splashRoot.gridProgress
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#003ED6F5" }
            GradientStop { position: 1.0; color: "#CC3ED6F5" }
        }
    }

    // Live startup status, honest build/version footer and slim progress bar.
    Item {
        x: splashRoot.sideMargin
        anchors.bottom: parent.bottom
        anchors.bottomMargin: splashRoot.bottomInset + 24
        width: splashRoot.width - splashRoot.sideMargin * 2
        height: 72
        opacity: 0.55 + 0.45 * splashRoot.gridProgress

        Row {
            spacing: 8
            Rectangle {
                width: 6
                height: 6
                radius: 3
                color: Theme.accentCool
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: startupState.status
                color: Theme.textSecondary
                font.pixelSize: Theme.fontCaption
                font.features: ({ "tnum": 1 })
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: Theme.lineCaption
                verticalAlignment: Text.AlignVCenter
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Text {
            y: 25
            text: "v" + startupState.version + "  ·  Qt " + startupState.qtVersion
                + "  ·  © 2027 Storm-lu"
            color: Theme.textSecondary
            opacity: 0.78
            font.pixelSize: Theme.fontCaption
            font.features: ({ "tnum": 1 })
            lineHeight: Theme.lineCaption
            lineHeightMode: Text.FixedHeight
            height: Theme.lineCaption
            verticalAlignment: Text.AlignVCenter
        }

        Rectangle {
            id: progressTrack
            y: 55
            width: parent.width
            height: 3
            radius: 1.5
            color: "#23324A"

            Rectangle {
                width: Math.max(2, progressTrack.width * startupState.progress)
                height: parent.height
                radius: parent.radius
                color: Theme.accentCool

                Behavior on width {
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    // A touch anywhere skips immediately, matching the desktop click behavior.
    MouseArea {
        anchors.fill: parent
        z: 100
        acceptedButtons: Qt.LeftButton
        onPressed: startupState.requestSkip()
    }

    // ── Master 6-act storyboard timeline (~2600 ms), same order as desktop ──
    SequentialAnimation {
        id: storyAnim

        ParallelAnimation {
            NumberAnimation { target: splashRoot; property: "contentOpacity"; from: 0; to: 1; duration: 280; easing.type: Easing.OutCubic }
            NumberAnimation { target: splashRoot; property: "gridProgress"; from: 0; to: 1; duration: 350; easing.type: Easing.OutCubic }
        }

        NumberAnimation { target: splashRoot; property: "wallProgress"; from: 0; to: 1; duration: 700; easing.type: Easing.InOutCubic }
        NumberAnimation { target: splashRoot; property: "roofProgress"; from: 0; to: 1; duration: 550; easing.type: Easing.OutCubic }

        ScriptAction { script: startupState.playSplashCue("connect") }
        ParallelAnimation {
            NumberAnimation { target: splashRoot; property: "glowProgress"; from: 0; to: 1; duration: 480; easing.type: Easing.OutCubic }
            NumberAnimation { target: splashRoot; property: "hubProgress"; from: 0; to: 1; duration: 550; easing.type: Easing.OutBack; easing.overshoot: 1.05 }
            ScriptAction { script: pulseAnim.restart() }
        }

        ScriptAction { script: startupState.playSplashCue("ready") }
        NumberAnimation { target: splashRoot; property: "titleProgress"; from: 0; to: 1; duration: 300; easing.type: Easing.OutCubic }
        NumberAnimation { target: splashRoot; property: "pushProgress"; from: 0; to: 1; duration: 150; easing.type: Easing.InCubic }
    }

    NumberAnimation {
        id: pulseAnim
        target: splashRoot
        property: "pulsePhase"
        from: 0
        to: 1
        duration: 1400
        loops: Animation.Infinite
        easing.type: Easing.Linear
    }

    NumberAnimation {
        id: splashFade
        target: splashRoot
        property: "opacity"
        to: 0
        duration: 320
        easing.type: Easing.InOutCubic
    }

}
