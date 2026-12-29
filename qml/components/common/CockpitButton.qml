import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

// Material 3 button: filled, tonal, neutral, outlined, text and chip variants.
// Interaction states use content-colour state layers, a pointer ripple and a
// keyboard-only focus ring. Geometry stays content-driven and 40px high.
Button {
    id: control
    property string iconPath: ""
    // Kept for call-site compatibility. Control colours come from M3 role tokens.
    property color accentColor: Theme.primary
    property color textColor: Theme.surfaceContent
    property string variant: "secondary"   // primary | tonal | secondary | outlined | ghost | danger | chip
    property bool active: false
    property bool glass: false
    property string tooltipText: ""
    property int buttonRadius: height / 2
    property real iconRotation: 0

    property real rippleRadius: 0
    property real rippleOpacity: 0
    property point rippleCenter: Qt.point(width / 2, height / 2)
    property bool tipReady: false

    readonly property bool selected: (variant === "chip" || variant === "ghost") && active
    readonly property real resolvedIconSize: text === "" ? Theme.iconMd : Theme.iconSm
    readonly property color contentColor: {
        if (!enabled)
            return Theme.withAlpha(Theme.surfaceContent, Theme.disabledContentOpacity)
        if (variant === "primary")
            return Theme.primaryContent
        if (variant === "tonal")
            return Theme.secondaryContainerContent
        if (variant === "danger")
            return Theme.alarmText
        if (selected)
            return Theme.secondaryContainerContent
        return Theme.surfaceContent
    }
    readonly property color surfaceColor: {
        if (!enabled)
            return Theme.withAlpha(Theme.surfaceContent, Theme.disabledFillOpacity)
        if (variant === "primary")
            return Theme.primary
        if (variant === "tonal")
            return Theme.secondaryContainer
        if (variant === "secondary")
            return Theme.neutralFill
        if (selected)
            return Theme.secondaryContainer
        return "transparent"
    }
    readonly property color outlineColor: {
        if (!enabled)
            return "transparent"
        if (variant === "outlined")
            return Theme.outline
        if (variant === "chip" && !selected)
            return Theme.outlineSubtle
        if (variant === "danger")
            return Theme.withAlpha(Theme.alarmText, 0.48)
        return "transparent"
    }

    implicitHeight: Theme.hitTarget
    implicitWidth: Math.max(Theme.hitTarget, contentRow.implicitWidth + leftPadding + rightPadding)
    leftPadding: text === "" ? Theme.space2 : (iconPath !== "" ? 11 : 12)
    rightPadding: leftPadding
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text !== "" ? text : tooltipText
    font.pixelSize: Theme.fontBody
    font.features: ({ "tnum": 1 })
    font.weight: Font.Medium
    font.letterSpacing: 0.1

    HoverHandler {
        id: pointer
        cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    Timer {
        id: tooltipDelay
        interval: 500
        running: control.hovered && control.tooltipText !== "" && !control.tipReady
        onTriggered: if (control.hovered) control.tipReady = true
    }

    onHoveredChanged: if (!hovered) tipReady = false
    onTooltipTextChanged: tipReady = false

    ToolTip {
        id: buttonTip
        visible: control.hovered && control.tipReady && control.tooltipText !== ""
        text: control.tooltipText
        background: Rectangle {
            color: Theme.surfaceContent
            radius: Theme.radiusTrack
        }
        contentItem: Text {
            text: control.tooltipText
            color: Theme.tooltipInk
            font.pixelSize: Theme.fontCaption
            font.weight: Font.Medium
            font.features: ({ "tnum": 1 })
        }
    }

    contentItem: Row {
        id: contentRow
        spacing: control.iconPath !== "" && control.text !== "" ? 6 : 0
        anchors.centerIn: parent

        SvgIcon {
            visible: control.iconPath !== ""
            pathData: control.iconPath
            size: control.resolvedIconSize
            filled: control.selected
            rotation: control.iconRotation
            Behavior on rotation { NumberAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
            anchors.verticalCenter: parent.verticalCenter
            color: control.contentColor
            Behavior on color { ColorAnimation { duration: Theme.motionSelectionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
        }

        Text {
            visible: control.text !== ""
            text: control.text
            font: control.font
            lineHeight: Theme.lineBody
            lineHeightMode: Text.FixedHeight
            height: Theme.lineBody
            color: control.contentColor
            Behavior on color { ColorAnimation { duration: Theme.motionSelectionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
        }
    }

    background: Item {
        id: surface

        // Frosted backdrop retained for the two floating panel triggers.
        GlassSurface {
            anchors.fill: parent
            visible: control.glass && control.enabled
            cornerRadius: control.buttonRadius
            tintOpacity: 0.62
            borderColor: control.outlineColor.a > 0 ? control.outlineColor : Theme.outlineSubtle
            highlightEnabled: false
        }

        Rectangle {
            id: surfaceFill
            anchors.fill: parent
            visible: !control.glass || !control.enabled
            radius: control.buttonRadius
            color: control.surfaceColor
            border.width: control.outlineColor.a > 0 ? 1 : 0
            border.color: control.outlineColor
            antialiasing: true

            Behavior on color { ColorAnimation { duration: Theme.motionSelectionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
            Behavior on border.color { ColorAnimation { duration: Theme.motionSelectionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
        }

        // Hover 8 %, keyboard focus 10 %, pressed 10 % state layers.
        Rectangle {
            id: stateLayer
            anchors.fill: parent
            radius: control.buttonRadius
            color: control.contentColor
            antialiasing: true
            opacity: {
                if (!control.enabled)
                    return 0
                if (control.down)
                    return Theme.statePressedOpacity
                if (control.visualFocus)
                    return Theme.stateFocusOpacity
                if (control.hovered)
                    return Theme.stateHoverOpacity
                return 0
            }
            Behavior on opacity { NumberAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
        }

        Canvas {
            id: rippleLayer
            anchors.fill: parent
            visible: control.rippleOpacity > 0.001 && control.rippleRadius > 0
            antialiasing: true
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()

            property real paintedRadius: control.rippleRadius
            property real paintedOpacity: control.rippleOpacity
            property point paintedCenter: control.rippleCenter
            onPaintedRadiusChanged: requestPaint()
            onPaintedOpacityChanged: requestPaint()
            onPaintedCenterChanged: requestPaint()

            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                if (control.rippleRadius <= 0)
                    return
                var w = width
                var h = height
                var r = Math.min(w, h) / 2
                ctx.beginPath()
                ctx.moveTo(r, 0)
                ctx.lineTo(w - r, 0)
                ctx.arc(w - r, r, r, -Math.PI / 2, 0)
                ctx.lineTo(w, h - r)
                ctx.arc(w - r, h - r, r, 0, Math.PI / 2)
                ctx.lineTo(r, h)
                ctx.arc(r, h - r, r, Math.PI / 2, Math.PI)
                ctx.lineTo(0, r)
                ctx.arc(r, r, r, Math.PI, Math.PI * 1.5)
                ctx.closePath()
                ctx.clip()
                ctx.beginPath()
                ctx.arc(control.rippleCenter.x, control.rippleCenter.y, control.rippleRadius, 0, Math.PI * 2)
                var c = control.contentColor
                ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, c.a * control.rippleOpacity * Theme.statePressedOpacity)
                ctx.fill()
            }
        }

        // 3px on-secondary-container ring, 2px outside the button shape.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -5
            visible: control.enabled && control.visualFocus
            color: "transparent"
            radius: Math.min(width, height) / 2
            border.width: 3
            border.color: Theme.secondaryContainerContent
            antialiasing: true
        }
    }

    NumberAnimation {
        id: rippleExpand
        target: control
        property: "rippleRadius"
        duration: Theme.motionReduced ? 100 : 300
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.motionStateCurve
    }

    NumberAnimation {
        id: rippleFade
        target: control
        property: "rippleOpacity"
        duration: Theme.motionExitMs
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.motionStateCurve
        onFinished: {
            control.rippleOpacity = 0
            control.rippleRadius = 0
        }
    }

    onPressedChanged: {
        if (pressed) {
            rippleFade.stop()
            rippleExpand.stop()
            rippleRadius = 0
            rippleOpacity = 1
            var px = Math.max(0, Math.min(width, pointer.point.position.x))
            var py = Math.max(0, Math.min(height, pointer.point.position.y))
            rippleCenter = Qt.point(px, py)
            var dx = Math.max(px, width - px)
            var dy = Math.max(py, height - py)
            rippleExpand.to = Math.sqrt(dx * dx + dy * dy)
            rippleExpand.restart()
        } else if (rippleOpacity > 0) {
            rippleExpand.stop()
            rippleFade.restart()
        }
    }
}
