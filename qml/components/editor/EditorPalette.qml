pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

// Left tool palette for the 2D floor-plan editor, on the shared glass material.
GlassSurface {
    id: palette
    width: 176
    cornerRadius: Theme.glassRadius
    tintOpacity: 0.72

    property var editor: null
    property SoundManager soundManager: null

    readonly property string activeTool: editor ? editor.activeTool : "select"

    function pickTool(toolKey) {
        if (!editor)
            return
        editor.activeTool = toolKey
        if (soundManager)
            soundManager.play(SoundManager.Click)
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Theme.borderSubtle
    }

    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            width: palette.width
            spacing: Theme.space2

            Item { Layout.preferredHeight: Theme.space2 }

            Text {
                Layout.leftMargin: Theme.space3
                text: "设计工具"
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                Layout.preferredHeight: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                font.weight: Font.Medium
                color: Theme.textSecondary
                textFormat: Text.PlainText
            }

            Repeater {
                model: [
                    { key: "select", label: "选择 / 移动", icon: Icons.cursor },
                    { key: "room", label: "房间区域", icon: Icons.room },
                    { key: "wall", label: "墙壁", icon: Icons.wall },
                    { key: "door", label: "门", icon: Icons.door },
                    { key: "window", label: "窗户", icon: Icons.windowPane },
                    { key: "device", label: "智能设备", icon: Icons.tabDevices }
                ]
                delegate: CockpitButton {
                    id: tBtn
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.space2
                    Layout.rightMargin: Theme.space2
                    variant: "chip"
                    iconPath: modelData.icon
                    text: modelData.label
                    active: palette.activeTool === modelData.key
                    accentColor: Theme.accentCool
                    onClicked: palette.pickTool(tBtn.modelData.key)
                }
            }

            // Room type selector when Room tool is active
            ColumnLayout {
                visible: palette.activeTool === "room"
                Layout.fillWidth: true
                Layout.topMargin: Theme.space2
                spacing: Theme.space1

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.leftMargin: Theme.space3
                    Layout.rightMargin: Theme.space3
                    color: Theme.borderSubtle
                }

                Text {
                    Layout.leftMargin: Theme.space3
                    Layout.topMargin: Theme.space1
                    text: "房间类型"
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
                    model: palette.editor ? palette.editor.roomTypeOptions : []
                    delegate: CockpitButton {
                        id: rtBtn
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.space2
                        Layout.rightMargin: Theme.space2
                        variant: "ghost"
                        text: String(modelData.label)
                        active: palette.editor && palette.editor.pendingRoomType === String(modelData.key)
                        accentColor: Theme.accentLight
                        onClicked: {
                            if (palette.editor)
                                palette.editor.pendingRoomType = String(rtBtn.modelData.key)
                            if (palette.soundManager)
                                palette.soundManager.play(SoundManager.Click)
                        }
                    }
                }
            }

            // Device type selector when Device tool is active
            ColumnLayout {
                visible: palette.activeTool === "device"
                Layout.fillWidth: true
                Layout.topMargin: Theme.space2
                spacing: Theme.space1

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.leftMargin: Theme.space3
                    Layout.rightMargin: Theme.space3
                    color: Theme.borderSubtle
                }

                Text {
                    Layout.leftMargin: Theme.space3
                    Layout.topMargin: Theme.space1
                    text: "设备类型"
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
                    model: palette.editor ? palette.editor.deviceTypeOptions : []
                    delegate: CockpitButton {
                        id: dtBtn
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.space2
                        Layout.rightMargin: Theme.space2
                        variant: "ghost"
                        iconPath: Icons.forDeviceType(String(modelData.key))
                        text: String(modelData.label)
                        active: palette.editor && palette.editor.pendingDeviceType === String(modelData.key)
                        accentColor: Theme.accentLight
                        onClicked: {
                            if (palette.editor)
                                palette.editor.pendingDeviceType = String(dtBtn.modelData.key)
                            if (palette.soundManager)
                                palette.soundManager.play(SoundManager.Click)
                        }
                    }
                }
            }

            Item { Layout.preferredHeight: Theme.space4 }
        }
    }
}
