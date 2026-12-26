// qmllint disable unqualified
// windowChromeBridge is a context property exposed by StartupFlow.
import QtQuick
import SmartHomeHouse

// Caption buttons and eight resize grips drawn in the window's overlay layer.
// Being in Overlay.overlay keeps them above the control drawer, dialogs, and
// the house editor, so window management never gets covered by app content.
Item {
    id: root
    property Window window: null
    readonly property bool resizeEnabled: window !== null
        && window.visibility !== Window.Maximized && window.visibility !== Window.FullScreen
    property int resizeEdges: 0
    property color glyphColor: Theme.textPrimary

    width: window ? window.width : 0
    height: window ? window.height : 0

    Component.onCompleted: {
        if (window !== null)
            windowChromeBridge.enableCaptionCommands(window)
    }

    function beginResize(edges) {
        if (root.window !== null && root.resizeEnabled) {
            root.resizeEdges = edges
            root.window.startSystemResize(edges)
            resizeFallback.restart()
        }
    }

    Timer {
        id: resizeFallback
        interval: 120
        repeat: false
        onTriggered: {
            if (root.window !== null && root.resizeEnabled)
                windowChromeBridge.beginResizeFallback(root.window, root.resizeEdges)
        }
    }

    // Edges (between the corner grips).
    MouseArea {
        x: Theme.windowResizeCorner
        y: 0
        width: root.width - Theme.windowResizeCorner * 2
        height: Theme.windowResizeEdge
        enabled: root.resizeEnabled
        cursorShape: Qt.SizeVerCursor
        onPressed: root.beginResize(Qt.TopEdge)
    }
    MouseArea {
        x: Theme.windowResizeCorner
        y: root.height - Theme.windowResizeEdge
        width: root.width - Theme.windowResizeCorner * 2
        height: Theme.windowResizeEdge
        enabled: root.resizeEnabled
        cursorShape: Qt.SizeVerCursor
        onPressed: root.beginResize(Qt.BottomEdge)
    }
    MouseArea {
        x: 0
        y: Theme.windowResizeCorner
        width: Theme.windowResizeEdge
        height: root.height - Theme.windowResizeCorner * 2
        enabled: root.resizeEnabled
        cursorShape: Qt.SizeHorCursor
        onPressed: root.beginResize(Qt.LeftEdge)
    }
    MouseArea {
        x: root.width - Theme.windowResizeEdge
        y: Theme.windowResizeCorner
        width: Theme.windowResizeEdge
        height: root.height - Theme.windowResizeCorner * 2
        enabled: root.resizeEnabled
        cursorShape: Qt.SizeHorCursor
        onPressed: root.beginResize(Qt.RightEdge)
    }

    // Corner grips (12 px).
    MouseArea {
        x: 0
        y: 0
        width: Theme.windowResizeCorner
        height: Theme.windowResizeCorner
        enabled: root.resizeEnabled
        cursorShape: Qt.SizeFDiagCursor
        onPressed: root.beginResize(Qt.TopEdge | Qt.LeftEdge)
    }
    MouseArea {
        x: root.width - Theme.windowResizeCorner
        y: 0
        width: Theme.windowResizeCorner
        height: Theme.windowResizeCorner
        enabled: root.resizeEnabled
        cursorShape: Qt.SizeBDiagCursor
        onPressed: root.beginResize(Qt.TopEdge | Qt.RightEdge)
    }
    MouseArea {
        x: 0
        y: root.height - Theme.windowResizeCorner
        width: Theme.windowResizeCorner
        height: Theme.windowResizeCorner
        enabled: root.resizeEnabled
        cursorShape: Qt.SizeBDiagCursor
        onPressed: root.beginResize(Qt.BottomEdge | Qt.LeftEdge)
    }
    MouseArea {
        x: root.width - Theme.windowResizeCorner
        y: root.height - Theme.windowResizeCorner
        width: Theme.windowResizeCorner
        height: Theme.windowResizeCorner
        enabled: root.resizeEnabled
        cursorShape: Qt.SizeFDiagCursor
        onPressed: root.beginResize(Qt.BottomEdge | Qt.RightEdge)
    }

    WindowControls {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: Theme.windowControlsMargin
        anchors.rightMargin: Theme.windowControlsMargin
        window: root.window
        glyphColor: root.glyphColor
    }

}
