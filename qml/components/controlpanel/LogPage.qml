pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

// Real-data statistics, room active-device bar comparison chart and filterable operation logs.
ScrollView {
    id: page
    property var backend: null
    property SoundManager soundManager: null
    property string statisticsText: ""
    property string logFilter: "all"   // "all" | "error" | "scene"

    readonly property var rooms: backend ? backend.rooms : []
    readonly property var devices: backend ? backend.devices : []
    readonly property var logs: backend ? backend.logs : []
    readonly property var filteredLogs: {
        const base = logs.slice(0, 100)
        if (logFilter === "error")
            return base.filter(e => e.indexOf("错误") >= 0)
        if (logFilter === "scene")
            return base.filter(e => e.indexOf("场景") >= 0)
        return base
    }
    readonly property int activeCount: devices.filter(d => d.on).length
    readonly property int totalCount: devices.length
    readonly property int totalSceneRuns: {
        if (!backend)
            return 0
        let sum = 0
        for (let i = 0; i < backend.scenes.length; ++i)
            sum += backend.scenes[i].runs
        return sum
    }
    readonly property int maxRoomDevices: {
        let maxVal = 1
        for (let i = 0; i < rooms.length; ++i) {
            if (rooms[i].devices.length > maxVal)
                maxVal = rooms[i].devices.length
        }
        return maxVal
    }

    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    function refreshStatistics() {
        page.statisticsText = page.backend ? page.backend.statistics() : ""
    }

    Component.onCompleted: refreshStatistics()

    Connections {
        target: page.backend
        function onStateChanged() {
            page.refreshStatistics()
        }
    }

    ColumnLayout {
        width: page.availableWidth
        spacing: Theme.space3

        Item { Layout.preferredHeight: Theme.space1 }

        // Real KPI summary cards
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            spacing: Theme.space2

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 68
                radius: Theme.radiusControl
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderSubtle

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: page.activeCount + " / " + page.totalCount
                        font.pixelSize: Theme.fontMetric
                        lineHeight: Theme.lineMetric
                        lineHeightMode: Text.FixedHeight
                        height: 25
                        Layout.preferredHeight: 25
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Bold
                        color: Theme.accentLight
                        textFormat: Text.PlainText
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "开启 / 总设备"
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

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 68
                radius: Theme.radiusControl
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderSubtle

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: String(page.totalSceneRuns)
                        font.pixelSize: Theme.fontMetric
                        lineHeight: Theme.lineMetric
                        lineHeightMode: Text.FixedHeight
                        height: 25
                        Layout.preferredHeight: 25
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Bold
                        color: Theme.accentCool
                        textFormat: Text.PlainText
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "场景执行次数"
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
        }

        // Real bar comparison chart: active devices by room
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            implicitHeight: chartCol.implicitHeight + Theme.space4 * 2
            radius: Theme.radiusCard
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: chartCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.space4
                spacing: Theme.space2

                Text {
                    text: "各房间开启设备对比"
                    font.pixelSize: Theme.fontSection
                    lineHeight: Theme.lineSection
                    lineHeightMode: Text.FixedHeight
                    height: 20
                    Layout.preferredHeight: 20
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    font.weight: Font.Medium
                    color: Theme.textPrimary
                    textFormat: Text.PlainText
                }

                Repeater {
                    model: page.rooms
                    delegate: RowLayout {
                        id: barRow
                        required property var modelData
                        readonly property int active: modelData.devices.filter(d => d.on).length
                        readonly property int total: modelData.devices.length

                        Layout.fillWidth: true
                        spacing: Theme.space2

                        Text {
                            Layout.preferredWidth: 56
                            text: barRow.modelData.name
                            font.pixelSize: Theme.fontCaption
                            lineHeight: Theme.lineCaption
                            lineHeightMode: Text.FixedHeight
                            height: 16
                            Layout.preferredHeight: 16
                            verticalAlignment: Text.AlignVCenter
                            font.features: ({ "tnum": 1 })
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 12
                            radius: 6
                            color: Theme.inputBg

                            // Room capacity bar
                            Rectangle {
                                width: parent.width * (barRow.total / page.maxRoomDevices)
                                height: parent.height
                                radius: 6
                                color: Theme.withAlpha(Theme.borderStrong, 0.5)
                            }

                            // Active device bar
                            Rectangle {
                                width: barRow.total > 0
                                    ? parent.width * (barRow.active / page.maxRoomDevices)
                                    : 0
                                height: parent.height
                                radius: 6
                                color: barRow.active > 0 ? Theme.accentCool : Theme.inactive

                                Behavior on width {
                                    NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve }
                                }
                            }
                        }

                        Text {
                            Layout.preferredWidth: 42
                            horizontalAlignment: Text.AlignRight
                            text: barRow.active + "/" + barRow.total
                            font.pixelSize: Theme.fontCaption
                            lineHeight: Theme.lineCaption
                            lineHeightMode: Text.FixedHeight
                            height: 16
                            Layout.preferredHeight: 16
                            verticalAlignment: Text.AlignVCenter
                            font.features: ({ "tnum": 1 })
                            color: barRow.active > 0 ? Theme.textPrimary : Theme.textSecondary
                            textFormat: Text.PlainText
                        }
                    }
                }
            }
        }

        // Operation log feed
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            implicitHeight: logCol.implicitHeight + Theme.space4 * 2
            radius: Theme.radiusCard
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: logCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.space4
                spacing: Theme.space2

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "操作日志"
                        font.pixelSize: Theme.fontSection
                        lineHeight: Theme.lineSection
                        lineHeightMode: Text.FixedHeight
                        height: 20
                        Layout.preferredHeight: 20
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                        textFormat: Text.PlainText
                    }
                    Text {
                        text: page.filteredLogs.length + " 条"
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

                // Category filter chips
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    Repeater {
                        model: [
                            { key: "all", label: "全部" },
                            { key: "scene", label: "场景" },
                            { key: "error", label: "错误" }
                        ]
                        delegate: CockpitButton {
                            id: fBtn
                            required property var modelData
                            Layout.fillWidth: true
                            variant: "chip"
                            text: modelData.label
                            active: page.logFilter === modelData.key
                            accentColor: modelData.key === "error" ? Theme.accentAlarm : Theme.accentCool
                            onClicked: {
                                page.logFilter = fBtn.modelData.key
                                if (page.soundManager)
                                    page.soundManager.play(SoundManager.Click)
                            }
                        }
                    }
                }

                Text {
                    visible: page.filteredLogs.length === 0
                    text: page.logFilter === "all" ? "暂无操作记录" : "当前筛选下暂无记录"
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

                Repeater {
                    model: page.filteredLogs
                    delegate: Rectangle {
                        id: entryBox
                        required property string modelData
                        readonly property bool isError: modelData.indexOf("错误") >= 0

                        Layout.fillWidth: true
                        implicitHeight: entryText.implicitHeight + Theme.space2 * 2
                        radius: Theme.space2
                        color: isError ? Theme.tintAlarm : Theme.inputBg

                        Text {
                            id: entryText
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Theme.space2
                            anchors.rightMargin: Theme.space2
                            text: entryBox.modelData
                            font.pixelSize: Theme.fontCaption
                            lineHeight: Theme.lineCaption
                            lineHeightMode: Text.FixedHeight
                            height: 16
                            Layout.preferredHeight: 16
                            verticalAlignment: Text.AlignVCenter
                            font.features: ({ "tnum": 1 })
                            color: entryBox.isError ? Theme.alarmText : Theme.textPrimary
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }
                    }
                }
            }
        }

        Item { Layout.preferredHeight: Theme.space2 }
    }
}
