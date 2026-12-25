pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Right-hand drawer for the whole smart-home application.
// All operations are kept inside this panel; its bottom row owns the room and
// whole-house light switches that were previously floating over the 3D scene.
Item {
    id: root
    anchors.fill: parent
    property var backend: null
    property string currentRoom: ""
    property string message: ""
    readonly property bool hasCurrentRoom: backend !== null && currentRoom !== ""
        && backend.rooms.some(room => room.name === currentRoom)

    function run(error) {
        message = error || "✓ 操作成功"
        hide.restart()
    }

    Timer {
        id: hide
        interval: 2500
        onTriggered: root.message = ""
    }

    Button {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 20
        text: "☰ 控制面板"
        onClicked: drawer.open()
    }

    Drawer {
        id: drawer
        edge: Qt.RightEdge
        width: 430
        height: root.height
        modal: false
        dim: false
        closePolicy: Popup.CloseOnEscape
        padding: 0

        palette.window: "#211a15"
        palette.windowText: "#f3e9d8"
        palette.base: "#30271f"
        palette.text: "#f3e9d8"
        palette.button: "#43362a"
        palette.buttonText: "#f3e9d8"
        palette.highlight: "#c8994a"
        palette.highlightedText: "#1b140f"
        palette.placeholderText: "#9d8f7c"
        palette.mid: "#6b5a47"
        palette.midlight: "#57483a"
        palette.dark: "#17120e"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: "控制面板"
                    font.bold: true
                    font.pixelSize: 22
                }
                Button {
                    text: "✕"
                    onClicked: drawer.close()
                }
            }

            TabBar {
                id: tabs
                Layout.fillWidth: true
                Repeater {
                    model: ["设备", "房间", "场景", "日志", "存储"]
                    TabButton {
                        required property string modelData
                        text: modelData
                    }
                }
            }

            StackLayout {
                currentIndex: tabs.currentIndex
                Layout.fillWidth: true
                Layout.fillHeight: true

                DevicePage {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    backend: root.backend
                    onResult: (error) => root.run(error)
                }
                RoomPage {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    backend: root.backend
                    onResult: (error) => root.run(error)
                }
                ScenePage {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    backend: root.backend
                    onResult: (error) => root.run(error)
                }
                LogPage {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    backend: root.backend
                }
                StoragePage {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    backend: root.backend
                    onResult: (error) => root.run(error)
                }
            }

            Label {
                Layout.fillWidth: true
                text: root.message
                color: "#e3b765"
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            RowLayout {
                Layout.fillWidth: true

                Button {
                    Layout.fillWidth: true
                    enabled: root.hasCurrentRoom
                    text: root.hasCurrentRoom ? root.currentRoom + " 开/关灯" : "先选择房间"
                    onClicked: root.run(root.backend.toggleRoomLight(root.currentRoom))
                }
                Button {
                    text: "全屋开启"
                    onClicked: root.run(root.backend.setAllPower(true))
                }
                Button {
                    text: "全屋关闭"
                    onClicked: root.run(root.backend.setAllPower(false))
                }
            }
        }
    }
}
