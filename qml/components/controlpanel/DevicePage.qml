pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

ScrollView {
    id: page
    property var backend: null
    property SoundManager soundManager: null
    property string selectedRoom: ""
    property bool addFormExpanded: false

    readonly property var allDevices: backend ? backend.devices : []
    readonly property var roomNames: backend ? backend.rooms.map(r => r.name) : []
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
                onClicked: searchField.text = ""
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
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontCaption
                    color: Theme.textPrimary
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                CockpitButton {
                    variant: "ghost"
                    text: "看全屋"
                    textColor: Theme.accentCool
                    tooltipText: "取消房间筛选并显示全屋设备"
                    onClicked: page.clearRoomFilter()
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
                        : "当前房间暂无设备"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    textFormat: Text.PlainText
                }

                CockpitButton {
                    Layout.alignment: Qt.AlignHCenter
                    text: searchField.text.trim() !== "" ? "清空搜索" : "显示全部设备"
                    onClicked: {
                        searchField.text = ""
                        page.clearRoomFilter()
                    }
                }
            }
        }

        // Device cards (M2 will upgrade these to DeviceCardBase + per-type visual cards)
        Repeater {
            model: page.filteredDevices
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property bool isOn: Boolean(modelData.on)
                readonly property bool isOnline: Boolean(modelData.online)
                readonly property color accent: {
                    let mode = ""
                    if (modelData.type === "AirConditioner") {
                        const modeProp = modelData.props.find(p => p.key === "mode")
                        if (modeProp)
                            mode = String(modeProp.value)
                    }
                    return Theme.accentForDeviceType(modelData.type, mode)
                }

                Layout.fillWidth: true
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space4
                implicitHeight: cardContent.implicitHeight + Theme.space4 * 2
                radius: Theme.radiusCard
                color: !isOnline ? Theme.inactiveBg : (isOn ? Theme.elevatedBg : Theme.cardBg)
                border.width: 1
                border.color: !isOnline ? Theme.withAlpha(Theme.accentAlarm, 0.5)
                    : (isOn ? Theme.withAlpha(accent, 0.55) : Theme.borderSubtle)

                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                ColumnLayout {
                    id: cardContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.space4
                    spacing: Theme.space3

                    // Card header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space3

                        Rectangle {
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 40
                            radius: Theme.radiusControl
                            color: !card.isOnline ? Theme.tintAlarm
                                : (card.isOn ? Theme.withAlpha(card.accent, 0.2) : Theme.inputBg)

                            SvgIcon {
                                anchors.centerIn: parent
                                pathData: !card.isOnline ? Icons.wifiOff : Icons.forDeviceType(card.modelData.type)
                                size: 20
                                color: !card.isOnline ? Theme.alarmText
                                    : (card.isOn ? card.accent : Theme.inactive)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: card.modelData.name
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSection
                                font.weight: Font.DemiBold
                                color: card.isOnline ? Theme.textPrimary : Theme.textSecondary
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }

                            Text {
                                Layout.fillWidth: true
                                text: card.modelData.room + " · " + card.modelData.id + " · "
                                    + (!card.isOnline ? "离线" : (card.isOn ? "已开启" : "已关闭"))
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontCaption
                                color: !card.isOnline ? Theme.alarmText
                                    : (card.isOn ? card.accent : Theme.textSecondary)
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                        }

                        CockpitSwitch {
                            checked: card.isOn
                            enabled: card.isOnline
                            accentColor: card.accent
                            tooltipText: card.isOnline
                                ? (card.isOn ? "关闭设备" : "开启设备")
                                : "设备离线，无法操作"
                            onToggled: page.finish(
                                page.backend.setPower(card.modelData.id, checked),
                                checked ? SoundManager.SwitchOn : SoundManager.SwitchOff,
                                card.modelData.name + (checked ? " 已开启" : " 已关闭")
                            )
                        }
                    }

                    // Tunable & read-only properties
                    Repeater {
                        model: card.modelData.props
                        delegate: RowLayout {
                            id: propRow
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Theme.space2

                            Text {
                                text: propRow.modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textSecondary
                                Layout.preferredWidth: 68
                                textFormat: Text.PlainText
                            }

                            CockpitSlider {
                                id: propSlider
                                visible: propRow.modelData.max !== undefined
                                enabled: card.isOnline
                                Layout.fillWidth: true
                                from: propRow.modelData.min || 0
                                to: propRow.modelData.max || 1
                                stepSize: 1
                                accentColor: card.accent
                                useGradientTrack: propRow.modelData.key === "colorTemp"
                                value: propRow.modelData.max !== undefined ? Number(propRow.modelData.value) : 0
                                property int lastTickValue: Math.round(value)
                                onValueChanged: {
                                    if (!pressed)
                                        lastTickValue = Math.round(value)
                                }
                                onMoved: {
                                    const rounded = Math.round(value)
                                    if (rounded !== lastTickValue) {
                                        lastTickValue = rounded
                                        if (page.soundManager)
                                            page.soundManager.play(SoundManager.SliderTick)
                                    }
                                }
                                onPressedChanged: if (!pressed) {
                                    const rounded = Math.round(value)
                                    page.finish(
                                        page.backend.setValue(card.modelData.id, propRow.modelData.key, rounded),
                                        undefined,
                                        card.modelData.name + " " + propRow.modelData.label + " → " + rounded
                                    )
                                }
                            }

                            CockpitCombo {
                                visible: Boolean(propRow.modelData.options)
                                enabled: card.isOnline
                                Layout.fillWidth: true
                                accentColor: card.accent
                                model: propRow.modelData.options || []
                                currentIndex: model.indexOf(propRow.modelData.value)
                                onActivated: page.finish(
                                    page.backend.setValue(card.modelData.id, propRow.modelData.key, currentText),
                                    SoundManager.Click,
                                    card.modelData.name + " → " + currentText
                                )
                            }

                            Text {
                                visible: !propRow.modelData.options
                                text: propSlider.visible
                                    ? String(Math.round(propSlider.value))
                                    : String(propRow.modelData.value)
                                font.family: Theme.fontFamily
                                font.pixelSize: propRow.modelData.readOnly ? Theme.fontSection : Theme.fontBody
                                font.weight: Font.DemiBold
                                font.features: ({ "tnum": 1 })
                                color: propRow.modelData.readOnly ? card.accent : Theme.textPrimary
                                Layout.preferredWidth: propSlider.visible ? 46 : -1
                                horizontalAlignment: Text.AlignRight
                                textFormat: Text.PlainText
                            }
                        }
                    }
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

                ColumnLayout {
                    visible: page.addFormExpanded
                    Layout.fillWidth: true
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

        // Bottom spacing
        Item { Layout.preferredHeight: Theme.space2 }
    }
}
