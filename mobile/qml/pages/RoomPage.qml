pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "../components/common"

// Room management view (embedded in Settings -> 空间管理).
// Includes inline confirmation guard before removing a room and its devices.
ColumnLayout {
    id: page
    property var backend: null
    property SoundManager soundManager: null
    property string report: ""
    property string pendingDeleteRoom: ""

    signal result(string error, string message)

    spacing: Theme.space3

    function finish(error, okSound, okMessage) {
        if (soundManager) {
            if (error)
                soundManager.play(SoundManager.Error)
            else if (okSound !== undefined)
                soundManager.play(okSound)
        }
        page.result(error, okMessage || "")
    }

    function addRoomFromForm() {
        const name = roomNameField.text.trim()
        const error = page.backend.addRoom(name)
        if (!error) {
            roomNameField.text = ""
            page.finish("", SoundManager.Success, "已添加房间「" + name + "」")
            return
        }
        page.finish(error, SoundManager.Success)
    }

    function canHandleBack() {
        return page.pendingDeleteRoom !== ""
    }

    function handleBack() {
        if (page.pendingDeleteRoom === "")
            return false
        page.pendingDeleteRoom = ""
        return true
    }

    Connections {
        target: page.backend
        function onStateChanged() {
            if (page.report !== "")
                page.report = ""
            if (page.pendingDeleteRoom !== ""
                && !page.backend.rooms.some(r => r.name === page.pendingDeleteRoom))
                page.pendingDeleteRoom = ""
        }
    }

    Repeater {
        model: page.backend ? page.backend.rooms : []
        delegate: Rectangle {
            id: roomCard
            required property var modelData
            readonly property int activeCount: modelData.devices.filter(d => d.on).length
            readonly property int totalCount: modelData.devices.length
            readonly property bool confirmingDelete: page.pendingDeleteRoom === modelData.name

            Layout.fillWidth: true
            implicitHeight: roomCol.implicitHeight + Theme.space3 * 2
            radius: Theme.radiusCard
            color: Theme.cardBg
            border.width: 1
            border.color: confirmingDelete
                ? Theme.accentAlarm
                : (activeCount > 0 ? Theme.withAlpha(Theme.accentCool, 0.35) : Theme.borderSubtle)

            ColumnLayout {
                id: roomCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.space3
                spacing: Theme.space2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    SvgIcon {
                        pathData: Icons.room
                        size: Theme.iconMd
                        color: roomCard.activeCount > 0 ? Theme.accentCool : Theme.textSecondary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: roomCard.modelData.name
                        font.pixelSize: Theme.fontSection
                        lineHeight: Theme.lineSection
                        lineHeightMode: Text.FixedHeight
                        Layout.preferredHeight: Theme.lineSection
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    Text {
                        text: roomCard.activeCount + " / " + roomCard.totalCount + " 开启"
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        Layout.preferredHeight: 16
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        color: roomCard.activeCount > 0 ? Theme.accentSafe : Theme.textSecondary
                        textFormat: Text.PlainText
                    }
                }

                // Normal action row
                RowLayout {
                    visible: !roomCard.confirmingDelete
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    CockpitButton {
                        Layout.fillWidth: true
                        text: "全开"
                        tooltipText: "开启该房间所有设备"
                        onClicked: page.finish(
                            page.backend.setRoomPower(roomCard.modelData.name, true),
                            SoundManager.LightOn,
                            roomCard.modelData.name + " 已全部开启"
                        )
                    }

                    CockpitButton {
                        Layout.fillWidth: true
                        text: "全关"
                        tooltipText: "关闭该房间所有设备"
                        onClicked: page.finish(
                            page.backend.setRoomPower(roomCard.modelData.name, false),
                            SoundManager.LightOff,
                            roomCard.modelData.name + " 已全部关闭"
                        )
                    }

                    CockpitButton {
                        Layout.fillWidth: true
                        text: "查询"
                        tooltipText: "查看该房间状态摘要"
                        onClicked: {
                            page.report = page.backend.describeRoom(roomCard.modelData.name)
                            if (page.soundManager)
                                page.soundManager.play(SoundManager.Click)
                        }
                    }

                    CockpitButton {
                        variant: "danger"
                        iconPath: Icons.trash
                        tooltipText: "删除房间（需二次确认）"
                        onClicked: {
                            page.pendingDeleteRoom = roomCard.modelData.name
                            if (page.soundManager)
                                page.soundManager.play(SoundManager.Click)
                        }
                    }
                }

                // Inline delete confirmation guard
                ColumnLayout {
                    visible: roomCard.confirmingDelete
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    Text {
                        Layout.fillWidth: true
                        text: "删除将移除其内 " + roomCard.totalCount + " 台设备"
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        color: Theme.alarmText
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space2

                        Item { Layout.fillWidth: true }

                        CockpitButton {
                            variant: "secondary"
                            text: "取消"
                            onClicked: {
                                page.pendingDeleteRoom = ""
                                if (page.soundManager)
                                    page.soundManager.play(SoundManager.Click)
                            }
                        }

                        CockpitButton {
                            variant: "danger"
                            text: "确认删除"
                            onClicked: {
                                const target = roomCard.modelData.name
                                page.pendingDeleteRoom = ""
                                page.finish(
                                    page.backend.removeRoom(target),
                                    SoundManager.Success,
                                    "已删除房间「" + target + "」"
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    // Add room row
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        CockpitField {
            id: roomNameField
            Layout.fillWidth: true
            placeholderText: "新房间名称（例如 书房）"
        }

        CockpitButton {
            variant: "primary"
            accentColor: Theme.accentCool
            iconPath: Icons.plus
            text: "添加"
            tooltipText: "新增房间"
            onClicked: page.addRoomFromForm()
        }
    }

    CockpitButton {
        Layout.fillWidth: true
        iconPath: Icons.info
        text: "查询全屋状态"
        tooltipText: "生成按房间分组的当前状态快照"
        onClicked: {
            page.report = page.backend.describeHome()
            if (page.soundManager)
                page.soundManager.play(SoundManager.Click)
        }
    }

    Rectangle {
        visible: page.report !== ""
        Layout.fillWidth: true
        implicitHeight: reportText.implicitHeight + Theme.space3 * 2
        radius: Theme.radiusControl
        color: Theme.inputBg
        border.width: 1
        border.color: Theme.borderSubtle

        Text {
            id: reportText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.space3
            text: page.report
            font.pixelSize: Theme.fontCaption
            lineHeight: Theme.lineCaption
            lineHeightMode: Text.FixedHeight
            verticalAlignment: Text.AlignVCenter
            font.features: ({ "tnum": 1 })
            color: Theme.textPrimary
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
        }
    }
}
