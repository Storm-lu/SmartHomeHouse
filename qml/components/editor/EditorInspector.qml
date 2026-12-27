pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

// Right-hand property inspector and live validation issue list, on the shared glass material.
GlassSurface {
    id: inspector
    width: 280
    cornerRadius: Theme.glassRadius
    tintOpacity: 0.72

    property var editor: null
    property SoundManager soundManager: null

    readonly property var sel: editor ? editor.selectedItem : ({})
    readonly property string itemType: sel && sel.itemType ? String(sel.itemType) : ""
    readonly property var issues: editor ? editor.validationIssues : []

    signal statusReported(string msg, bool isError)

    function apply(key, value) {
        if (!editor || !sel || !sel.id)
            return
        const err = editor.updateProperty(String(sel.id), key, value)
        if (err) {
            statusReported(err, true)
            if (soundManager)
                soundManager.play(SoundManager.Error)
        } else {
            statusReported("已更新属性", false)
            if (soundManager)
                soundManager.play(SoundManager.EditorPlace)
        }
    }

    Rectangle {
        anchors.left: parent.left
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
            width: inspector.width - Theme.space4 * 2
            x: Theme.space4
            spacing: Theme.space3

            Item { Layout.preferredHeight: Theme.space2 }

            Text {
                text: "属性检查器"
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

            // Empty selection hint
            Rectangle {
                visible: inspector.itemType === ""
                Layout.fillWidth: true
                implicitHeight: 84
                radius: Theme.radiusControl
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderSubtle

                Text {
                    anchors.centerIn: parent
                    width: parent.width - Theme.space4
                    text: "在左侧画布点击房间、墙体、门窗或设备以查看和编辑属性"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 32
                    Layout.preferredHeight: 32
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.textSecondary
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                    textFormat: Text.PlainText
                }
            }

            // Room inspector
            ColumnLayout {
                visible: inspector.itemType === "room"
                Layout.fillWidth: true
                spacing: Theme.space2

                Text { text: "房间名称"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                CockpitField {
                    id: roomNameInput
                    Layout.fillWidth: true
                    text: inspector.sel.name || ""
                    onEditingFinished: if (text !== (inspector.sel.name || "")) inspector.apply("name", text)
                }

                Text { text: "房间类型"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                CockpitCombo {
                    Layout.fillWidth: true
                    textRole: "label"
                    valueRole: "key"
                    model: inspector.editor ? inspector.editor.roomTypeOptions : []
                    currentIndex: {
                        const opts = inspector.editor ? inspector.editor.roomTypeOptions : []
                        for (let i = 0; i < opts.length; ++i) {
                            if (opts[i].key === String(inspector.sel.roomType || ""))
                                return i
                        }
                        return 0
                    }
                    onActivated: (idx) => {
                        const opts = inspector.editor ? inspector.editor.roomTypeOptions : []
                        if (idx >= 0 && idx < opts.length)
                            inspector.apply("roomType", opts[idx].key)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "宽度 (m)"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                        CockpitField {
                            Layout.fillWidth: true
                            text: inspector.sel.width !== undefined ? Number(inspector.sel.width).toFixed(1) : ""
                            onEditingFinished: inspector.apply("width", Number(text))
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "进深 (m)"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                        CockpitField {
                            Layout.fillWidth: true
                            text: inspector.sel.depth !== undefined ? Number(inspector.sel.depth).toFixed(1) : ""
                            onEditingFinished: inspector.apply("depth", Number(text))
                        }
                    }
                }

                Text {
                    text: "面积：" + (inspector.sel.area !== undefined ? Number(inspector.sel.area).toFixed(2) : "0") + " ㎡"
                    font.pixelSize: Theme.fontBody
                    lineHeight: Theme.lineBody
                    lineHeightMode: Text.FixedHeight
                    height: 17
                    Layout.preferredHeight: 17
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.accentCool
                    textFormat: Text.PlainText
                }

                Text { text: "地板颜色"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2
                    Repeater {
                        model: ["#c59f74", "#b8926a", "#9e7b56", "#d8d2c6", "#cfd6d8", "#c9b9a2"]
                        delegate: Rectangle {
                            id: swatch
                            required property string modelData
                            width: 30
                            height: 30
                            radius: 6
                            color: modelData
                            border.width: String(inspector.sel.floor || "").toLowerCase() === modelData.toLowerCase() ? 2 : 1
                            border.color: String(inspector.sel.floor || "").toLowerCase() === modelData.toLowerCase()
                                ? Theme.accentCool : Theme.borderSubtle
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: inspector.apply("floor", swatch.modelData)
                            }
                        }
                    }
                }
            }

            // Wall inspector
            ColumnLayout {
                visible: inspector.itemType === "wall"
                Layout.fillWidth: true
                spacing: Theme.space2

                Text {
                    text: "墙体长度：" + (inspector.sel.length !== undefined ? Number(inspector.sel.length).toFixed(2) : "0") + " m"
                    font.pixelSize: Theme.fontBody
                    lineHeight: Theme.lineBody
                    lineHeightMode: Text.FixedHeight
                    height: 17
                    Layout.preferredHeight: 17
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.accentCool
                    textFormat: Text.PlainText
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "墙厚 (m)"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                        CockpitField {
                            Layout.fillWidth: true
                            text: inspector.sel.thickness !== undefined ? Number(inspector.sel.thickness).toFixed(2) : "0.20"
                            onEditingFinished: inspector.apply("thickness", Number(text))
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "墙高 (m)"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                        CockpitField {
                            Layout.fillWidth: true
                            text: inspector.sel.height !== undefined ? Number(inspector.sel.height).toFixed(2) : "2.80"
                            onEditingFinished: inspector.apply("height", Number(text))
                        }
                    }
                }
            }

            // Opening (door / window) inspector
            ColumnLayout {
                visible: inspector.itemType === "opening"
                Layout.fillWidth: true
                spacing: Theme.space2

                Text {
                    text: (inspector.sel.kind === "window" ? "窗户" : "门") + "（" + String(inspector.sel.id || "") + "）"
                    font.pixelSize: Theme.fontBody
                    lineHeight: Theme.lineBody
                    lineHeightMode: Text.FixedHeight
                    height: 17
                    Layout.preferredHeight: 17
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.accentCool
                    textFormat: Text.PlainText
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "宽度 (m)"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                        CockpitField {
                            Layout.fillWidth: true
                            text: inspector.sel.width !== undefined ? Number(inspector.sel.width).toFixed(2) : ""
                            onEditingFinished: inspector.apply("width", Number(text))
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "高度 (m)"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                        CockpitField {
                            Layout.fillWidth: true
                            text: inspector.sel.height !== undefined ? Number(inspector.sel.height).toFixed(2) : ""
                            onEditingFinished: inspector.apply("height", Number(text))
                        }
                    }
                }

                ColumnLayout {
                    visible: inspector.sel.kind === "window"
                    Layout.fillWidth: true
                    spacing: 2
                    Text { text: "窗台高度 (m)"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                    CockpitField {
                        Layout.fillWidth: true
                        text: inspector.sel.sill !== undefined ? Number(inspector.sel.sill).toFixed(2) : "0.90"
                        onEditingFinished: inspector.apply("sill", Number(text))
                    }
                }

                Text { text: "沿墙偏移 (m)"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                CockpitField {
                    Layout.fillWidth: true
                    text: inspector.sel.offset !== undefined ? Number(inspector.sel.offset).toFixed(2) : ""
                    onEditingFinished: inspector.apply("offset", Number(text))
                }
            }

            // Device inspector
            ColumnLayout {
                visible: inspector.itemType === "device"
                Layout.fillWidth: true
                spacing: Theme.space2

                Text {
                    text: String(inspector.sel.deviceTypeLabel || "") + "（" + String(inspector.sel.id || "") + "）"
                    font.pixelSize: Theme.fontBody
                    lineHeight: Theme.lineBody
                    lineHeightMode: Text.FixedHeight
                    height: 17
                    Layout.preferredHeight: 17
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.accentLight
                    textFormat: Text.PlainText
                }

                Text { text: "设备名称"; font.pixelSize: Theme.fontCaption; lineHeight: Theme.lineCaption; lineHeightMode: Text.FixedHeight; height: 16; Layout.preferredHeight: 16; verticalAlignment: Text.AlignVCenter; font.features: ({ "tnum": 1 }); color: Theme.textSecondary; textFormat: Text.PlainText }
                CockpitField {
                    Layout.fillWidth: true
                    text: inspector.sel.name || ""
                    onEditingFinished: if (text !== (inspector.sel.name || "")) inspector.apply("name", text)
                }

                Text {
                    text: "所属房间：" + (inspector.sel.roomName ? String(inspector.sel.roomName) : "未在房间内")
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 16
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: inspector.sel.roomName ? Theme.textSecondary : Theme.alarmText
                    textFormat: Text.PlainText
                }
            }

            // Action buttons for selected item
            RowLayout {
                visible: inspector.itemType !== ""
                Layout.fillWidth: true
                spacing: Theme.space2

                CockpitButton {
                    visible: inspector.itemType !== "opening"
                    Layout.fillWidth: true
                    variant: "secondary"
                    iconPath: Icons.copy
                    text: "复制"
                    tooltipText: "复制选中元素 (Ctrl+D)"
                    onClicked: {
                        if (!inspector.editor)
                            return
                        const err = inspector.editor.duplicateSelected()
                        if (inspector.soundManager)
                            inspector.soundManager.play(err ? SoundManager.Error : SoundManager.EditorPlace)
                    }
                }

                CockpitButton {
                    Layout.fillWidth: true
                    variant: "danger"
                    iconPath: Icons.trash
                    text: "删除"
                    tooltipText: "删除选中元素 (Del)"
                    onClicked: {
                        if (!inspector.editor)
                            return
                        const err = inspector.editor.deleteSelected()
                        if (inspector.soundManager)
                            inspector.soundManager.play(err ? SoundManager.Error : SoundManager.EditorPlace)
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            // Validation checklist
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "布局校验"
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
                    text: inspector.issues.length === 0 ? "通过" : (inspector.issues.length + " 项提示")
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 16
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: inspector.issues.length === 0 ? Theme.accentSafe : Theme.alarmText
                    textFormat: Text.PlainText
                }
            }

            Text {
                visible: inspector.issues.length === 0
                text: "户型满足启用条件，保存后即可在主界面使用并自动生成 3D 模型。"
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                Layout.preferredHeight: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                color: Theme.textSecondary
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                textFormat: Text.PlainText
            }

            Repeater {
                model: inspector.issues
                delegate: Rectangle {
                    id: issueCard
                    required property var modelData
                    readonly property bool isErr: String(modelData.severity) === "error"
                    Layout.fillWidth: true
                    implicitHeight: issueText.implicitHeight + Theme.space2 * 2
                    radius: 8
                    color: isErr ? Theme.tintAlarm : Theme.tintLight
                    border.width: 1
                    border.color: isErr ? Theme.accentAlarm : Theme.accentLight

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (inspector.editor && issueCard.modelData.itemId)
                                inspector.editor.selectedId = String(issueCard.modelData.itemId)
                            if (inspector.soundManager)
                                inspector.soundManager.play(SoundManager.Click)
                        }
                    }

                    Text {
                        id: issueText
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Theme.space2
                        anchors.rightMargin: Theme.space2
                        text: String(issueCard.modelData.message)
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: 16
                        Layout.preferredHeight: 16
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        color: issueCard.isErr ? Theme.alarmText : Theme.accentLight
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                }
            }

            Item { Layout.preferredHeight: Theme.space4 }
        }
    }
}
