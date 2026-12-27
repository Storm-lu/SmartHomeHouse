pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

// "我的房屋" modal dialog listing the read-only default house and user's saved houses.
Item {
    id: dialog
    anchors.fill: parent
    visible: false
    z: 600

    property var library: null
    property SoundManager soundManager: null

    property string statusMessage: ""
    property bool statusError: false
    property string newHouseName: ""
    property string pendingRenameId: ""
    property string pendingDeleteId: ""
    property string exportHouseId: ""

    signal editRequested(string houseId)
    signal newHouseEditRequested(string houseName)
    signal houseActivated(string houseId)

    function open() {
        statusMessage = ""
        statusError = false
        pendingRenameId = ""
        pendingDeleteId = ""
        if (library)
            library.refresh()
        visible = true
    }

    function close() {
        visible = false
        pendingRenameId = ""
        pendingDeleteId = ""
    }

    function clickCue() {
        if (soundManager)
            soundManager.play(SoundManager.Click)
    }

    function notify(err, okMsg) {
        if (err && err !== "") {
            statusMessage = err
            statusError = true
            if (soundManager)
                soundManager.play(SoundManager.Error)
        } else {
            statusMessage = okMsg || ""
            statusError = false
            if (soundManager)
                soundManager.play(SoundManager.Success)
        }
    }

    FileDialog {
        id: importFileDialog
        title: "导入房屋 JSON 文件"
        nameFilters: ["JSON 房屋文件 (*.json)", "所有文件 (*)"]
        fileMode: FileDialog.OpenFile
        onAccepted: {
            if (!dialog.library)
                return
            const err = dialog.library.importHouse(selectedFile.toString())
            dialog.notify(err, "已导入房屋配置")
        }
    }

    FileDialog {
        id: exportFileDialog
        title: "导出房屋 JSON 文件"
        nameFilters: ["JSON 房屋文件 (*.json)"]
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        onAccepted: {
            if (!dialog.library || dialog.exportHouseId === "")
                return
            const err = dialog.library.exportHouse(dialog.exportHouseId, selectedFile.toString())
            dialog.notify(err, "已导出房屋 JSON 文件")
            dialog.exportHouseId = ""
        }
    }

    // Dim backdrop
    Rectangle {
        anchors.fill: parent
        color: Theme.overlayDim

        MouseArea {
            anchors.fill: parent
            onClicked: {
                dialog.close()
                dialog.clickCue()
            }
        }
    }

    // Center card (the app's floating dialog surface uses the shared glass material)
    GlassSurface {
        anchors.centerIn: parent
        width: Math.min(parent.width - (Theme.space6 + Theme.windowContentRightInset) * 2, 680)
        height: Math.min(parent.height - Theme.space6 * 2, 560)
        cornerRadius: Theme.glassRadius
        tintOpacity: 0.72

        // Swallow clicks inside the card
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.space5
            spacing: Theme.space3

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                SvgIcon {
                    pathData: Icons.room
                    size: 22
                    color: Theme.accentCool
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: "我的房屋"
                        font.pixelSize: Theme.fontTitle
                        lineHeight: Theme.lineTitle
                        lineHeightMode: Text.FixedHeight
                        height: 25
                        Layout.preferredHeight: 25
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                        textFormat: Text.PlainText
                    }

                    Text {
                        text: "创建 2D 平面图并自动生成 3D 房屋；启动时始终默认显示示范户型"
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: 16
                        Layout.preferredHeight: 16
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        color: Theme.textSecondary
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                    }
                }

                CockpitButton {
                    variant: "ghost"
                    iconPath: Icons.close
                    tooltipText: "关闭"
                    onClicked: {
                        dialog.close()
                        dialog.clickCue()
                    }
                }
            }

            // Create / Import bar
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space2

                CockpitField {
                    id: createNameField
                    Layout.fillWidth: true
                    placeholderText: "输入新房屋名称（例如 我的两居室）"
                }

                CockpitButton {
                    variant: "primary"
                    accentColor: Theme.accentCool
                    iconPath: Icons.plus
                    text: "新建并编辑"
                    tooltipText: "创建空白房屋并进入 2D 平面图编辑器"
                    onClicked: {
                        const name = createNameField.text.trim() || "我的新家"
                        createNameField.text = ""
                        dialog.close()
                        dialog.clickCue()
                        dialog.newHouseEditRequested(name)
                    }
                }

                CockpitButton {
                    variant: "secondary"
                    iconPath: Icons.upload
                    text: "导入"
                    tooltipText: "从本地 JSON 文件导入房屋"
                    onClicked: {
                        dialog.clickCue()
                        importFileDialog.open()
                    }
                }
            }

            // Inline status banner
            GlassSurface {
                visible: dialog.statusMessage !== ""
                Layout.fillWidth: true
                implicitHeight: statusText.implicitHeight + Theme.space2 * 2
                cornerRadius: Theme.radiusControl
                tintOpacity: 0.72
                shadowBlur: 14
                shadowOpacity: 0.2
                borderColor: dialog.statusError ? Theme.accentAlarm : Theme.accentSafe

                Text {
                    id: statusText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space3
                    text: dialog.statusMessage
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 16
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: dialog.statusError ? Theme.alarmText : Theme.textPrimary
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }

            // House list
            ListView {
                id: houseList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.space2
                model: dialog.library ? dialog.library.houses : []

                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                delegate: Rectangle {
                    id: itemCard
                    required property var modelData
                    readonly property bool isBuiltIn: Boolean(modelData.builtIn)
                    readonly property bool isActive: Boolean(modelData.active)
                    readonly property bool isValid: Boolean(modelData.valid)
                    readonly property bool renaming: dialog.pendingRenameId === String(modelData.id)
                    readonly property bool deleting: dialog.pendingDeleteId === String(modelData.id)

                    width: houseList.width
                    implicitHeight: cardCol.implicitHeight + Theme.space3 * 2
                    radius: Theme.radiusControl
                    color: isActive ? Theme.elevatedBg : Theme.cardBg
                    border.width: 1
                    border.color: deleting
                        ? Theme.accentAlarm
                        : (isActive ? Theme.accentCool : (isValid ? Theme.borderSubtle : Theme.accentAlarm))

                    ColumnLayout {
                        id: cardCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.space3
                        spacing: Theme.space2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.space2

                            SvgIcon {
                                pathData: itemCard.isBuiltIn ? Icons.sceneHome : Icons.room
                                size: 20
                                color: itemCard.isActive ? Theme.accentCool : Theme.textSecondary
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    spacing: Theme.space2

                                    Text {
                                        text: String(itemCard.modelData.name)
                                        font.pixelSize: Theme.fontSection
                                        lineHeight: Theme.lineSection
                                        lineHeightMode: Text.FixedHeight
                                        height: 20
                                        Layout.preferredHeight: 20
                                        verticalAlignment: Text.AlignVCenter
                                        font.features: ({ "tnum": 1 })
                                        font.weight: Font.Medium
                                        color: Theme.textPrimary
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }

                                    Rectangle {
                                        visible: itemCard.isBuiltIn
                                        implicitWidth: builtInLbl.implicitWidth + 12
                                        implicitHeight: 22
                                        radius: Theme.radiusPill
                                        color: Theme.tintCool

                                        Text {
                                            id: builtInLbl
                                            anchors.centerIn: parent
                                            text: "内置"
                                            font.pixelSize: Theme.fontCaption
                                            lineHeight: Theme.lineCaption
                                            lineHeightMode: Text.FixedHeight
                                            height: 16
                                            Layout.preferredHeight: 16
                                            verticalAlignment: Text.AlignVCenter
                                            font.features: ({ "tnum": 1 })
                                            color: Theme.accentCool
                                            textFormat: Text.PlainText
                                        }
                                    }

                                    Rectangle {
                                        visible: itemCard.isActive
                                        implicitWidth: activeLbl.implicitWidth + 12
                                        implicitHeight: 22
                                        radius: Theme.radiusPill
                                        color: Theme.tintSafe

                                        Text {
                                            id: activeLbl
                                            anchors.centerIn: parent
                                            text: "使用中"
                                            font.pixelSize: Theme.fontCaption
                                            lineHeight: Theme.lineCaption
                                            lineHeightMode: Text.FixedHeight
                                            height: 16
                                            Layout.preferredHeight: 16
                                            verticalAlignment: Text.AlignVCenter
                                            font.features: ({ "tnum": 1 })
                                            color: Theme.accentSafe
                                            textFormat: Text.PlainText
                                        }
                                    }
                                }

                                Text {
                                    text: itemCard.isValid
                                        ? (String(itemCard.modelData.roomCount) + " 个房间 · "
                                            + String(itemCard.modelData.deviceCount) + " 台设备 · "
                                            + String(itemCard.modelData.updatedAt))
                                        : ("文件异常：" + String(itemCard.modelData.errorMessage))
                                    font.pixelSize: Theme.fontCaption
                                    lineHeight: Theme.lineCaption
                                    lineHeightMode: Text.FixedHeight
                                    height: 16
                                    Layout.preferredHeight: 16
                                    verticalAlignment: Text.AlignVCenter
                                    font.features: ({ "tnum": 1 })
                                    color: itemCard.isValid ? Theme.textSecondary : Theme.alarmText
                                    wrapMode: Text.Wrap
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                }
                            }
                        }

                        // Normal action buttons
                        RowLayout {
                            visible: !itemCard.renaming && !itemCard.deleting
                            Layout.fillWidth: true
                            spacing: Theme.space2

                            CockpitButton {
                                variant: itemCard.isActive ? "secondary" : "primary"
                                accentColor: Theme.accentSafe
                                iconPath: Icons.check
                                text: itemCard.isActive ? "当前使用" : "使用"
                                enabled: itemCard.isValid && !itemCard.isActive
                                onClicked: {
                                    if (!dialog.library)
                                        return
                                    const err = dialog.library.selectHouse(String(itemCard.modelData.id))
                                    if (err) {
                                        dialog.notify(err)
                                        return
                                    }
                                    dialog.notify("", "已切换至「" + String(itemCard.modelData.name) + "」")
                                    dialog.houseActivated(String(itemCard.modelData.id))
                                    dialog.close()
                                }
                            }

                            CockpitButton {
                                visible: !itemCard.isBuiltIn && itemCard.isValid
                                variant: "secondary"
                                iconPath: Icons.edit
                                text: "编辑"
                                onClicked: {
                                    const hid = String(itemCard.modelData.id)
                                    dialog.close()
                                    dialog.clickCue()
                                    dialog.editRequested(hid)
                                }
                            }

                            CockpitButton {
                                visible: !itemCard.isBuiltIn && itemCard.isValid
                                variant: "ghost"
                                text: "重命名"
                                onClicked: {
                                    dialog.pendingRenameId = String(itemCard.modelData.id)
                                    renameField.text = String(itemCard.modelData.name)
                                    dialog.clickCue()
                                }
                            }

                            CockpitButton {
                                visible: !itemCard.isBuiltIn && itemCard.isValid
                                variant: "ghost"
                                iconPath: Icons.copy
                                tooltipText: "复制房屋"
                                onClicked: {
                                    if (!dialog.library)
                                        return
                                    const err = dialog.library.duplicateHouse(String(itemCard.modelData.id))
                                    dialog.notify(err, "已复制房屋")
                                }
                            }

                            CockpitButton {
                                visible: !itemCard.isBuiltIn && itemCard.isValid
                                variant: "ghost"
                                iconPath: Icons.download
                                tooltipText: "导出为 JSON 文件"
                                onClicked: {
                                    dialog.exportHouseId = String(itemCard.modelData.id)
                                    dialog.clickCue()
                                    exportFileDialog.open()
                                }
                            }

                            Item { Layout.fillWidth: true }

                            CockpitButton {
                                visible: !itemCard.isBuiltIn
                                variant: "danger"
                                iconPath: Icons.trash
                                tooltipText: "删除房屋"
                                onClicked: {
                                    dialog.pendingDeleteId = String(itemCard.modelData.id)
                                    dialog.clickCue()
                                }
                            }
                        }

                        // Rename inline row
                        RowLayout {
                            visible: itemCard.renaming
                            Layout.fillWidth: true
                            spacing: Theme.space2

                            CockpitField {
                                id: renameField
                                Layout.fillWidth: true
                                placeholderText: "输入新名称"
                            }

                            CockpitButton {
                                variant: "primary"
                                accentColor: Theme.accentCool
                                text: "保存"
                                onClicked: {
                                    if (!dialog.library)
                                        return
                                    const err = dialog.library.renameHouse(String(itemCard.modelData.id), renameField.text)
                                    dialog.pendingRenameId = ""
                                    dialog.notify(err, "房屋已重命名")
                                }
                            }

                            CockpitButton {
                                variant: "secondary"
                                text: "取消"
                                onClicked: {
                                    dialog.pendingRenameId = ""
                                    dialog.clickCue()
                                }
                            }
                        }

                        // Delete confirmation row
                        RowLayout {
                            visible: itemCard.deleting
                            Layout.fillWidth: true
                            spacing: Theme.space2

                            Text {
                                Layout.fillWidth: true
                                text: "确定永久删除「" + String(itemCard.modelData.name) + "」吗？"
                                font.pixelSize: Theme.fontCaption
                                lineHeight: Theme.lineCaption
                                lineHeightMode: Text.FixedHeight
                                height: 16
                                Layout.preferredHeight: 16
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                color: Theme.alarmText
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }

                            CockpitButton {
                                variant: "secondary"
                                text: "取消"
                                onClicked: {
                                    dialog.pendingDeleteId = ""
                                    dialog.clickCue()
                                }
                            }

                            CockpitButton {
                                variant: "danger"
                                text: "确认删除"
                                onClicked: {
                                    if (!dialog.library)
                                        return
                                    const err = dialog.library.deleteHouse(String(itemCard.modelData.id))
                                    dialog.pendingDeleteId = ""
                                    dialog.notify(err, "已删除房屋")
                                }
                            }
                        }
                    }
                }
            }

            // Footer hint
            Text {
                Layout.fillWidth: true
                text: "存储位置：" + (dialog.library ? dialog.library.housesDirectory : "")
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                Layout.preferredHeight: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                color: Theme.textSecondary
                elide: Text.ElideMiddle
                textFormat: Text.PlainText
            }
        }
    }
}
