pragma ComponentBehavior: Bound

import QtQuick
import SmartHomeHouse
import "../components/common"

// Single horizontal scrolling room filter row shared by the sheet and the 3D/2D
// house view. Built from homeBackend.rooms so runtime-added rooms appear here too.
Flickable {
    id: roomFlick

    property var rooms: []
    property string currentRoom: ""
    property SoundManager soundManager: null

    signal roomSelected(string roomName)

    implicitHeight: Theme.hitTarget
    contentWidth: roomRow.implicitWidth + Theme.space4 * 2
    contentHeight: Theme.hitTarget
    clip: true
    flickableDirection: Flickable.HorizontalFlick
    boundsBehavior: Flickable.DragOverBounds

    function scrollActiveIntoView() {
        if (width <= 0)
            return
        if (currentRoom === "") {
            contentX = 0
            return
        }
        for (let i = 0; i < roomRepeater.count; ++i) {
            const item = roomRepeater.itemAt(i)
            if (item && item.roomName === currentRoom) {
                const itemLeft = item.x + Theme.space4
                const itemRight = itemLeft + item.width
                if (itemLeft < contentX + Theme.space4) {
                    contentX = Math.max(0, itemLeft - Theme.space4)
                } else if (itemRight > contentX + width - Theme.space4) {
                    contentX = Math.min(Math.max(0, contentWidth - width), itemRight - width + Theme.space4)
                }
                return
            }
        }
    }

    onCurrentRoomChanged: Qt.callLater(scrollActiveIntoView)
    onRoomsChanged: Qt.callLater(scrollActiveIntoView)

    Row {
        id: roomRow
        x: Theme.space4
        height: Theme.hitTarget
        spacing: Theme.space2

        CockpitButton {
            variant: "chip"
            text: "全屋"
            active: roomFlick.currentRoom === ""
            accentColor: Theme.accentCool
            onClicked: {
                if (roomFlick.soundManager)
                    roomFlick.soundManager.play(SoundManager.TabSwitch)
                roomFlick.roomSelected("")
            }
        }

        Repeater {
            id: roomRepeater
            model: roomFlick.rooms
            delegate: CockpitButton {
                id: rChip
                required property var modelData
                readonly property string roomName: String(modelData.name)
                readonly property int litCount: modelData.devices
                    ? modelData.devices.filter(d => d.on).length
                    : 0

                variant: "chip"
                text: roomName + (litCount > 0 ? " · " + litCount : "")
                active: roomFlick.currentRoom === roomName
                accentColor: Theme.accentCool
                onClicked: {
                    if (roomFlick.soundManager)
                        roomFlick.soundManager.play(SoundManager.TabSwitch)
                    roomFlick.roomSelected(rChip.roomName)
                }
            }
        }
    }
}
