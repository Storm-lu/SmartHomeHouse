pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ScrollView {
    id: page
    property var backend: null
    readonly property var devices: backend ? backend.devices : []

    signal result(string error)

    contentWidth: availableWidth
    clip: true

    function addSceneFromForm() {
        const error = page.backend.addScene(sceneName.text)
        if (!error) {
            sceneName.text = ""
            Qt.callLater(() => {
                if (inScene.count > 0)
                    inScene.currentIndex = inScene.count - 1
            })
        }
        page.result(error)
    }

    function addActionFromForm() {
        const error = page.backend.addAction(
            inScene.currentText, inDevice.currentText, inKey.currentValue, inValue.text
        )
        if (!error)
            inValue.text = ""
        page.result(error)
    }

    ColumnLayout {
        width: page.availableWidth
        spacing: 8

        Repeater {
            model: page.backend ? page.backend.scenes : []
            delegate: RowLayout {
                id: sceneRow
                required property var modelData
                Layout.fillWidth: true

                Switch {
                    checked: sceneRow.modelData.enabled
                    onToggled: page.result(page.backend.setSceneEnabled(sceneRow.modelData.name, checked))
                }
                Label {
                    Layout.fillWidth: true
                    text: sceneRow.modelData.name + "（" + sceneRow.modelData.actions.length
                        + " 个动作，执行 " + sceneRow.modelData.runs + " 次）"
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
                Button {
                    text: "执行"
                    enabled: sceneRow.modelData.enabled
                    onClicked: page.result(page.backend.runScene(sceneRow.modelData.name))
                }
            }
        }

        Label {
            Layout.topMargin: 8
            text: "自定义场景"
            font.bold: true
            font.pixelSize: 16
            color: "#e3b765"
        }
        RowLayout {
            Layout.fillWidth: true
            TextField {
                id: sceneName
                Layout.fillWidth: true
                placeholderText: "场景名称"
            }
            Button {
                text: "添加场景"
                onClicked: page.addSceneFromForm()
            }
        }

        Label {
            Layout.topMargin: 8
            text: "添加动作"
            font.bold: true
            font.pixelSize: 16
            color: "#e3b765"
        }
        ComboBox {
            id: inScene
            Layout.fillWidth: true
            model: page.backend ? page.backend.scenes.map(s => s.name) : []
        }
        ComboBox {
            id: inDevice
            Layout.fillWidth: true
            model: page.devices.map(d => d.id)
        }
        ComboBox {
            id: inKey
            Layout.fillWidth: true
            textRole: "label"
            valueRole: "key"
            model: {
                const device = page.devices.find(d => d.id === inDevice.currentText)
                return [{ key: "on", label: "开关" }].concat(
                    device ? device.props.filter(p => !p.readOnly) : []
                )
            }
        }
        TextField {
            id: inValue
            Layout.fillWidth: true
            placeholderText: "开 / 关、数值或模式"
        }
        Button {
            text: "添加动作"
            onClicked: page.addActionFromForm()
        }
    }
}
