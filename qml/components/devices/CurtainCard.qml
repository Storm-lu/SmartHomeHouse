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

    readonly property int opening: Number(propValue("open", 60))
    property int dragPreview: opening
    property bool dragging: false
    readonly property int shownOpening: dragging ? dragPreview : opening

    onOpeningChanged: if (!dragging) dragPreview = opening

    accentColor: Theme.accentCurtain
    iconPath: Icons.curtain
    customPower: true
    powerOnSound: SoundManager.Relay
    powerOffSound: SoundManager.Relay
    glowStrength: card.isOn ? 0.2 : 0
    statusText: shownOpening === 0 ? "全关 0%"
        : (shownOpening === 100 ? "全开 100%" : ("开合 " + shownOpening + "%"))

    function commitOpening(value) {
        const clamped = Math.max(0, Math.min(100, Math.round(value)))
        if (!card.backend)
            return
        const previous = card.opening
        const error = card.backend.setValue(card.deviceId, "open", clamped)
        if (!error && card.soundManager) {
            if (clamped !== previous && card.isOn) {
                // No travel-time metadata exists in the model; use a 3.2 s full
                // stroke and play the motor only for the travelled percentage.
                const duration = Math.max(350, Math.min(3200, Math.abs(clamped - previous) * 32))
                card.soundManager.startLoop(SoundManager.CurtainMotor, duration)
            } else if (clamped === previous) {
                card.soundManager.play(SoundManager.Click)
            }
        }
        card.finish(
            error,
            undefined,
            card.deviceName + " 开合度 → " + clamped + "%"
        )
    }

    onPowerChangeRequested: (nextOn) => {
        if (!card.backend)
            return
        const error = card.backend.setPower(card.deviceId, nextOn)
        if (!error && !nextOn && card.soundManager)
            card.soundManager.stopLoop(SoundManager.CurtainMotor)
        card.finish(
            error,
            SoundManager.Relay,
            card.deviceName + (nextOn ? " 已开启" : " 已关闭")
        )
    }

    // Interactive mini window illustration — drag horizontally to open/close
    bodyContent: ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        Item {
            id: windowScene
            Layout.fillWidth: true
            Layout.preferredHeight: 68

            readonly property real closedFraction: 1.0 - card.shownOpening / 100.0
            readonly property real panelWidth: Math.max(14, (width * 0.5 - 3) * (0.14 + 0.86 * closedFraction))

            // Outer window frame
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusControl
                color: Theme.inputBg
                border.width: 2
                border.color: card.dragging ? Theme.accentCurtain : Theme.borderStrong
                clip: true

                // Exterior sky glow inside the open window
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Theme.radiusControl - 2
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#1A3256" }
                        GradientStop { position: 1.0; color: "#2A4C73" }
                    }
                }

                // Window mullion lines
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 2
                    color: Theme.withAlpha(Theme.borderStrong, 0.7)
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 2
                    color: Theme.withAlpha(Theme.borderStrong, 0.7)
                }

                // Left curtain panel
                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: windowScene.panelWidth
                    color: card.isOn || card.dragging ? Theme.accentCurtain : Theme.inactive
                    opacity: 0.88

                    Behavior on width {
                        enabled: !card.dragging
                        NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve }
                    }

                    // Pleat lines
                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        spacing: 10
                        Repeater {
                            model: 8
                            Rectangle {
                                width: 2
                                height: windowScene.height
                                color: Theme.withAlpha(Theme.panelSolid, 0.25)
                            }
                        }
                    }
                }

                // Right curtain panel
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: windowScene.panelWidth
                    color: card.isOn || card.dragging ? Theme.accentCurtain : Theme.inactive
                    opacity: 0.88

                    Behavior on width {
                        enabled: !card.dragging
                        NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve }
                    }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        spacing: 10
                        Repeater {
                            model: 8
                            Rectangle {
                                width: 2
                                height: windowScene.height
                                color: Theme.withAlpha(Theme.panelSolid, 0.25)
                            }
                        }
                    }
                }

                // Center readout badge
                Rectangle {
                    anchors.centerIn: parent
                    width: 68
                    height: 28
                    radius: 14
                    color: Theme.withAlpha(Theme.panelSolid, 0.82)
                    border.width: 1
                    border.color: Theme.borderStrong

                    Text {
                        anchors.centerIn: parent
                        text: card.shownOpening + "%"
                        font.pixelSize: Theme.fontBody
                        lineHeight: Theme.lineBody
                        lineHeightMode: Text.FixedHeight
                        height: Theme.lineBody
                        Layout.preferredHeight: Theme.lineBody
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                        textFormat: Text.PlainText
                    }
                }

                // Horizontal drag interaction
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.SizeHorCursor
                    enabled: card.isOnline
                    preventStealing: true
                    property real startX: 0
                    property int startOpening: 0
                    property int lastTick: card.opening

                    onPressed: (mouse) => {
                        card.dragging = true
                        startX = mouse.x
                        startOpening = card.opening
                        lastTick = card.opening
                    }
                    onPositionChanged: (mouse) => {
                        if (!card.dragging)
                            return
                        const deltaPct = ((mouse.x - startX) / Math.max(80, width * 0.65)) * 100
                        const next = Math.max(0, Math.min(100, Math.round(startOpening + deltaPct)))
                        card.dragPreview = next
                        if (Math.abs(next - lastTick) >= 5) {
                            lastTick = next
                            if (card.soundManager)
                                card.soundManager.play(SoundManager.SliderTick)
                        }
                    }
                    onReleased: {
                        if (!card.dragging)
                            return
                        card.dragging = false
                        card.commitOpening(card.dragPreview)
                    }
                    onCanceled: card.dragging = false
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "在窗户上左右拖动可直接调节开合度"
            font.pixelSize: Theme.fontCaption
            lineHeight: Theme.lineCaption
            lineHeightMode: Text.FixedHeight
            Layout.preferredHeight: 16
            verticalAlignment: Text.AlignVCenter
            font.features: ({ "tnum": 1 })
            color: Theme.textSecondary
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
        }
    }

    expandedContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        Repeater {
            model: [
                { label: "全关", value: 0 },
                { label: "半开", value: 50 },
                { label: "全开", value: 100 }
            ]
            delegate: CockpitButton {
                id: presetBtn
                required property var modelData
                Layout.fillWidth: true
                variant: "chip"
                text: modelData.label + " " + modelData.value + "%"
                active: Math.abs(card.opening - modelData.value) <= 3
                accentColor: Theme.accentCurtain
                onClicked: card.commitOpening(presetBtn.modelData.value)
            }
        }
    }
}
