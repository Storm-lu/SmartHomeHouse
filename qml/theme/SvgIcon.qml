import QtQuick
import QtQuick.Shapes
import SmartHomeHouse

// Crisp GPU-rendered 24x24 vector line icon using QtQuick.Shapes.
// No external SVG files or QtSvg module required.
Item {
    id: icon
    property string pathData: ""
    property color color: Theme.textPrimary
    property real strokeWidth: 1.8
    property real size: 20

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Shape {
        id: shape
        width: 24
        height: 24
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            xScale: icon.width / 24
            yScale: icon.height / 24
        }

        ShapePath {
            strokeColor: icon.color
            strokeWidth: icon.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: icon.pathData
            }
        }
    }
}
