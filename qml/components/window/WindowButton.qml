import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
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

    // Button lays its contentItem out from the top-left content corner, so
    // center the glyph inside a wrapper that fills the new compact hit area.
    contentItem: Item {
        id: glyphSlot

        Shape {
            id: glyph
            anchors.centerIn: parent
            width: Theme.windowGlyphSize
            height: Theme.windowGlyphSize
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer
            transform: Scale {
                // Scale the 24-unit icon path to the native Windows caption size.
                xScale: Theme.windowGlyphSize / 24
                yScale: Theme.windowGlyphSize / 24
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
