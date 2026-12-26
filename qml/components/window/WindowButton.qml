import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

// Compact caption button drawn on the shared frosted glass material.
Button {
    id: control
    property string iconPath: ""
    property string tooltipText: ""
    property bool danger: false
    property bool forcedHover: false
    readonly property bool activeHover: hovered || forcedHover

    implicitWidth: Theme.windowControlWidth
    implicitHeight: Theme.windowControlHeight
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    Accessible.name: tooltipText

    ToolTip.visible: activeHover && tooltipText !== ""
    ToolTip.delay: 380
    ToolTip.text: tooltipText

    contentItem: SvgIcon {
        anchors.centerIn: parent
        pathData: control.iconPath
        size: 15
        strokeWidth: 1.7
        color: control.danger && control.activeHover ? Theme.textOnAccent : Theme.textPrimary
    }

    background: Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: Theme.radiusControl - 4
        color: control.activeHover || control.down
            ? (control.danger ? Theme.accentAlarm : Theme.withAlpha(Theme.accentCool, 0.20))
            : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }
}
