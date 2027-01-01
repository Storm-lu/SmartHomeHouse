pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "../components/common"

// Storage & configuration section (embedded in Settings -> 配置存储).
ColumnLayout {
    id: page
    property var backend: null
    property SoundManager soundManager: null
    property var storage: null

    signal result(string error, string message)

    spacing: Theme.space3

    function finish(error, okSound, okMessage) {
        if (soundManager) {
            if (error)
                soundManager.play(SoundManager.Error)
            else if (okSound !== undefined)
                soundManager.play(okSound)
        }
        page.result(error, okMessage || "")
    }

    function resolvePath(text) {
        const raw = text.trim()
        if (raw === "")
            return ""
        return page.storage ? page.storage.resolvePath(raw) : raw
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: storageCol.implicitHeight + Theme.space4 * 2
        radius: Theme.radiusCard
        color: Theme.cardBg
        border.width: 1
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: storageCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.space4
            spacing: Theme.space3

            Text {
                text: "配置文件（JSON 格式）"
                font.pixelSize: Theme.fontSection
                lineHeight: Theme.lineSection
                lineHeightMode: Text.FixedHeight
                Layout.preferredHeight: Theme.lineSection
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                font.weight: Font.Medium
                color: Theme.textPrimary
                textFormat: Text.PlainText
            }

            CockpitField {
                id: pathField
                Layout.fillWidth: true
                leadingIcon: Icons.folder
                text: "smarthome.txt"
                placeholderText: "配置文件路径，如 smarthome.txt"
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                CockpitButton {
                    Layout.fillWidth: true
                    variant: "primary"
                    accentColor: Theme.accentCool
                    iconPath: Icons.save
                    text: "保存配置"
                    tooltipText: "将房间、设备与场景保存为 JSON 文件"
                    onClicked: page.finish(
                        page.backend.save(page.resolvePath(pathField.text)),
                        SoundManager.Success,
                        "配置已保存至 " + pathField.text
                    )
                }

                CockpitButton {
                    Layout.fillWidth: true
                    variant: "secondary"
                    iconPath: Icons.folder
                    text: "加载配置"
                    tooltipText: "读取并校验配置文件，失败时保留当前状态"
                    onClicked: page.finish(
                        page.backend.load(page.resolvePath(pathField.text)),
                        SoundManager.Success,
                        "已加载配置 " + pathField.text
                    )
                }
            }

            Text {
                Layout.fillWidth: true
                text: "日志文件路径：" + (page.backend ? page.backend.logFilePath : "")
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                color: Theme.textSecondary
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }
}
