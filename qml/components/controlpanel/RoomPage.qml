pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ScrollView {
    id: page
    property var backend: null
    property string report: ""

    signal result(string error)

    contentWidth: availableWidth
    clip: true

    function addRoomFromForm() {
        const error = page.backend.addRoom(roomName.text)
        if (!error)
            roomName.text = ""
        page.result(error)
    }

    Connections {
        target: page.backend
        function onStateChanged() {
            // A report is a snapshot; do not keep showing it after the model
            // has changed underneath (for example after a room is removed).
            if (page.report !== "")
                page.report = ""
        }
    }

    ColumnLayout {
        width: page.availableWidth
        spacing: 8

        Repeater {
            model: page.backend ? page.backend.rooms : []
            delegate: Frame {
                id: roomCard
                required property var modelData
                Layout.fillWidth: true

                readonly property int activeCount: modelData.devices.filter(d => d.on).length
                readonly property int totalCount: modelData.devices.length

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Label {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: roomCard.modelData.name
                            font.pixelSize: 16
                            font.bold: true
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        Label {
                            text: roomCard.activeCount + " / " + roomCard.totalCount + " 开启"
                            opacity: 0.72
                            font.pixelSize: 13
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Button {
                            Layout.fillWidth: true
                            text: "开"
                            onClicked: page.result(page.backend.setRoomPower(roomCard.modelData.name, true))
                        }
                        Button {
                            Layout.fillWidth: true
                            text: "关"
                            onClicked: page.result(page.backend.setRoomPower(roomCard.modelData.name, false))
                        }
                        Button {
                            Layout.fillWidth: true
                            text: "查询"
                            onClicked: page.report = page.backend.describeRoom(roomCard.modelData.name)
                        }
                        Button {
                            Layout.fillWidth: true
                            text: "删除"
                            onClicked: page.result(page.backend.removeRoom(roomCard.modelData.name))
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.topMargin: 8
            Layout.fillWidth: true

            TextField {
                id: roomName
                Layout.fillWidth: true
                placeholderText: "新房间名称"
            }
            Button {
                text: "添加房间"
                onClicked: page.addRoomFromForm()
            }
        }

        Button {
            Layout.fillWidth: true
            text: "查询全屋状态"
            onClicked: page.report = page.backend.describeHome()
        }

        Label {
            Layout.fillWidth: true
            Layout.topMargin: 8
            text: page.report
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
        }
    }
}
