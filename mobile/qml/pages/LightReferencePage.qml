pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "../components/devices"

// Step 2 M3 reference device page: renders ONLY Light cards through the shared
// DeviceCardFactory so Step 3 can copy this exact pattern for the remaining 7 types.
// Preserves expandedDeviceId and scroll offset across backend state rebuilds.
Item {
    id: page

    property var backend: null
    property SoundManager soundManager: null
    property string selectedRoom: ""
    property string expandedDeviceId: ""

    signal result(string error, string message)
    signal deviceFocused(string roomName, string deviceId)

    readonly property var allDevices: backend ? backend.devices : []
    readonly property var lightDevices: allDevices.filter(d => {
        if (String(d.type) !== "Light")
            return false
        if (selectedRoom !== "" && String(d.room) !== selectedRoom)
            return false
        return true
    })

    function openDevice(deviceId) {
        if (!deviceId)
            return
        // Only expand lights in Step 2 M3 reference page.
        const match = allDevices.find(d => String(d.id) === String(deviceId) && String(d.type) === "Light")
        if (match)
            expandedDeviceId = String(match.id)
    }

    function collapseExpanded() {
        if (expandedDeviceId !== "") {
            expandedDeviceId = ""
            return true
        }
        return false
    }

    function hasExpandedCard() {
        return expandedDeviceId !== ""
    }

    Flickable {
        id: listFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: cardColumn.implicitHeight + Theme.space3 * 2
        clip: true
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.DragOverBounds

        Column {
            id: cardColumn
            x: Theme.space4
            y: Theme.space3
            width: Math.max(0, listFlick.width - Theme.space4 * 2)
            spacing: Theme.space3

            // Empty state when the selected room has no Light devices
            Rectangle {
                visible: page.lightDevices.length === 0
                width: cardColumn.width
                implicitHeight: 132
                radius: Theme.radiusCard
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderSubtle

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Theme.space2

                    SvgIcon {
                        Layout.alignment: Qt.AlignHCenter
                        pathData: Icons.light
                        size: Theme.iconXl
                        color: Theme.textSecondary
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: page.selectedRoom !== ""
                            ? ("「" + page.selectedRoom + "」暂无灯光设备")
                            : "当前暂无灯光设备"
                        font.pixelSize: Theme.fontBody
                        lineHeight: Theme.lineBody
                        lineHeightMode: Text.FixedHeight
                        color: Theme.textSecondary
                        textFormat: Text.PlainText
                    }
                }
            }

            Repeater {
                model: page.lightDevices
                delegate: DeviceCardFactory {
                    id: cardLoader
                    required property var modelData

                    width: cardColumn.width
                    device: modelData
                    backend: page.backend
                    soundManager: page.soundManager
                    expanded: page.expandedDeviceId === String(modelData.id)

                    onToggleExpandRequested: (id) => {
                        const willExpand = (page.expandedDeviceId !== id)
                        page.expandedDeviceId = willExpand ? id : ""
                        if (willExpand)
                            page.deviceFocused(String(cardLoader.modelData.room), id)
                        else
                            page.deviceFocused("", "")
                    }
                    onLocateRequested: (roomName, deviceId) => {
                        page.deviceFocused(roomName, deviceId)
                    }
                    onResult: (error, message) => {
                        page.result(error, message)
                    }
                }
            }

            // Hint noting Step 3 will add the remaining 7 device types & form
            Text {
                width: cardColumn.width
                horizontalAlignment: Text.AlignHCenter
                text: "M3 灯光参考卡 · 其余 7 类设备与表单将于第 3 步接入"
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                color: Theme.textSecondary
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }
}
