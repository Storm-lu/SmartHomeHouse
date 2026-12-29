pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

DeviceCardBase {
    id: card

    function propValue(key, fallbackValue) {
        if (!card.device || !card.device.props)
            return fallbackValue
        const prop = card.device.props.find(p => p.key === key)
        return prop ? prop.value : fallbackValue
    }

    readonly property string mode: String(propValue("mode", "自动"))
    readonly property int pm25: Number(propValue("pm25", 42))
    readonly property color airColor: pm25 <= 25 ? Theme.accentSafe
        : (pm25 <= 50 ? Theme.accentLight : Theme.accentAlarm)
    readonly property string airLabel: pm25 <= 25 ? "优" : (pm25 <= 50 ? "良" : "差")

    accentColor: airColor
    iconPath: Icons.purifier
    powerOnSound: SoundManager.Relay
    powerOffSound: SoundManager.Relay
    glowStrength: card.isOn ? 0.2 : 0
    statusText: (card.isOn ? mode : "待机") + " · PM2.5 " + pm25 + " (" + airLabel + ")"

    bodyContent: ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3

            // Color-coded PM2.5 ring
            Rectangle {
                Layout.preferredWidth: 58
                Layout.preferredHeight: 58
                radius: 29
                color: Theme.withAlpha(card.airColor, 0.14)
                border.width: 3
                border.color: card.isOnline ? card.airColor : Theme.inactive

                Column {
                    anchors.centerIn: parent
                    spacing: 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: String(card.pm25)
                        font.pixelSize: Theme.fontSection
                        lineHeight: Theme.lineSection
                        lineHeightMode: Text.FixedHeight
                        height: Theme.lineSection
                        verticalAlignment: Text.AlignVCenter
                        font.weight: Font.Bold
                        font.features: ({ "tnum": 1 })
                        color: card.isOnline ? Theme.textPrimary : Theme.textSecondary
                        textFormat: Text.PlainText
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: card.airLabel
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: Theme.lineCaption
                        verticalAlignment: Text.AlignVCenter
                        color: card.isOnline ? card.airColor : Theme.textSecondary
                        textFormat: Text.PlainText
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.space1

                Text {
                    text: "空气质量 · µg/m³"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    Layout.preferredHeight: Theme.lineCaption
                    verticalAlignment: Text.AlignVCenter
                    color: Theme.textSecondary
                    textFormat: Text.PlainText
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    Repeater {
                        model: ["自动", "睡眠", "强力"]
                        delegate: CockpitButton {
                            id: modeBtn
                            required property string modelData
                            Layout.fillWidth: true
                            variant: "chip"
                            text: modelData
                            active: card.mode === modelData
                            accentColor: card.airColor
                            onClicked: {
                                if (!card.backend)
                                    return
                                card.finish(
                                    card.backend.setValue(card.deviceId, "mode", modeBtn.modelData),
                                    SoundManager.Click,
                                    card.deviceName + " 模式 → " + modeBtn.modelData
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
