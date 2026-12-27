import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

// Plain Windows 11-style caption button: a compact 10 px glyph on an
// unframed hit area. The glyph uses the shared 24-unit icon coordinate space.
Button {
    id: control
    property string iconPath: ""
    property string tooltipText: ""
    property bool danger: false
    property bool forcedHover: false
    property color glyphColor: Theme.textPrimary
    property bool tipReady: false
    readonly property bool activeHover: hovered || forcedHover
    readonly property color activeGlyph: danger && activeHover
        ? Theme.textPrimary : glyphColor

    implicitWidth: Theme.windowControlWidth
    implicitHeight: Theme.windowControlHeight
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    Accessible.name: tooltipText

    Timer {
        id: tooltipDelay
        interval: 500
        running: control.activeHover && control.tooltipText !== "" && !control.tipReady
        onTriggered: if (control.activeHover) control.tipReady = true
    }

    onActiveHoverChanged: if (!activeHover) tipReady = false
    onTooltipTextChanged: tipReady = false

    ToolTip {
        id: windowTip
        visible: control.activeHover && control.tipReady && control.tooltipText !== ""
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

    HoverHandler {
        cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    // Button lays its contentItem out from the top-left content corner, so
    // center the glyph inside a wrapper that fills the new compact hit area.
    contentItem: Item {
        id: glyphSlot

        SvgIcon {
            anchors.centerIn: parent
            pathData: control.iconPath
            size: Theme.windowGlyphSize
            color: control.activeGlyph
        }
    }

    background: Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: 4
        color: control.activeHover || control.down
            ? (control.danger ? Theme.windowCloseHover
                : Theme.withAlpha(control.glyphColor,
                    control.down ? Theme.statePressedOpacity : Theme.stateHoverOpacity))
            : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
    }
}
