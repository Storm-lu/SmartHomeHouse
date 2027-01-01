import QtQuick
import QtQuick.Effects
import SmartHomeHouse

// Crisp, colour-tinted Material Symbols Rounded icon from a bundled local SVG.
// Always renders inside a fixed integer square box with the glyph centered on
// both axes and rasterized for the active display scaling factor.
// Outlined face is the default; selected states switch to the filled face.
Item {
    id: icon
    property string pathData: ""
    property color color: Theme.textPrimary
    property bool filled: false
    property real size: Theme.iconMd

    readonly property int boxSize: Math.max(1, Math.round(size))
    readonly property real dpr: Math.max(1, (Screen.devicePixelRatio || 1))
    readonly property int rasterSize: Math.max(16, Math.ceil(boxSize * dpr))

    implicitWidth: boxSize
    implicitHeight: boxSize
    width: boxSize
    height: boxSize

    Image {
        id: glyph
        width: icon.boxSize
        height: icon.boxSize
        anchors.centerIn: parent
        visible: false
        layer.enabled: true
        sourceSize: Qt.size(icon.rasterSize, icon.rasterSize)
        source: icon.pathData === "" ? ""
            : "qrc:/icons/material/" + icon.pathData + (icon.filled ? "_fill1" : "") + ".svg"
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignHCenter
        verticalAlignment: Image.AlignVCenter
        smooth: true
        // Android OpenGL ES rejects glGenerateMipmap on the layered SVG texture
        // (GL_INVALID_OPERATION 0x502), leaving icons blank. Source size already
        // matches device pixels, so mipmaps are not needed on Android.
        mipmap: Qt.platform.os !== "android"
    }

    MultiEffect {
        width: icon.boxSize
        height: icon.boxSize
        anchors.centerIn: parent
        visible: glyph.status === Image.Ready
        source: glyph
        colorization: 1.0
        colorizationColor: icon.color
    }
}
