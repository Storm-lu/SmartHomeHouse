// qmllint disable unqualified
// windowChromeBridge is a context property exposed by StartupFlow.
import QtQuick

// Invisible title-bar drag strip. It sits below the toolbar so the toolbar
// buttons stay clickable; only empty top-strip pixels receive pointer input.
MouseArea {
    id: root
    property Window window: null
    property real lastPressAt: 0
    property real lastPressX: -1000
    property real lastPressY: -1000
    acceptedButtons: Qt.LeftButton
    hoverEnabled: true
    preventStealing: true

    // Give the native move loop a chance to take over. On input paths where
    // Windows ignores SC_DRAGMOVE (e.g. synthetic pointer injection), this
    // quickly falls back to following QCursor so dragging still works.
    Timer {
        id: moveFallback
        interval: 120
        repeat: false
        onTriggered: {
            if (root.window !== null
                    && typeof windowChromeBridge !== "undefined"
                    && windowChromeBridge)
                windowChromeBridge.beginMoveFallback(root.window)
        }
    }

    onPressed: (mouse) => {
        const now = Date.now()
        if (window !== null && now - lastPressAt < 420
                && Math.abs(mouse.x - lastPressX) < 6
                && Math.abs(mouse.y - lastPressY) < 6) {
            lastPressAt = 0
            toggleWindowSize()
            return
        }
        lastPressAt = now
        lastPressX = mouse.x
        lastPressY = mouse.y
        if (window !== null) {
            window.startSystemMove()
            moveFallback.restart()
        }
    }
    function toggleWindowSize() {
        if (window === null)
            return
        if (window.visibility === Window.Maximized || window.visibility === Window.FullScreen)
            window.showNormal()
        else
            window.showMaximized()
    }
}
