import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

// Material 3 switch with a compact 48x28 footprint inside the same 50x40
// control box as before. Thumb size encodes off/on/pressed (14/20/24 px).
Switch {
    id: control
    property color accentColor: Theme.primary
    property color thumbOnColor: Theme.primaryContent
    property string tooltipText: ""
    property bool tipReady: false

    readonly property color stateColor: control.checked ? control.thumbOnColor : Theme.surfaceVariantContent

    implicitWidth: 50
    implicitHeight: Theme.hitTarget
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    font.pixelSize: Theme.fontBody
    font.features: ({ "tnum": 1 })
    font.weight: Font.Medium

    HoverHandler {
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
        id: switchTip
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

    indicator: Item {
        implicitWidth: 48
        implicitHeight: 28
        anchors.centerIn: parent

        Rectangle {
            id: track
            anchors.fill: parent
            radius: height / 2
            color: {
                if (!control.enabled)
                    return Theme.withAlpha(Theme.surfaceContent, Theme.disabledFillOpacity)
                return control.checked ? control.accentColor : Theme.neutralFill
            }
            border.width: 2
            border.color: {
                if (!control.enabled)
                    return Theme.withAlpha(Theme.surfaceContent, Theme.disabledContentOpacity)
                return control.checked ? control.accentColor : Theme.outline
            }

            Behavior on color { ColorAnimation { duration: Theme.motionSwitchMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
            Behavior on border.color { ColorAnimation { duration: Theme.motionSwitchMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
        }

        // Circular hover / press / keyboard-focus state layer around the thumb.
        Rectangle {
            id: stateLayer
            width: 40
            height: 40
            radius: 20
            color: control.stateColor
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
            x: thumb.x + thumb.width / 2 - width / 2
            y: thumb.y + thumb.height / 2 - height / 2
            antialiasing: true
            Behavior on opacity { NumberAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
        }

        Rectangle {
            id: thumb
            width: control.down ? 24 : (control.checked ? 20 : 14)
            height: width
            radius: width / 2
            y: (28 - height) / 2
            x: control.checked ? 48 - width - 4 : 4
            color: {
                if (!control.enabled)
                    return Theme.withAlpha(Theme.surfaceContent, Theme.disabledContentOpacity)
                return control.checked ? control.thumbOnColor : Theme.outline
            }

            Behavior on width { NumberAnimation { duration: Theme.motionSwitchMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
            Behavior on height { NumberAnimation { duration: Theme.motionSwitchMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
            Behavior on x { NumberAnimation { duration: Theme.motionSwitchMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
            Behavior on color { ColorAnimation { duration: Theme.motionSwitchMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
        }

        // Keyboard-only focus ring: 3px, 2px outside the switch outline.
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

    contentItem: Item {
        implicitWidth: 0
        implicitHeight: 0
    }
}
