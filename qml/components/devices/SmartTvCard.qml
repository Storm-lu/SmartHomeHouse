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

    readonly property int volume: Number(propValue("volume", 40))
    readonly property string inputSource: String(propValue("source", "HDMI1"))

    accentColor: Theme.accentCool
    iconPath: Icons.tv
    powerOnSound: SoundManager.Relay
    powerOffSound: SoundManager.Relay
    glowStrength: card.isOn ? 0.22 : 0
    statusText: card.isOn ? (inputSource + " · 音量 " + volume + "%") : ("待机 · " + inputSource)

    bodyContent: ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        // Mini glowing screen preview
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            radius: Theme.radiusControl
            color: card.isOn && card.isOnline ? "#143054" : Theme.inputBg
            border.width: 1
            border.color: card.isOn && card.isOnline ? Theme.withAlpha(Theme.accentCool, 0.65) : Theme.borderSubtle

            RowLayout {
                anchors.centerIn: parent
                spacing: Theme.space2

                SvgIcon {
                    pathData: Icons.tv
                    size: Theme.iconMd
                    color: card.isOn && card.isOnline ? Theme.accentCool : Theme.inactive
                }

                Text {
                    text: card.isOn && card.isOnline ? ("正在显示 · " + card.inputSource) : "屏幕已关闭"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    Layout.preferredHeight: Theme.lineCaption
                    verticalAlignment: Text.AlignVCenter
                    color: card.isOn && card.isOnline ? Theme.textPrimary : Theme.textSecondary
                    textFormat: Text.PlainText
                }
            }
        }

        // Volume slider
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2

            Text {
                text: "音量"
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                Layout.preferredHeight: Theme.lineCaption
                verticalAlignment: Text.AlignVCenter
                color: Theme.textSecondary
                Layout.preferredWidth: 36
                textFormat: Text.PlainText
            }

            CockpitSlider {
                id: volSlider
                Layout.fillWidth: true
                from: 0
                to: 100
                stepSize: 1
                accentColor: card.accentColor
                value: card.volume
                property int lastTick: Math.round(value / 5)
                onValueChanged: if (!pressed) lastTick = Math.round(value / 5)
                onMoved: {
                    const bucket = Math.round(value / 5)
                    if (bucket !== lastTick) {
                        lastTick = bucket
                        if (card.soundManager)
                            card.soundManager.play(SoundManager.SliderTick)
                    }
                }
                onPressedChanged: if (!pressed && card.backend) {
                    const rounded = Math.round(value)
                    card.finish(
                        card.backend.setValue(card.deviceId, "volume", rounded),
                        undefined,
                        card.deviceName + " 音量 → " + rounded + "%"
                    )
                }
            }

            Text {
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
                text: Math.round(volSlider.value) + "%"
                font.pixelSize: Theme.fontBody
                lineHeight: Theme.lineBody
                lineHeightMode: Text.FixedHeight
                Layout.preferredHeight: Theme.lineBody
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                color: card.isOn ? Theme.textPrimary : Theme.textSecondary
                textFormat: Text.PlainText
            }
        }
    }

    expandedContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        Repeater {
            model: ["HDMI1", "HDMI2", "TV", "投屏"]
            delegate: CockpitButton {
                id: srcBtn
                required property string modelData
                Layout.fillWidth: true
                variant: "chip"
                text: modelData
                active: card.inputSource === modelData
                accentColor: card.accentColor
                onClicked: {
                    if (!card.backend)
                        return
                    card.finish(
                        card.backend.setValue(card.deviceId, "source", srcBtn.modelData),
                        SoundManager.Click,
                        card.deviceName + " 输入源 → " + srcBtn.modelData
                    )
                }
            }
        }
    }
}
