import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ScrollView {
    id: page
    property var backend: null
    property string statisticsText: ""

    contentWidth: availableWidth
    clip: true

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
        spacing: 8

        Label {
            text: "统计"
            font.bold: true
            font.pixelSize: 16
            color: "#e3b765"
        }
        Label {
            Layout.fillWidth: true
            text: page.statisticsText
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
        }

        Label {
            Layout.topMargin: 8
            text: "操作日志"
            font.bold: true
            font.pixelSize: 16
            color: "#e3b765"
        }
        Label {
            Layout.fillWidth: true
            text: page.backend ? page.backend.logs.slice(0, 100).join("\n") : ""
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            font.pixelSize: 12
        }
    }
}
