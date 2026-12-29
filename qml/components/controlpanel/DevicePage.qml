pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import SmartHomeHouse
import "../common"
import "../devices"

ScrollView {
    id: page
    property var backend: null
    property SoundManager soundManager: null
    property string selectedRoom: ""
    property bool addFormExpanded: false
    property string expandedDeviceId: ""

    readonly property var allDevices: backend ? backend.devices : []
    readonly property var roomNames: backend ? backend.rooms.map(r => r.name) : []

    function roomSensorReading(roomName) {
        const sensor = allDevices.find(d => d.room === roomName && d.type === "Sensor")
        if (!sensor || !sensor.props)
            return NaN
        const prop = sensor.props.find(p => p.key === "reading")
        return prop ? Number(prop.value) : NaN
    }
    readonly property var filteredDevices: {
        const q = searchField.text.trim().toLowerCase()
        return allDevices.filter(d => {
            if (selectedRoom !== "" && d.room !== selectedRoom)
                return false
            if (q === "")
                return true
            return d.id.toLowerCase().indexOf(q) >= 0
                || d.name.toLowerCase().indexOf(q) >= 0
                || d.room.toLowerCase().indexOf(q) >= 0
        })
    }

    signal result(string error, string message)
    signal clearRoomFilter()
    signal deviceFocused(string roomName, string deviceId)

    function openDevice(deviceId) {
        expandedDeviceId = deviceId
    }

    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    function finish(error, okSound, okMessage) {
        if (soundManager) {
            if (error)
                soundManager.play(SoundManager.Error)
            else if (okSound !== undefined)
                soundManager.play(okSound)
        }
        page.result(error, okMessage || "")
    }

    function addDeviceFromForm() {
        const error = page.backend.addDevice(
            newRoom.currentText, newType.currentValue, newId.text, newName.text
        )
        if (!error) {
            const createdId = newId.text.trim()
            newId.text = ""
            newName.text = ""
            page.finish("", SoundManager.Success, "已添加设备 " + createdId)
            return
        }
        page.finish(error, SoundManager.Success)
    }

    ColumnLayout {
        width: page.availableWidth
        spacing: Theme.space3

        // Top padding spacer
        Item { Layout.preferredHeight: Theme.space1 }

        // Search row
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            spacing: Theme.space2

            CockpitField {
                id: searchField
                Layout.fillWidth: true
                leadingIcon: Icons.search
                placeholderText: page.selectedRoom !== ""
                    ? ("在「" + page.selectedRoom + "」搜索 ID / 名称...")
                    : "搜索设备 ID / 名称 / 房间..."
            }

            CockpitButton {
                visible: searchField.text !== ""
                variant: "ghost"
                iconPath: Icons.close
                tooltipText: "清空搜索"
                onClicked: {
                    searchField.text = ""
                    if (page.soundManager)
                        page.soundManager.play(SoundManager.Click)
                }
            }
        }

        // Active room filter indicator
        Rectangle {
            visible: page.selectedRoom !== ""
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            implicitHeight: Theme.hitTarget
            radius: Theme.radiusControl
            color: Theme.tintCool
            border.width: 1
            border.color: Theme.withAlpha(Theme.accentCool, 0.4)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space3
                anchors.rightMargin: Theme.space2
                spacing: Theme.space2

                SvgIcon {
                    pathData: Icons.room
                    size: 16
                    color: Theme.accentCool
                }

                Text {
                    Layout.fillWidth: true
                    text: "正在显示「" + page.selectedRoom + "」· " + page.filteredDevices.length + " 台设备"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                CockpitButton {
                    variant: "ghost"
                    text: "看全屋"
                    textColor: Theme.accentCool
                    tooltipText: "取消房间筛选并显示全屋设备"
                    onClicked: {
                        page.clearRoomFilter()
                        if (page.soundManager)
                            page.soundManager.play(SoundManager.Click)
                    }
                }
            }
        }

        // Empty state
        Rectangle {
            visible: page.filteredDevices.length === 0
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            implicitHeight: 160
            radius: Theme.radiusCard
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.borderSubtle

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theme.space2

                SvgIcon {
                    Layout.alignment: Qt.AlignHCenter
                    pathData: Icons.search
                    size: 32
                    color: Theme.textSecondary
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: searchField.text.trim() !== ""
                        ? ("未找到匹配「" + searchField.text.trim() + "」的设备")
                        : (page.allDevices.length === 0 ? "当前房屋暂无设备，可在下方添加" : "当前房间暂无设备")
                    font.pixelSize: Theme.fontBody
                    lineHeight: Theme.lineBody
                    lineHeightMode: Text.FixedHeight
                    Layout.preferredHeight: Theme.lineBody
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.textSecondary
                    textFormat: Text.PlainText
                }

                CockpitButton {
                    visible: searchField.text.trim() !== "" || page.selectedRoom !== ""
                    Layout.alignment: Qt.AlignHCenter
                    text: searchField.text.trim() !== "" ? "清空搜索" : "显示全部设备"
                    onClicked: {
                        searchField.text = ""
                        page.clearRoomFilter()
                        if (page.soundManager)
                            page.soundManager.play(SoundManager.Click)
                    }
                }
            }
        }

        // Specialized visual device cards created via DeviceCardFactory
        Repeater {
            model: page.filteredDevices
            delegate: DeviceCardFactory {
                id: cardLoader
                required property var modelData
                readonly property real sensorVal: page.roomSensorReading(String(modelData.room))

                Layout.fillWidth: true
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space4
                device: modelData
                backend: page.backend
                soundManager: page.soundManager
                expanded: page.expandedDeviceId === String(modelData.id)
                roomTemperature: sensorVal
                hasRoomTemperature: !isNaN(sensorVal)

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

        // Collapsible "Add Device" section (keeps high-frequency controls clean)
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            implicitHeight: addSectionCol.implicitHeight + Theme.space3 * 2
            radius: Theme.radiusCard
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: addSectionCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.space3
                spacing: Theme.space2

                CockpitButton {
                    Layout.fillWidth: true
                    variant: "ghost"
                    iconPath: page.addFormExpanded ? Icons.chevronUp : Icons.plus
                    text: page.addFormExpanded ? "收起添加设备" : "添加新设备"
                    accentColor: Theme.accentLight
                    textColor: Theme.accentLight
                    tooltipText: "展开或收起添加设备表单"
                    onClicked: {
                        page.addFormExpanded = !page.addFormExpanded
                        if (page.soundManager)
                            page.soundManager.play(SoundManager.Click)
                    }
                }

                Item {
                    id: addFormClip
                    Layout.fillWidth: true
                    Layout.preferredHeight: revealHeight
                    clip: true
                    visible: revealHeight > 0.01
                    property real revealHeight: page.addFormExpanded ? addFormWrap.implicitHeight : 0
                    Behavior on revealHeight {
                        NumberAnimation {
                            duration: Theme.motionCardMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStandardCurve
                        }
                    }

                    ColumnLayout {
                        id: addFormWrap
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        spacing: Theme.space2

                    CockpitCombo {
                        id: newRoom
                        Layout.fillWidth: true
                        model: page.roomNames
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    CockpitCombo {
                        id: newType
                        Layout.fillWidth: true
                        textRole: "label"
                        valueRole: "key"
                        model: page.backend ? page.backend.types : []
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    CockpitField {
                        id: newId
                        Layout.fillWidth: true
                        placeholderText: "设备 ID（唯一，例如 L9）"
                    }

                    CockpitField {
                        id: newName
                        Layout.fillWidth: true
                        placeholderText: "设备名称（例如 书房台灯）"
                    }

                    CockpitButton {
                        Layout.fillWidth: true
                        variant: "primary"
                        accentColor: Theme.accentLight
                        iconPath: Icons.plus
                        text: "确认添加设备"
                        tooltipText: "将新设备添加到所选房间"
                        onClicked: page.addDeviceFromForm()
                    }
                    }
                }
            }
        }

        // Bottom spacing
        Item { Layout.preferredHeight: Theme.space2 }
    }
}
