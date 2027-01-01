pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "common"

// Bottom quick-action strip ported from ControlPanel.qml:
// current room light toggle, 全屋开, 全屋关 (with 5-second undo).
RowLayout {
    id: bar

    property bool hasCurrentRoom: false
    property string currentRoom: ""

    signal toggleRoomLightRequested()
    signal allPowerRequested(bool on)

    spacing: Theme.space2
    implicitHeight: Theme.hitTarget

    CockpitButton {
        Layout.fillWidth: true
        enabled: bar.hasCurrentRoom
        variant: "outlined"
        iconPath: Icons.light
        text: bar.hasCurrentRoom ? (bar.currentRoom + " 灯") : "未选房间"
        onClicked: bar.toggleRoomLightRequested()
    }

    CockpitButton {
        variant: "tonal"
        iconPath: Icons.power
        text: "全屋开"
        onClicked: bar.allPowerRequested(true)
    }

    CockpitButton {
        variant: "outlined"
        iconPath: Icons.power
        text: "全屋关"
        onClicked: bar.allPowerRequested(false)
    }
}
