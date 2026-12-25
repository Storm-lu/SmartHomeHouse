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
    readonly property var devices: backend ? backend.devices : []
    readonly property var scenes: backend ? backend.scenes : []
    property bool addActionExpanded: false

    signal result(string error, string message)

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

    function deviceLabel(dev) {
        return dev.room + " · " + dev.name + " (" + dev.id + ")"
    }

    function addSceneFromForm() {
        const name = sceneNameField.text.trim()
        const error = page.backend.addScene(name)
        if (!error) {
            sceneNameField.text = ""
            Qt.callLater(() => {
                if (inScene.count > 0)
                    inScene.currentIndex = inScene.count - 1
            })
            page.finish("", SoundManager.Success, "已创建场景「" + name + "」")
            return
        }
        page.finish(error, SoundManager.Success)
    }

    function addActionFromForm() {
        const deviceId = inDevice.currentValue || ""
        const error = page.backend.addAction(
            inScene.currentText, deviceId, inKey.currentValue, inValue.text
        )
        if (!error) {
            inValue.text = ""
            page.finish("", SoundManager.Success, "已添加动作到「" + inScene.currentText + "」")
            return
        }
        page.finish(error, SoundManager.Success)
    }

    ColumnLayout {
        width: page.availableWidth
        spacing: Theme.space3

        Item { Layout.preferredHeight: Theme.space1 }

        // Scene cards
        Repeater {
            model: page.scenes
            delegate: Rectangle {
                id: sceneCard
                required property var modelData
                Layout.fillWidth: true
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space4
                implicitHeight: sceneRow.implicitHeight + Theme.space3 * 2
                radius: Theme.radiusCard
                color: modelData.enabled ? Theme.cardBg : Theme.inactiveBg
                border.width: 1
                border.color: modelData.enabled ? Theme.borderSubtle : Theme.withAlpha(Theme.borderSubtle, 0.5)

                RowLayout {
                    id: sceneRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space3
                    spacing: Theme.space3

                    Rectangle {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        radius: Theme.radiusControl
                        color: sceneCard.modelData.enabled ? Theme.tintLight : Theme.inputBg

                        SvgIcon {
                            anchors.centerIn: parent
                            pathData: Icons.forSceneName(sceneCard.modelData.name)
                            size: 20
                            color: sceneCard.modelData.enabled ? Theme.accentLight : Theme.inactive
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: sceneCard.modelData.name
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSection
                            font.weight: Font.DemiBold
                            color: sceneCard.modelData.enabled ? Theme.textPrimary : Theme.textSecondary
                            textFormat: Text.PlainText
                        }

                        Text {
                            text: sceneCard.modelData.actions.length + " 个动作 · 已执行 "
                                + sceneCard.modelData.runs + " 次"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontCaption
                            font.features: ({ "tnum": 1 })
                            color: Theme.textSecondary
                            textFormat: Text.PlainText
                        }
                    }

                    CockpitSwitch {
                        checked: sceneCard.modelData.enabled
                        accentColor: Theme.accentLight
                        tooltipText: sceneCard.modelData.enabled ? "禁用该场景" : "启用该场景"
                        onToggled: page.finish(
                            page.backend.setSceneEnabled(sceneCard.modelData.name, checked),
                            checked ? SoundManager.SwitchOn : SoundManager.SwitchOff,
                            "场景「" + sceneCard.modelData.name + "」" + (checked ? "已启用" : "已禁用")
                        )
                    }

                    CockpitButton {
                        variant: "primary"
                        accentColor: Theme.accentLight
                        iconPath: Icons.play
                        text: "执行"
                        enabled: sceneCard.modelData.enabled
                        tooltipText: "立即执行该场景的全部动作"
                        onClicked: page.finish(
                            page.backend.runScene(sceneCard.modelData.name),
                            SoundManager.SceneActivate,
                            "已执行场景「" + sceneCard.modelData.name + "」"
                        )
                    }
                }
            }
        }

        // Custom scene creation card
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            implicitHeight: customCol.implicitHeight + Theme.space3 * 2
            radius: Theme.radiusCard
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: customCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.space3
                spacing: Theme.space2

                Text {
                    text: "自定义场景"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSection
                    font.weight: Font.DemiBold
                    color: Theme.accentLight
                    textFormat: Text.PlainText
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    CockpitField {
                        id: sceneNameField
                        Layout.fillWidth: true
                        placeholderText: "新场景名称（例如 读书）"
                    }

                    CockpitButton {
                        variant: "primary"
                        accentColor: Theme.accentLight
                        iconPath: Icons.plus
                        text: "添加"
                        onClicked: page.addSceneFromForm()
                    }
                }

                CockpitButton {
                    Layout.fillWidth: true
                    variant: "ghost"
                    iconPath: page.addActionExpanded ? Icons.chevronUp : Icons.plus
                    text: page.addActionExpanded ? "收起添加动作" : "为场景添加动作"
                    textColor: Theme.accentCool
                    accentColor: Theme.accentCool
                    onClicked: {
                        page.addActionExpanded = !page.addActionExpanded
                        if (page.soundManager)
                            page.soundManager.play(SoundManager.Click)
                    }
                }

                ColumnLayout {
                    visible: page.addActionExpanded
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    CockpitCombo {
                        id: inScene
                        Layout.fillWidth: true
                        model: page.scenes.map(s => s.name)
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    CockpitCombo {
                        id: inDevice
                        Layout.fillWidth: true
                        textRole: "label"
                        valueRole: "id"
                        model: page.devices.map(d => ({ id: d.id, label: page.deviceLabel(d) }))
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    CockpitCombo {
                        id: inKey
                        Layout.fillWidth: true
                        textRole: "label"
                        valueRole: "key"
                        model: {
                            const device = page.devices.find(d => d.id === inDevice.currentValue)
                            return [{ key: "on", label: "开关" }].concat(
                                device ? device.props.filter(p => !p.readOnly) : []
                            )
                        }
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    CockpitField {
                        id: inValue
                        Layout.fillWidth: true
                        placeholderText: "开 / 关、数值或模式（例如 24、制冷）"
                    }

                    CockpitButton {
                        Layout.fillWidth: true
                        variant: "secondary"
                        iconPath: Icons.plus
                        text: "添加动作"
                        accentColor: Theme.accentCool
                        onClicked: page.addActionFromForm()
                    }
                }
            }
        }

        Item { Layout.preferredHeight: Theme.space2 }
    }
}
