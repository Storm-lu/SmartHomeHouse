import QtQuick
import QtQuick.Effects
import SmartHomeHouse

// One reusable frosted-glass material for the app chrome.
//
// The backdrop is a shader-effect snapshot of only the scenic layer, limited
// to the glass rectangle and downscaled before MultiEffect blurs it. No
// full-resolution second render of the 3D scene is made for the chrome.
Item {
    id: root

    property Item backdropSource: Theme.glassBackdropSource
    property real cornerRadius: Theme.glassRadius
    property real tintOpacity: Theme.glassFillOpacity
    property color tintColor: Theme.glassTint
    property color borderColor: Theme.glassBorder
    property color highlightColor: Theme.glassHighlight
    property bool highlightEnabled: true
    property color shadowColor: Theme.glassShadow
    property real blurAmount: Theme.glassBlur
    property int blurRadius: Theme.glassBlurMax
    property real downsample: Theme.glassDownsample
    property real shadowBlur: Theme.glassShadowBlur
    property real shadowOpacity: Theme.glassShadowOpacity
    property bool shadowEnabled: true

    readonly property bool backdropReady: visible && backdropSource !== null && width > 1 && height > 1

    function syncBackdrop() {
        if (!root.backdropSource) {
            snapshot.sourceRect = Qt.rect(0, 0, 0, 0)
            return
        }
        const p = root.mapToItem(root.backdropSource, 0, 0)
        if (!isFinite(p.x) || !isFinite(p.y))
            return
        const r = Qt.rect(p.x, p.y, root.width, root.height)
        if (snapshot.sourceRect.x !== r.x || snapshot.sourceRect.y !== r.y
                || snapshot.sourceRect.width !== r.width || snapshot.sourceRect.height !== r.height)
            snapshot.sourceRect = r
    }

    onBackdropSourceChanged: syncBackdrop()
    onXChanged: syncBackdrop()
    onYChanged: syncBackdrop()
    onWidthChanged: syncBackdrop()
    onHeightChanged: syncBackdrop()
    onVisibleChanged: if (visible) syncBackdrop()
    Component.onCompleted: syncBackdrop()

    // Anchored panes move with their parents (for example while the drawer
    // slides in), and that does not change this item's own x/y. Keep the
    // capture window aligned while the pane is visible.
    Timer {
        interval: 16
        repeat: true
        running: root.backdropReady
        onTriggered: root.syncBackdrop()
    }

    // Soft elevation behind the frosted pane.
    RectangularShadow {
        visible: root.shadowEnabled && root.backdropReady
        anchors.fill: parent
        radius: root.cornerRadius
        offset: Qt.vector2d(0, 5)
        blur: root.shadowBlur
        color: root.shadowColor
        opacity: root.shadowOpacity
    }

    // Only the portion of the scenic layer directly behind this pane, at 1/4
    // linear resolution. ShaderEffectSource captures just sourceRect.
    ShaderEffectSource {
        id: snapshot
        sourceItem: root.backdropSource
        live: root.backdropReady
        recursive: false
        hideSource: false
        smooth: true
        visible: false
        textureSize: Qt.size(
            Math.max(1, Math.ceil(root.width / Math.max(1, root.downsample))),
            Math.max(1, Math.ceil(root.height / Math.max(1, root.downsample))))
    }

    Rectangle {
        id: maskShape
        anchors.fill: parent
        radius: root.cornerRadius
        color: "black"
        antialiasing: true
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: root.backdropReady
        source: snapshot
        autoPaddingEnabled: false
        blurEnabled: true
        blur: root.blurAmount
        blurMax: root.blurRadius
        maskEnabled: true
        maskSource: maskShape
        maskThresholdMin: 0.5
        maskThresholdMax: 0.5
        maskSpreadAtMin: 0.16
        maskSpreadAtMax: 0.16
    }

    // Tint over the blurred live backdrop. Slightly brighter at the top, with
    // a 1 px light border and a crisp specular top edge.
    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        antialiasing: true
        border.width: 1
        border.color: root.borderColor
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.withAlpha(root.tintColor, Math.min(1.0, root.tintOpacity + 0.07)) }
            GradientStop { position: 0.24; color: Theme.withAlpha(root.tintColor, root.tintOpacity) }
            GradientStop { position: 1.0; color: Theme.withAlpha(root.tintColor, Math.min(1.0, root.tintOpacity + 0.035)) }
        }
    }

    Rectangle {
        visible: root.highlightEnabled && root.highlightColor.a > 0 && root.width > 8
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Math.min(root.cornerRadius, root.width * 0.24)
        anchors.rightMargin: anchors.leftMargin
        height: 1
        color: root.highlightColor
    }
}
