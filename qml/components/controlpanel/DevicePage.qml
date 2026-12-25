pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ScrollView {
    id: page
    property var backend: null
    readonly property var devices: backend ? backend.devices : []
    readonly property var roomNames: backend ? backend.rooms.map(r => r.name) : []

    signal result(string error)

    contentWidth: availableWidth
    clip: true

    function addDeviceFromForm() {
        const error = page.backend.addDevice(
            newRoom.currentText, newType.currentValue, newId.text, newName.text
        )
        if (!error) {
            newId.text = ""
            newName.text = ""
        }
        page.result(error)
    }

    ColumnLayout {
        width: page.availableWidth
        spacing: 8

        TextField {
            id: search
            Layout.fillWidth: true
            placeholderText: "按 ID 查找设备"
        }

        Repeater {
            model: page.devices.filter(
                d => d.id.toLowerCase().indexOf(search.text.toLowerCase()) >= 0
            )
            delegate: Frame {
                id: card
                required property var modelData
                Layout.fillWidth: true

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: card.modelData.id + "  " + card.modelData.room + " · " + card.modelData.name
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }
                        Switch {
                            checked: card.modelData.on
                            onToggled: page.result(page.backend.setPower(card.modelData.id, checked))
                        }
                    }

                    Repeater {
                        model: card.modelData.props
                        delegate: RowLayout {
                            id: line
                            required property var modelData
                            Layout.fillWidth: true

                            Label {
                                text: line.modelData.label
                                Layout.preferredWidth: 70
                            }
                            Slider {
                                visible: line.modelData.max !== undefined
                                Layout.fillWidth: true
                                from: line.modelData.min || 0
                                to: line.modelData.max || 1
                                stepSize: 1
                                value: line.modelData.max !== undefined ? line.modelData.value : 0
                                onPressedChanged: if (!pressed) {
                                    page.result(page.backend.setValue(
                                        card.modelData.id, line.modelData.key, Math.round(value)
                                    ))
                                }
                            }
                            ComboBox {
                                visible: !!line.modelData.options
                                Layout.fillWidth: true
                                model: line.modelData.options || []
                                currentIndex: model.indexOf(line.modelData.value)
                                onActivated: page.result(page.backend.setValue(
                                    card.modelData.id, line.modelData.key, currentText
                                ))
                            }
                            Label {
                                text: line.modelData.options ? "" : line.modelData.value
                            }
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        text: page.backend ? page.backend.describe(card.modelData.id) : ""
                        opacity: 0.6
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                }
            }
        }

        Label {
            Layout.topMargin: 8
            text: "添加设备"
            font.bold: true
            font.pixelSize: 16
            color: "#e3b765"
        }
        ComboBox {
            id: newRoom
            Layout.fillWidth: true
            model: page.roomNames
        }
        ComboBox {
            id: newType
            Layout.fillWidth: true
            textRole: "label"
            valueRole: "key"
            model: page.backend ? page.backend.types : []
        }
        TextField {
            id: newId
            Layout.fillWidth: true
            placeholderText: "设备 ID（唯一）"
        }
        TextField {
            id: newName
            Layout.fillWidth: true
            placeholderText: "设备名称"
        }
        Button {
            text: "添加设备"
            onClicked: page.addDeviceFromForm()
        }
    }
}
