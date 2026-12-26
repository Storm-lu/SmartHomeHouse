import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
import SmartHomeHouse

// Plain Windows-style caption button: a thin glyph on an unframed hit area.
Button {
    id: control
    property string iconPath: ""
    property string tooltipText: ""
    property bool danger: false
    property bool forcedHover: false
    property color glyphColor: Theme.textPrimary
    readonly property bool activeHover: hovered || forcedHover
    readonly property color activeGlyph: danger && activeHover
        ? Theme.textPrimary : glyphColor

    implicitWidth: Theme.windowControlWidth
    implicitHeight: Theme.windowControlHeight
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    Accessible.name: tooltipText

    ToolTip.visible: activeHover && tooltipText !== ""
    ToolTip.delay: 380
    ToolTip.text: tooltipText

    contentItem: Shape {
        id: glyph
        anchors.centerIn: parent
        width: 14
        height: 14
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            xScale: glyph.width / 24
            yScale: glyph.height / 24
        }

        ShapePath {
            strokeColor: control.activeGlyph
            strokeWidth: 1.75
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.MiterJoin
            PathSvg { path: control.iconPath }
        }
    }

    background: Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: 4
        color: control.activeHover || control.down
            ? (control.danger ? Theme.windowCloseHover
                : Theme.withAlpha(control.glyphColor, control.down ? 0.20 : 0.12))
            : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }
}
