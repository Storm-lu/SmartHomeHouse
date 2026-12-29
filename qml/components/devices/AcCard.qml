pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import SmartHomeHouse
import "../common"

DeviceCardBase {
    id: card

    property real roomTemperature: NaN
    property bool hasRoomTemperature: false

    function propValue(key, fallbackValue) {
        if (!card.device || !card.device.props)
            return fallbackValue
        const prop = card.device.props.find(p => p.key === key)
        return prop ? prop.value : fallbackValue
    }

    function modeColor(m) {
        if (m === "制热")
            return Theme.accentHeat
        if (m === "除湿")
            return Theme.accentCurtain
        if (m === "送风")
            return Theme.accentSafe
        return Theme.accentCool
    }

    function fanPeriodMs(m) {
        if (m === "送风")
            return 900
        if (m === "除湿")
            return 2200
        return 1400
    }

    readonly property int targetTemp: Number(propValue("temp", 26))
    readonly property string mode: String(propValue("mode", "制冷"))
    readonly property real tempRatio: Math.max(0, Math.min(1, (targetTemp - 16) / (30 - 16)))

    property real animatedTemp: targetTemp
    Behavior on animatedTemp { NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }

    accentColor: modeColor(mode)
    iconPath: Icons.ac
    customPower: true
    glowStrength: card.isOn ? 0.24 : 0
    statusText: card.isOn ? (mode + " · 目标 " + targetTemp + "°C") : ("待机 · " + mode)

    function stepTemperature(delta) {
        if (!card.backend || !card.isOnline)
            return
        const next = Math.max(16, Math.min(30, card.targetTemp + delta))
        if (next === card.targetTemp)
            return
        card.finish(
            card.backend.setValue(card.deviceId, "temp", next),
            SoundManager.AcBeep,
            card.deviceName + " 目标温度 → " + next + "°C"
        )
    }

    onPowerChangeRequested: (nextOn) => {
        if (!card.backend)
            return
        const error = card.backend.setPower(card.deviceId, nextOn)
        if (!error && card.soundManager) {
            if (nextOn) {
                card.soundManager.play(SoundManager.AcBeep)
                card.soundManager.startLoop(SoundManager.AcFan, 0, 320)
            } else {
                card.soundManager.stopLoop(SoundManager.AcFan)
            }
        }
        card.finish(
            error,
            undefined,
            card.deviceName + (nextOn ? " 已开启" : " 已关闭")
        )
    }

    // 270-degree arc dial + spinning fan indicator (paused when off/hidden)
    bodyContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space3

        // 270° Arc Gauge
        Item {
            Layout.preferredWidth: 132
            Layout.preferredHeight: 112

            Shape {
                anchors.fill: parent
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer

                // Track arc (135° to 405° = 270° sweep)
                ShapePath {
                    strokeColor: Theme.inputBg
                    strokeWidth: 10
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: 66
                        centerY: 60
                        radiusX: 46
                        radiusY: 46
                        startAngle: 135
                        sweepAngle: 270
                    }
                }

                // Active progress arc
                ShapePath {
                    strokeColor: card.isOn && card.isOnline ? card.accentColor : Theme.inactive
                    strokeWidth: 10
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: 66
                        centerY: 60
                        radiusX: 46
                        radiusY: 46
                        startAngle: 135
                        sweepAngle: 270 * card.tempRatio
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 2
                spacing: 0

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Math.round(card.animatedTemp) + "°"
                    font.pixelSize: Theme.fontReading
                    lineHeight: Theme.lineReading
                    lineHeightMode: Text.FixedHeight
                    height: Theme.lineReading
                    Layout.preferredHeight: Theme.lineReading
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    font.weight: Font.Bold
                    color: card.isOn && card.isOnline ? Theme.textPrimary : Theme.textSecondary
                    textFormat: Text.PlainText
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: card.hasRoomTemperature
                        ? ("室温 " + card.roomTemperature.toFixed(1) + "°")
                        : "无室温传感器"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 16
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.textSecondary
                    textFormat: Text.PlainText
                }
            }

            Text {
                x: 16
                y: 94
                text: "16°"
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                Layout.preferredHeight: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                color: Theme.textSecondary
                textFormat: Text.PlainText
            }
            Text {
                x: 94
                y: 94
                text: "30°"
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                Layout.preferredHeight: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                color: Theme.textSecondary
                textFormat: Text.PlainText
            }
        }

        // Right-side quick controls + animated fan
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.space2

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                // Fan speed visual indicator — stops immediately when hidden/off/inactive
                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    color: card.isOn ? Theme.withAlpha(card.accentColor, 0.16) : Theme.inputBg

                    SvgIcon {
                        id: fanIcon
                        anchors.centerIn: parent
                        pathData: Icons.ac
                        size: 20
                        color: card.isOn && card.isOnline ? card.accentColor : Theme.inactive

                        RotationAnimator on rotation {
                            from: 0
                            to: 360
                            duration: card.fanPeriodMs(card.mode)
                            loops: Animation.Infinite
                            running: card.visible && card.isOn && card.isOnline
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: card.isOn ? (card.mode + "运行中") : ("当前：" + card.mode)
                    font.pixelSize: Theme.fontBody
                    lineHeight: Theme.lineBody
                    lineHeightMode: Text.FixedHeight
                    Layout.preferredHeight: Theme.lineBody
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    font.weight: Font.Medium
                    color: card.isOn ? Theme.textPrimary : Theme.textSecondary
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                CockpitButton {
                    Layout.fillWidth: true
                    variant: "secondary"
                    iconPath: Icons.minus
                    accentColor: card.accentColor
                    enabled: card.isOnline && card.targetTemp > 16
                    tooltipText: "降低目标温度 1°C"
                    onClicked: card.stepTemperature(-1)
                }

                CockpitButton {
                    Layout.fillWidth: true
                    variant: "secondary"
                    iconPath: Icons.plus
                    accentColor: card.accentColor
                    enabled: card.isOnline && card.targetTemp < 30
                    tooltipText: "升高目标温度 1°C"
                    onClicked: card.stepTemperature(1)
                }
            }
        }
    }

    // Expanded mode selector
    expandedContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        Repeater {
            model: ["制冷", "制热", "除湿", "送风"]
            delegate: CockpitButton {
                id: modeBtn
                required property string modelData
                Layout.fillWidth: true
                variant: "chip"
                text: modelData
                active: card.mode === modelData
                accentColor: card.modeColor(modelData)
                onClicked: {
                    if (!card.backend)
                        return
                    card.finish(
                        card.backend.setValue(card.deviceId, "mode", modeBtn.modelData),
                        SoundManager.AcBeep,
                        card.deviceName + " → " + modeBtn.modelData
                    )
                }
            }
        }
    }
}
