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

    readonly property int speed: Math.max(1, Math.min(3, Number(propValue("speed", 2))))
    readonly property string speedLabel: speed === 1 ? "低速" : (speed === 2 ? "中速" : "高速")
    readonly property int spinPeriodMs: speed === 1 ? 1800 : (speed === 2 ? 1000 : 520)

    accentColor: Theme.accentCool
    iconPath: Icons.fan
    powerOnSound: SoundManager.Relay
    powerOffSound: SoundManager.Relay
    glowStrength: card.isOn ? (0.14 + 0.06 * speed) : 0
    statusText: card.isOn ? (speedLabel + " · " + speed + " 档") : ("已关闭 · " + speedLabel)

    bodyContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space3

        Rectangle {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
            radius: 24
            color: card.isOn && card.isOnline ? Theme.withAlpha(card.accentColor, 0.16) : Theme.inputBg
            border.width: 1
            border.color: card.isOn && card.isOnline ? Theme.withAlpha(card.accentColor, 0.45) : Theme.borderSubtle

            SvgIcon {
                anchors.centerIn: parent
                pathData: Icons.fan
                size: Theme.iconLg
                color: card.isOn && card.isOnline ? card.accentColor : Theme.inactive

                RotationAnimator on rotation {
                    from: 0
                    to: 360
                    duration: card.spinPeriodMs
                    loops: Animation.Infinite
                    running: card.visible && card.isOn && card.isOnline
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.space1

            Text {
                text: "风速档位"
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
                    model: [
                        { label: "低速", value: 1 },
                        { label: "中速", value: 2 },
                        { label: "高速", value: 3 }
                    ]
                    delegate: CockpitButton {
                        id: speedBtn
                        required property var modelData
                        Layout.fillWidth: true
                        variant: "chip"
                        text: modelData.label
                        active: card.speed === modelData.value
                        accentColor: card.accentColor
                        tooltipText: "切换至" + modelData.label + "（" + modelData.value + " 档）"
                        onClicked: {
                            if (!card.backend)
                                return
                            card.finish(
                                card.backend.setValue(card.deviceId, "speed", speedBtn.modelData.value),
                                SoundManager.Click,
                                card.deviceName + " → " + speedBtn.modelData.label
                            )
                        }
                    }
                }
            }
        }
    }
}
