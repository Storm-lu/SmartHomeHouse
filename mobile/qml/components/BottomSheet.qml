pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "common"

// Three-detent mobile bottom sheet matching the desktop ControlPanel styling.
// Dragging is restricted to the handle and header region so inner scrollable
// lists and sliders (Step 2 M3 / Step 3) never fight the sheet.
Item {
    id: sheet

    // Public state & geometry API (consumed by MobileMain and Step 3 pages)
    property string sheetState: "collapsed"    // "collapsed" | "half" | "full"
    property real topInset: 0
    property real bottomInset: 0
    property bool showRoomAndScenes: true

    // Backend-driven header properties
    property var backend: null
    property SoundManager soundManager: null
    property string currentRoom: ""
    property int activeDeviceCount: 0
    property int totalDeviceCount: 0
    property int alertCount: 0
    property string primaryAlertText: "安全"
    property string primaryTemperatureText: "--"
    property string primaryTemperatureLabel: "室温"
    property var scenes: []

    property alias roomRowContent: roomRowHost.data
    property alias bodyContent: bodyHost.data
    property alias toastContent: toastHost.data
    property alias quickActionsContent: quickActionsHost.data

    signal sceneTriggered(string sceneName)
    signal stateChangedByUser(string nextState)

    readonly property real availableSpan: Math.max(0, height - topInset - bottomInset)
    readonly property real collapsedHeight: Math.min(availableSpan, headerBlock.implicitHeight)
    readonly property real fullHeight: availableSpan
    readonly property real halfHeight: Math.min(
        fullHeight,
        Math.max(collapsedHeight, Math.round(availableSpan * 0.50))
    )

    // Current sheet height above the bottom bar (bottomInset).
    property real visualHeight: collapsedHeight
    readonly property real coveredHeight: visualHeight + bottomInset
    readonly property bool isDragging: headerDrag.active
    readonly property bool isExpanded: sheetState !== "collapsed"

    property int animatedActiveCount: activeDeviceCount
    Behavior on animatedActiveCount {
        NumberAnimation {
            duration: Theme.motionStandardMs
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }

    // Smooth snap animation (disabled while the user drags).
    property bool snapAnimating: false
    Behavior on visualHeight {
        enabled: sheet.snapAnimating && !sheet.isDragging
        NumberAnimation {
            duration: Theme.motionStandardMs
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }

    function heightForState(stateName) {
        // Compute from the raw inputs here: during a keyboard resize the
        // fullHeight/halfHeight bindings can lag behind availableSpan by one
        // notification, which would otherwise leave visualHeight too large.
        const span = Math.max(0, height - topInset - bottomInset)
        const collapsed = Math.min(span, headerBlock.implicitHeight)
        if (stateName === "full")
            return span
        if (stateName === "half")
            return Math.min(span, Math.max(collapsed, Math.round(span * 0.50)))
        return collapsed
    }

    function snapTo(stateName, animate, withSound) {
        const normalized = (stateName === "full" || stateName === "half") ? stateName : "collapsed"
        const shouldAnimate = animate !== undefined ? animate : true
        const shouldPlaySound = withSound !== undefined ? withSound : true
        const prev = sheetState
        sheetState = normalized
        snapAnimating = shouldAnimate
        visualHeight = heightForState(normalized)
        if (prev !== normalized && shouldPlaySound && soundManager) {
            soundManager.play(normalized === "collapsed" ? SoundManager.DrawerClose : SoundManager.DrawerOpen)
        }
    }

    // Back-key step-down: full -> half -> collapsed -> false (exit app).
    function stepDown() {
        if (sheetState === "full") {
            snapTo("half", true)
            stateChangedByUser("half")
            return true
        }
        if (sheetState === "half") {
            snapTo("collapsed", true)
            stateChangedByUser("collapsed")
            return true
        }
        return false
    }

    // Keep visualHeight anchored to the active detent when viewport or safe areas change.
    onAvailableSpanChanged: {
        if (!isDragging) {
            snapAnimating = false
            visualHeight = heightForState(sheetState)
        }
    }
    onCollapsedHeightChanged: {
        if (!isDragging && sheetState === "collapsed") {
            snapAnimating = false
            visualHeight = collapsedHeight
        }
    }
    Component.onCompleted: {
        snapAnimating = false
        visualHeight = heightForState(sheetState)
    }

    // Visual container anchored right above bottomInset (nav bar / keyboard).
    Item {
        id: panel
        anchors.left: parent.left
        anchors.right: parent.right
        y: sheet.height - sheet.bottomInset - sheet.visualHeight
        height: sheet.visualHeight
        clip: true

        // Absorb touches anywhere on the sheet so they never leak through to
        // orbit or pick the 3D/2D house underneath.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: false
        }

        // Frosted-glass backdrop matching ControlPanel's drawer. Extending below
        // the clipped bottom keeps the top corners rounded and the bottom flat.
        GlassSurface {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: parent.height + Theme.glassRadius
            cornerRadius: Theme.glassRadius
            // Slightly denser dark tint on Android ensures >= 4.5:1 legibility even
            // on GPUs/emulators where MultiEffect backdrop blur is unavailable.
            tintOpacity: 0.84
            highlightEnabled: false
            shadowBlur: 20
            shadowOpacity: 0.30
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ── Draggable Handle + Header + KPI Strip + Scene Chips ──────────
            Item {
                id: headerBlock
                Layout.fillWidth: true
                implicitHeight: headerCol.implicitHeight

                property real dragStartHeight: 0
                property real lastSceneY: 0
                property real lastTimeMs: 0
                property real trackedVelocityY: 0

                DragHandler {
                    id: headerDrag
                    target: null
                    xAxis.enabled: false
                    yAxis.enabled: true
                    dragThreshold: 8
                    onActiveChanged: {
                        if (active) {
                            sheet.snapAnimating = false
                            headerBlock.dragStartHeight = sheet.visualHeight
                            headerBlock.lastSceneY = centroid.scenePosition.y
                            headerBlock.lastTimeMs = Date.now()
                            headerBlock.trackedVelocityY = 0
                        } else {
                            // Prefer tracked velocity; fall back to DragHandler velocity.
                            const vy = Math.abs(headerBlock.trackedVelocityY) > 10
                                ? headerBlock.trackedVelocityY
                                : centroid.velocity.y
                            let next = sheet.sheetState
                            if (vy < -1300) {
                                next = "full"
                            } else if (vy < -400) {
                                next = sheet.sheetState === "collapsed" ? "half" : "full"
                            } else if (vy > 1300) {
                                next = "collapsed"
                            } else if (vy > 400) {
                                next = sheet.sheetState === "full" ? "half" : "collapsed"
                            } else {
                                const h = sheet.visualHeight
                                const dCol = Math.abs(h - sheet.collapsedHeight)
                                const dHalf = Math.abs(h - sheet.halfHeight)
                                const dFull = Math.abs(h - sheet.fullHeight)
                                if (dCol <= dHalf && dCol <= dFull)
                                    next = "collapsed"
                                else if (dHalf <= dFull)
                                    next = "half"
                                else
                                    next = "full"
                            }
                            sheet.snapTo(next, true)
                            sheet.stateChangedByUser(next)
                        }
                    }
                    onCentroidChanged: {
                        if (!active)
                            return
                        const now = Date.now()
                        const curY = centroid.scenePosition.y
                        const dt = now - headerBlock.lastTimeMs
                        if (dt > 0 && dt < 120) {
                            const instV = ((curY - headerBlock.lastSceneY) / dt) * 1000
                            headerBlock.trackedVelocityY = headerBlock.trackedVelocityY * 0.35 + instV * 0.65
                        }
                        headerBlock.lastSceneY = curY
                        headerBlock.lastTimeMs = now

                        const deltaY = curY - centroid.scenePressPosition.y
                        const raw = headerBlock.dragStartHeight - deltaY
                        sheet.visualHeight = Math.max(sheet.collapsedHeight, Math.min(sheet.fullHeight, raw))
                    }
                }

                ColumnLayout {
                    id: headerCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 0

                    // Visual drag handle pill with generous tap area
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22

                        Rectangle {
                            anchors.centerIn: parent
                            width: 36
                            height: 4
                            radius: 2
                            color: sheet.isDragging
                                ? Theme.accentCool
                                : Theme.withAlpha(Theme.textSecondary, 0.55)
                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.motionStateMs
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.motionStateCurve
                                }
                            }
                        }

                        TapHandler {
                            onTapped: {
                                const next = sheet.sheetState === "collapsed"
                                    ? "half"
                                    : (sheet.sheetState === "half" ? "full" : "half")
                                sheet.snapTo(next, true)
                                sheet.stateChangedByUser(next)
                            }
                        }
                    }

                    // Header content block (matches desktop spacing tokens)
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.space4
                        Layout.rightMargin: Theme.space4
                        Layout.bottomMargin: Theme.space2
                        spacing: Theme.space2

                        // Title row
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.max(Theme.lineTitle, Theme.hitTarget)
                            spacing: Theme.space2

                            Rectangle {
                                Layout.preferredWidth: 10
                                Layout.preferredHeight: 10
                                radius: 5
                                color: sheet.alertCount > 0 ? Theme.accentAlarm : Theme.accentSafe
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "SmartHome 驾驶舱"
                                font.pixelSize: Theme.fontTitle
                                lineHeight: Theme.lineTitle
                                lineHeightMode: Text.FixedHeight
                                Layout.preferredHeight: Theme.lineTitle
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                font.weight: Font.Medium
                                color: Theme.textPrimary
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }

                            CockpitButton {
                                id: muteButton
                                variant: "ghost"
                                iconPath: sheet.soundManager && sheet.soundManager.muted
                                    ? Icons.volumeOff : Icons.volumeOn
                                accentColor: sheet.soundManager && sheet.soundManager.muted
                                    ? Theme.accentAlarm : Theme.accentCool
                                textColor: sheet.soundManager && sheet.soundManager.muted
                                    ? Theme.alarmText : Theme.textSecondary
                                enabled: sheet.soundManager !== null
                                onClicked: {
                                    if (!sheet.soundManager)
                                        return
                                    const nextMuted = !sheet.soundManager.muted
                                    sheet.soundManager.setMuted(nextMuted)
                                    if (!nextMuted)
                                        sheet.soundManager.play(SoundManager.Click)
                                }
                            }
                        }

                        // KPI summary strip (exact desktop cards & tokens)
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.space2

                            // Active devices
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 60
                                radius: Theme.radiusControl
                                color: Theme.cardBg
                                border.width: 1
                                border.color: sheet.activeDeviceCount > 0
                                    ? Theme.withAlpha(Theme.accentLight, 0.35)
                                    : Theme.borderSubtle

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Theme.space2
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        text: sheet.animatedActiveCount + " / " + sheet.totalDeviceCount
                                        font.pixelSize: Theme.fontMetric
                                        lineHeight: Theme.lineMetric
                                        lineHeightMode: Text.FixedHeight
                                        Layout.preferredHeight: Theme.lineMetric
                                        verticalAlignment: Text.AlignVCenter
                                        font.features: ({ "tnum": 1 })
                                        font.weight: Font.Bold
                                        color: sheet.activeDeviceCount > 0
                                            ? Theme.accentLight : Theme.textPrimary
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "开启中"
                                        font.pixelSize: Theme.fontCaption
                                        lineHeight: Theme.lineCaption
                                        lineHeightMode: Text.FixedHeight
                                        Layout.preferredHeight: 16
                                        verticalAlignment: Text.AlignVCenter
                                        font.features: ({ "tnum": 1 })
                                        color: Theme.textSecondary
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                }
                            }

                            // Indoor temperature
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 60
                                radius: Theme.radiusControl
                                color: Theme.cardBg
                                border.width: 1
                                border.color: Theme.borderSubtle

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Theme.space2
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        text: sheet.primaryTemperatureText
                                        font.pixelSize: Theme.fontMetric
                                        lineHeight: Theme.lineMetric
                                        lineHeightMode: Text.FixedHeight
                                        Layout.preferredHeight: Theme.lineMetric
                                        verticalAlignment: Text.AlignVCenter
                                        font.features: ({ "tnum": 1 })
                                        font.weight: Font.Bold
                                        color: Theme.accentCool
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: sheet.primaryTemperatureLabel
                                        font.pixelSize: Theme.fontCaption
                                        lineHeight: Theme.lineCaption
                                        lineHeightMode: Text.FixedHeight
                                        Layout.preferredHeight: 16
                                        verticalAlignment: Text.AlignVCenter
                                        font.features: ({ "tnum": 1 })
                                        color: Theme.textSecondary
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                }
                            }

                            // Security / offline alert
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 60
                                radius: Theme.radiusControl
                                color: sheet.alertCount > 0 ? Theme.tintAlarm : Theme.cardBg
                                border.width: 1
                                border.color: sheet.alertCount > 0
                                    ? Theme.withAlpha(Theme.accentAlarm, 0.5)
                                    : Theme.borderSubtle

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Theme.space2
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        text: sheet.primaryAlertText
                                        font.pixelSize: Theme.fontMetric
                                        lineHeight: Theme.lineMetric
                                        lineHeightMode: Text.FixedHeight
                                        Layout.preferredHeight: Theme.lineMetric
                                        verticalAlignment: Text.AlignVCenter
                                        font.features: ({ "tnum": 1 })
                                        font.weight: Font.Bold
                                        color: sheet.alertCount > 0
                                            ? Theme.alarmText : Theme.accentSafe
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: sheet.alertCount > 0
                                            ? (sheet.alertCount + " 项告警") : "安防状态"
                                        font.pixelSize: Theme.fontCaption
                                        lineHeight: Theme.lineCaption
                                        lineHeightMode: Text.FixedHeight
                                        Layout.preferredHeight: 16
                                        verticalAlignment: Text.AlignVCenter
                                        font.features: ({ "tnum": 1 })
                                        color: Theme.textSecondary
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                }
                            }
                        }

                        // Scene shortcuts (visible in collapsed state and on 设备 tab)
                        Flickable {
                            id: sceneChipsFlick
                            visible: sheet.showRoomAndScenes || sheet.sheetState === "collapsed"
                            Layout.fillWidth: true
                            Layout.preferredHeight: Theme.hitTarget
                            contentWidth: sceneChipRow.implicitWidth
                            contentHeight: Theme.hitTarget
                            clip: true
                            flickableDirection: Flickable.HorizontalFlick
                            boundsBehavior: Flickable.DragOverBounds

                            Row {
                                id: sceneChipRow
                                spacing: Theme.space2
                                height: Theme.hitTarget

                                Repeater {
                                    model: sheet.scenes
                                    delegate: CockpitButton {
                                        id: sceneChip
                                        required property var modelData
                                        variant: "secondary"
                                        iconPath: Icons.forSceneName(String(modelData.name))
                                        text: String(modelData.name)
                                        enabled: Boolean(modelData.enabled)
                                        onClicked: sheet.sceneTriggered(String(sceneChip.modelData.name))
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── Single Room Filter Row (visible when expanded on 设备 tab) ───
            Item {
                id: roomRowHost
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? Theme.hitTarget + Theme.space2 : 0
                visible: sheet.showRoomAndScenes && roomRowHost.children.length > 0
            }

            // Hairline divider above tab body
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
                visible: sheet.visualHeight > sheet.collapsedHeight + 4
            }

            // ── Tab Content Area (scrolls inside half/full) ──────────────────
            Item {
                id: bodyHost
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                opacity: sheet.visualHeight > sheet.collapsedHeight + 12 ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity {
                    NumberAnimation { duration: Theme.motionStateMs }
                }
            }

            // ── Toast / Undo Slot ────────────────────────────────────────────
            Item {
                id: toastHost
                Layout.fillWidth: true
                Layout.preferredHeight: visible && children.length > 0
                    ? Math.max(0, children[0].implicitHeight) : 0
                visible: children.length > 0 && sheet.visualHeight > sheet.collapsedHeight + 4
            }

            // ── Quick Actions Slot ───────────────────────────────────────────
            Item {
                id: quickActionsHost
                Layout.fillWidth: true
                Layout.preferredHeight: visible && children.length > 0
                    ? Math.max(0, children[0].implicitHeight) : 0
                visible: children.length > 0 && sheet.visualHeight > sheet.collapsedHeight + 4
            }
        }
    }
}
