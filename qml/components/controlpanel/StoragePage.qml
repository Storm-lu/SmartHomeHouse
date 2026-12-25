import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ScrollView {
    id: page
    property var backend: null

    signal result(string error)

    contentWidth: availableWidth
    clip: true

    ColumnLayout {
        width: page.availableWidth
        spacing: 8

        TextField {
            id: path
            Layout.fillWidth: true
            text: "smarthome.txt"
        }
        Button {
            text: "保存配置"
            onClicked: page.result(page.backend.save(path.text))
        }
        Button {
            text: "加载配置"
            onClicked: page.result(page.backend.load(path.text))
        }
        Button {
            Layout.topMargin: 24
            text: "退出程序"
            onClicked: Qt.quit()
        }
        Label {
            Layout.topMargin: 16
            Layout.fillWidth: true
            text: "日志文件：" + (page.backend ? page.backend.logFilePath : "")
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            opacity: 0.6
            font.pixelSize: 12
        }
    }
}
