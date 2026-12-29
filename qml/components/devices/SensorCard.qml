pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import SmartHomeHouse

DeviceCardBase {
    id: card

    function propValue(key, fallbackValue) {
        if (!card.device || !card.device.props)
            return fallbackValue
        const prop = card.device.props.find(p => p.key === key)
        return prop ? prop.value : fallbackValue
    }

    readonly property real reading: Number(propValue("reading", 24.5))
    readonly property string sensorType: String(propValue("sensorType", "温度"))
    property var historySamples: []
    property real animatedReading: reading
    Behavior on animatedReading { NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve } }

    accentColor: Theme.accentSafe
    iconPath: Icons.sensor
    powerOnSound: SoundManager.Relay
    powerOffSound: SoundManager.Relay
    glowStrength: card.isOn ? 0.16 : 0
    statusText: sensorType + " · " + reading.toFixed(1) + "°C"

    function recordSample(val) {
        const next = historySamples.slice()
        next.push(val)
        if (next.length > 16)
            next.shift()
        historySamples = next
    }

    Component.onCompleted: recordSample(reading)
    onReadingChanged: recordSample(reading)

    readonly property var sparklinePoints: {
        const src = historySamples.length >= 2 ? historySamples : [reading, reading]
        let minV = src[0]
        let maxV = src[0]
        for (let i = 1; i < src.length; ++i) {
            if (src[i] < minV) minV = src[i]
            if (src[i] > maxV) maxV = src[i]
        }
        const span = Math.max(0.5, maxV - minV)
        const w = sparkArea.width
        const h = sparkArea.height - 10
        const pts = []
        for (let j = 0; j < src.length; ++j) {
            const x = src.length > 1 ? (w * j / (src.length - 1)) : w
            const y = 5 + h * (1.0 - (src[j] - minV) / span)
            pts.push(Qt.point(x, y))
        }
        return pts
    }

    // Large 32 px tabular reading + sparkline of recorded real samples
    bodyContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space3

        Column {
            spacing: 2

            Row {
                spacing: 4
                Text {
                    id: readingText
                    text: card.animatedReading.toFixed(1)
                    font.pixelSize: Theme.fontReading
                    lineHeight: Theme.lineReading
                    lineHeightMode: Text.FixedHeight
                    height: Theme.lineReading
                    Layout.preferredHeight: Theme.lineReading
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    font.weight: Font.Bold
                    color: card.isOnline ? Theme.textPrimary : Theme.textSecondary
                    textFormat: Text.PlainText
                }
                Text {
                    anchors.baseline: readingText.baseline
                    text: "°C"
                    font.pixelSize: Theme.fontSection
                    lineHeight: Theme.lineSection
                    lineHeightMode: Text.FixedHeight
                    height: Theme.lineSection
                    Layout.preferredHeight: Theme.lineSection
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    font.weight: Font.Medium
                    color: card.accentColor
                    textFormat: Text.PlainText
                }
            }

            Text {
                text: card.sensorType + " · 已采样 " + card.historySamples.length + " 点"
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

        // Sparkline box (QtQuick.Shapes — zero extra modules)
        Rectangle {
            id: sparkArea
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            radius: Theme.radiusControl
            color: Theme.inputBg
            border.width: 1
            border.color: Theme.borderSubtle
            clip: true

            Shape {
                anchors.fill: parent
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: card.isOnline ? card.accentColor : Theme.inactive
                    strokeWidth: 2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin

                    PathPolyline {
                        path: card.sparklinePoints
                    }
                }
            }

            Text {
                visible: card.historySamples.length < 2
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 6
                text: "实时监测中"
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
    }

    expandedContent: Text {
        Layout.fillWidth: true
        text: "读数由传感器只读上报，不支持手动修改；趋势线仅记录本次运行期间的实际采样值。"
        font.pixelSize: Theme.fontCaption
        lineHeight: Theme.lineCaption
        lineHeightMode: Text.FixedHeight
        height: 16
        Layout.preferredHeight: 16
        verticalAlignment: Text.AlignVCenter
        font.features: ({ "tnum": 1 })
        color: Theme.textSecondary
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }
}
