import QtQuick
import QtQuick.Effects
import SmartHomeHouse

// Crisp, colour-tinted Material Symbols Rounded icon from a bundled local SVG.
// The outlined face is the default; selected states switch to the filled face.
Item {
    id: icon
    property string pathData: ""
    property color color: Theme.textPrimary
    property bool filled: false
    property real size: 20

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Image {
        id: glyph
        anchors.fill: parent
        visible: false
        layer.enabled: true
        sourceSize: Qt.size(Math.max(24, Math.ceil(icon.width * 2)),
                            Math.max(24, Math.ceil(icon.height * 2)))
        source: icon.pathData === "" ? ""
            : "qrc:/icons/material/" + icon.pathData + (icon.filled ? "_fill1" : "") + ".svg"
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: glyph.status === Image.Ready
        source: glyph
        colorization: 1.0
        colorizationColor: icon.color
    }
}
