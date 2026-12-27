pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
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

    readonly property int brightness: Number(propValue("brightness", 80))
    readonly property int colorTemp: Number(propValue("colorTemp", 4000))
    readonly property color bulbColor: card.isOn ? Theme.lightColorForTemp(colorTemp) : Theme.inactive
    readonly property real brightRatio: card.isOn ? Math.max(0.08, brightness / 100.0) : 0.0

    accentColor: Theme.lightColorForTemp(colorTemp)
    iconPath: Icons.light
    powerOnSound: SoundManager.LightOn
    powerOffSound: SoundManager.LightOff
    glowStrength: card.isOn ? (0.12 + 0.28 * (brightness / 100.0)) : 0
    statusText: card.isOn
        ? ("亮度 " + brightness + "% · " + Theme.lightLabelForTemp(colorTemp))
        : "已关闭"

    // Custom glowing bulb icon inside the base card badge
    badgeContent: Item {
        anchors.fill: parent

        Rectangle {
            anchors.centerIn: parent
            width: 30
            height: 30
            radius: 15
            color: card.bulbColor
            opacity: card.isOn && card.isOnline ? (0.12 + 0.34 * card.brightRatio) : 0
            visible: card.isOn && card.isOnline

            Behavior on opacity { NumberAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
        }

        SvgIcon {
            id: bulbGlyph
            anchors.centerIn: parent
            pathData: !card.isOnline ? Icons.wifiOff : Icons.light
            size: 22
            color: !card.isOnline ? Theme.alarmText : card.bulbColor

            layer.enabled: card.visible && card.isOnline && card.isOn && card.brightness > 0
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.85
                shadowOpacity: 0.35 + 0.55 * card.brightRatio
                shadowColor: card.bulbColor
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
                autoPaddingEnabled: true
            }
        }
    }

    // Direct brightness control on main card surface
    bodyContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        Text {
            text: "亮度"
            font.pixelSize: Theme.fontCaption
            lineHeight: Theme.lineCaption
            lineHeightMode: Text.FixedHeight
            height: 16
            Layout.preferredHeight: 16
            verticalAlignment: Text.AlignVCenter
            font.features: ({ "tnum": 1 })
            color: Theme.textSecondary
            Layout.preferredWidth: 36
            textFormat: Text.PlainText
        }

        CockpitSlider {
            id: brightSlider
            Layout.fillWidth: true
            from: 0
            to: 100
            stepSize: 1
            accentColor: card.accentColor
            value: card.brightness
            property int lastTick: Math.round(value / 10)
            onValueChanged: if (!pressed) lastTick = Math.round(value / 10)
            onMoved: {
                const bucket = Math.round(value / 10)
                if (bucket !== lastTick) {
                    lastTick = bucket
                    if (card.soundManager)
                        card.soundManager.play(SoundManager.BrightnessTick)
                }
            }
            onPressedChanged: if (!pressed && card.backend) {
                const rounded = Math.round(value)
                card.finish(
                    card.backend.setValue(card.deviceId, "brightness", rounded),
                    undefined,
                    card.deviceName + " 亮度 → " + rounded + "%"
                )
            }
        }

        Text {
            Layout.preferredWidth: 46
            horizontalAlignment: Text.AlignRight
            text: Math.round(brightSlider.value) + "%"
            font.pixelSize: Theme.fontBody
            lineHeight: Theme.lineBody
            lineHeightMode: Text.FixedHeight
            height: 17
            Layout.preferredHeight: 17
            verticalAlignment: Text.AlignVCenter
            font.features: ({ "tnum": 1 })
            font.weight: Font.Medium
            color: card.isOn ? Theme.textPrimary : Theme.textSecondary
            textFormat: Text.PlainText
        }
    }

    // Expanded Kelvin color-temperature controls + quick presets
    expandedContent: ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2

            Text {
                text: "色温"
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                Layout.preferredHeight: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                color: Theme.textSecondary
                Layout.preferredWidth: 36
                textFormat: Text.PlainText
            }

            CockpitSlider {
                id: tempSlider
                Layout.fillWidth: true
                from: 2700
                to: 6500
                stepSize: 100
                useGradientTrack: true
                accentColor: Theme.lightColorForTemp(value)
                value: card.colorTemp
                property int lastTick: Math.round(value)
                onValueChanged: if (!pressed) lastTick = Math.round(value)
                onMoved: {
                    const rounded = Math.round(value)
                    if (Math.abs(rounded - lastTick) >= 100) {
                        lastTick = rounded
                        if (card.soundManager)
                            card.soundManager.play(SoundManager.SliderTick)
                    }
                }
                onPressedChanged: if (!pressed && card.backend) {
                    const rounded = Math.round(value)
                    card.finish(
                        card.backend.setValue(card.deviceId, "colorTemp", rounded),
                        undefined,
                        card.deviceName + " 色温 → " + rounded + "K"
                    )
                }
            }

            Text {
                Layout.preferredWidth: 56
                horizontalAlignment: Text.AlignRight
                text: Math.round(tempSlider.value) + "K"
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                Layout.preferredHeight: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                font.weight: Font.Medium
                color: Theme.textPrimary
                textFormat: Text.PlainText
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space2

            Repeater {
                model: [
                    { label: "暖黄 2700K", kelvin: 2700 },
                    { label: "自然 4000K", kelvin: 4000 },
                    { label: "冷白 6500K", kelvin: 6500 }
                ]
                delegate: CockpitButton {
                    id: presetBtn
                    required property var modelData
                    Layout.fillWidth: true
                    variant: "chip"
                    text: modelData.label
                    active: Math.abs(card.colorTemp - modelData.kelvin) <= 250
                    accentColor: Theme.lightColorForTemp(modelData.kelvin)
                    onClicked: {
                        if (!card.backend)
                            return
                        card.finish(
                            card.backend.setValue(card.deviceId, "colorTemp", presetBtn.modelData.kelvin),
                            SoundManager.Click,
                            card.deviceName + " → " + presetBtn.modelData.label
                        )
                    }
                }
            }
        }
    }
}
