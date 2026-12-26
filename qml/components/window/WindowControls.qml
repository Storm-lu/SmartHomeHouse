// qmllint disable unqualified
// windowChromeBridge is a context property exposed by StartupFlow.
import QtQuick
import SmartHomeHouse

// Minimise / maximise-or-restore / close, inset from the top-right corner.
Item {
    id: root
    property Window window: null
    readonly property bool maximized: window !== null
        && (window.visibility === Window.Maximized || window.visibility === Window.FullScreen)
    property int pointerButton: -1

    implicitWidth: Theme.windowControlsWidth
    implicitHeight: Theme.windowControlHeight

    GlassSurface {
        anchors.fill: parent
        cornerRadius: Theme.radiusControl
        tintOpacity: 0.68
        shadowBlur: 16
        shadowOpacity: 0.24
    }

    Row {
        anchors.fill: parent

        WindowButton {
            iconPath: Icons.minus
            tooltipText: "最小化"
            forcedHover: root.pointerButton === 0
            onClicked: if (root.window) root.window.showMinimized()
        }
        WindowButton {
            iconPath: root.maximized ? Icons.windowRestore : Icons.windowMaximize
            tooltipText: root.maximized ? "还原" : "最大化"
            forcedHover: root.pointerButton === 1
            onClicked: {
                if (!root.window)
                    return
                if (root.maximized)
                    root.window.showNormal()
                else
                    root.window.showMaximized()
            }
        }
        WindowButton {
            danger: true
            iconPath: Icons.close
            tooltipText: "关闭"
            forcedHover: root.pointerButton === 2
            onClicked: if (root.window) root.window.close()
        }
    }

    // A popup layer takes over hover delivery while the drawer is open. Poll
    // the actual cursor through the native bridge so the caption buttons get
    // the same hover feedback over the drawer as they do over the main view.
    Timer {
        interval: 40
        repeat: true
        running: root.window !== null && root.window.visible
        onTriggered: root.pointerButton = (typeof windowChromeBridge !== "undefined" && windowChromeBridge)
            ? windowChromeBridge.captionButtonAt(root, 3) : -1
    }
}
