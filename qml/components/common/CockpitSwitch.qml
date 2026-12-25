import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

Switch {
    id: control
    property color accentColor: Theme.accentSafe
    property string tooltipText: ""

    implicitWidth: 50
    implicitHeight: Theme.hitTarget
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus

    ToolTip.visible: hovered && tooltipText !== ""
    ToolTip.delay: 450
    ToolTip.text: tooltipText

    indicator: Item {
        implicitWidth: 48
        implicitHeight: 28
        anchors.centerIn: parent

        Rectangle {
            id: track
            anchors.fill: parent
            radius: height / 2
            color: !control.enabled ? Theme.inactiveBg
                : (control.checked ? control.accentColor : Theme.elevatedBg)
            border.width: control.activeFocus ? 2 : 1
            border.color: control.activeFocus ? Theme.textPrimary
                : (control.checked ? control.accentColor : Theme.borderStrong)

            Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            Behavior on border.color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }

            Rectangle {
                id: thumb
                width: 22
                height: 22
                radius: 11
                y: 3
                x: control.checked ? parent.width - width - 3 : 3
                color: !control.enabled ? Theme.inactive
                    : (control.checked ? Theme.textOnAccent : Theme.textPrimary)

                Behavior on x { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            }
        }
    }

    contentItem: Item {
        implicitWidth: 0
        implicitHeight: 0
    }
}
