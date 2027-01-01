pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

// Mobile-only ScrollView used by every form page. It keeps the desktop page
// structure intact while scrolling the focused text field into view whenever
// the on-screen keyboard shrinks the sheet viewport.
ScrollView {
    id: root

    function isDescendant(item, ancestor) {
        let current = item
        while (current) {
            if (current === ancestor)
                return true
            current = current.parent
        }
        return false
    }

    function ensureItemVisible(item, margin) {
        if (!item || !root.contentItem)
            return
        const flick = root.contentItem
        const content = flick.contentItem
        if (!content || !isDescendant(item, content))
            return
        const pad = margin !== undefined ? margin : Theme.space3
        const pos = item.mapToItem(content, 0, 0)
        const top = pos.y
        const bottom = top + Math.max(item.height, item.implicitHeight)
        const viewTop = flick.contentY
        const viewHeight = flick.height
        if (viewHeight <= 0)
            return
        let targetY = viewTop
        if (top < viewTop + pad)
            targetY = top - pad
        else if (bottom > viewTop + viewHeight - pad)
            targetY = bottom + pad - viewHeight
        const maxY = Math.max(0, flick.contentHeight - viewHeight)
        targetY = Math.max(0, Math.min(maxY, targetY))
        if (Math.abs(targetY - flick.contentY) > 0.5)
            flick.contentY = targetY
    }

    function scrollToItemTop(item, margin) {
        if (!item || !root.contentItem)
            return
        const flick = root.contentItem
        const content = flick.contentItem
        if (!content || !isDescendant(item, content))
            return
        const pad = margin !== undefined ? margin : Theme.space3
        const maxY = Math.max(0, flick.contentHeight - flick.height)
        const targetY = Math.max(0, Math.min(maxY, item.mapToItem(content, 0, 0).y - pad))
        flick.contentY = targetY
    }

    function ensureFocusedVisible() {
        const win = root.Window.window
        if (!win || !win.activeFocusItem)
            return
        root.ensureItemVisible(win.activeFocusItem, Theme.space2)
    }

    function scheduleEnsure() {
        ensureTimer.restart()
        settleTimer.restart()
    }

    Timer {
        id: ensureTimer
        interval: 0
        repeat: false
        onTriggered: root.ensureFocusedVisible()
    }

    // Layout and the Android IME inset can settle across several frames; a
    // short follow-up pass keeps the focused field visible after that work.
    Timer {
        id: settleTimer
        interval: 180
        repeat: false
        onTriggered: root.ensureFocusedVisible()
    }

    onHeightChanged: root.scheduleEnsure()
    onWidthChanged: root.scheduleEnsure()
    Component.onCompleted: root.scheduleEnsure()

    Connections {
        target: Qt.inputMethod
        function onVisibleChanged() {
            root.scheduleEnsure()
        }
        function onKeyboardRectangleChanged() {
            root.scheduleEnsure()
        }
    }

    Connections {
        target: root.Window.window
        function onActiveFocusItemChanged() {
            root.scheduleEnsure()
        }
    }
}
