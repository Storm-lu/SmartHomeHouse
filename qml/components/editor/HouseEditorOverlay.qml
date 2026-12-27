pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "../common"
import "../customhouse"

// Dedicated full-screen house editor overlay hiding the right control drawer.
// Supports 2D floor-plan drafting, instant 3D preview, undo/redo, draft recovery,
// and Save / Don't Save / Cancel prompt on exit with unsaved changes.
Rectangle {
    id: overlay
    anchors.fill: parent
    color: Theme.panelSolid
    visible: editor && editor.active
    z: 700
    focus: visible

    property var editor: null
    property SoundManager soundManager: null

    property bool preview3d: false
    property bool exitConfirmVisible: false
    property string bannerText: ""
    property bool bannerError: false

    signal exitCompleted(string houseId)

    function showBanner(msg, isErr) {
        bannerText = msg
        bannerError = isErr
        bannerTimer.restart()
    }

    function requestExit() {
        if (editor && editor.dirty) {
            exitConfirmVisible = true
            return
        }
        finishExit()
    }

    function finishExit() {
        const hid = editor ? editor.houseId : ""
        exitConfirmVisible = false
        preview3d = false
        if (editor)
            editor.closeEditor()
        exitCompleted(hid)
    }

    function cue(id) {
        if (soundManager)
            soundManager.play(id)
    }

    function runUndo() {
        if (editor && editor.canUndo) {
            editor.undo()
            cue(SoundManager.EditorUndo)
        }
    }

    function runRedo() {
        if (editor && editor.canRedo) {
            editor.redo()
            cue(SoundManager.EditorUndo)
        }
    }

    function runSave() {
        if (!editor)
            return ""
        const err = editor.save()
        cue(err ? SoundManager.Error : SoundManager.Success)
        return err
    }

    Connections {
        target: overlay.editor
        function onStatusMessage(message, isError) {
            overlay.showBanner(message, isError)
        }
    }

    Timer {
        id: bannerTimer
        interval: 3200
        onTriggered: overlay.bannerText = ""
    }

    // Keyboard shortcuts
    Shortcut { sequence: "Ctrl+Z"; enabled: overlay.visible; onActivated: overlay.runUndo() }
    Shortcut { sequence: "Ctrl+Y"; enabled: overlay.visible; onActivated: overlay.runRedo() }
    Shortcut { sequence: "Ctrl+S"; enabled: overlay.visible; onActivated: overlay.runSave() }
    Shortcut {
        sequence: "Ctrl+D"
        enabled: overlay.visible
        onActivated: {
            if (!overlay.editor)
                return
            const err = overlay.editor.duplicateSelected()
            overlay.cue(err ? SoundManager.Error : SoundManager.EditorPlace)
        }
    }
    Shortcut {
        sequence: "Delete"
        enabled: overlay.visible
        onActivated: {
            if (!overlay.editor)
                return
            const err = overlay.editor.deleteSelected()
            overlay.cue(err ? SoundManager.Error : SoundManager.EditorPlace)
        }
    }
    Shortcut {
        sequence: "Escape"
        enabled: overlay.visible
        onActivated: {
            if (overlay.exitConfirmVisible) {
                overlay.exitConfirmVisible = false
                overlay.cue(SoundManager.Click)
            } else if (overlay.editor && overlay.editor.cancelPendingOperation()) {
                overlay.cue(SoundManager.Click)
            }
        }
    }
    Shortcut { sequence: "Left"; enabled: overlay.visible && !overlay.preview3d; onActivated: if (overlay.editor) overlay.editor.nudgeSelected(-0.1, 0) }
    Shortcut { sequence: "Right"; enabled: overlay.visible && !overlay.preview3d; onActivated: if (overlay.editor) overlay.editor.nudgeSelected(0.1, 0) }
    Shortcut { sequence: "Up"; enabled: overlay.visible && !overlay.preview3d; onActivated: if (overlay.editor) overlay.editor.nudgeSelected(0, -0.1) }
    Shortcut { sequence: "Down"; enabled: overlay.visible && !overlay.preview3d; onActivated: if (overlay.editor) overlay.editor.nudgeSelected(0, 0.1) }

    Keys.onPressed: (e) => {
        if (e.key === Qt.Key_Space)
            editorCanvas.spaceHeld = true
    }
    Keys.onReleased: (e) => {
        if (e.key === Qt.Key_Space)
            editorCanvas.spaceHeld = false
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── Top Bar ─────────────────────────────────────────────────────────
        GlassSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            cornerRadius: Theme.glassRadius
            tintOpacity: 0.66

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space4
                anchors.rightMargin: Theme.space4 + Theme.windowContentRightInset
                spacing: Theme.space2

                SvgIcon {
                    pathData: Icons.edit
                    size: 18
                    color: Theme.accentCool
                }

                CockpitField {
                    Layout.preferredWidth: 220
                    text: overlay.editor ? overlay.editor.houseName : ""
                    placeholderText: "房屋名称"
                    onEditingFinished: {
                        if (overlay.editor && text.trim() !== "" && text !== overlay.editor.houseName)
                            overlay.editor.renameHouse(text)
                    }
                }

                Text {
                    visible: overlay.editor && overlay.editor.dirty
                    text: "· 未保存"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 16
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.accentLight
                    textFormat: Text.PlainText
                }

                Item { Layout.fillWidth: true }

                CockpitButton {
                    variant: "ghost"
                    iconPath: Icons.undo
                    text: "撤销"
                    enabled: overlay.editor && overlay.editor.canUndo
                    tooltipText: overlay.editor && overlay.editor.canUndo
                        ? ("撤销：" + overlay.editor.undoDescription + " (Ctrl+Z)") : "无可撤销操作"
                    onClicked: overlay.runUndo()
                }

                CockpitButton {
                    variant: "ghost"
                    iconPath: Icons.redo
                    text: "重做"
                    enabled: overlay.editor && overlay.editor.canRedo
                    tooltipText: overlay.editor && overlay.editor.canRedo
                        ? ("重做：" + overlay.editor.redoDescription + " (Ctrl+Y)") : "无可重做操作"
                    onClicked: overlay.runRedo()
                }

                CockpitButton {
                    variant: "chip"
                    iconPath: overlay.preview3d ? Icons.view2d : Icons.view3d
                    text: overlay.preview3d ? "返回 2D 编辑" : "3D 预览"
                    active: overlay.preview3d
                    accentColor: Theme.accentCool
                    onClicked: {
                        overlay.preview3d = !overlay.preview3d
                        if (overlay.preview3d)
                            editorPreview3d.frameAll()
                        if (overlay.soundManager)
                            overlay.soundManager.play(SoundManager.ViewSwitch)
                    }
                }

                CockpitButton {
                    variant: "primary"
                    accentColor: Theme.accentSafe
                    iconPath: Icons.save
                    text: "保存"
                    tooltipText: "保存房屋配置 (Ctrl+S)"
                    onClicked: {
                        overlay.runSave()
                    }
                }

                CockpitButton {
                    variant: "secondary"
                    iconPath: Icons.exit
                    text: "退出"
                    onClicked: {
                        overlay.cue(SoundManager.Click)
                        overlay.requestExit()
                    }
                }
            }
        }

        // Draft recovery banner
        GlassSurface {
            visible: overlay.editor && overlay.editor.hasDraftRecovery
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            cornerRadius: Theme.glassRadius
            tintOpacity: 0.68
            borderColor: Theme.accentLight
            highlightColor: Theme.withAlpha(Theme.accentLight, 0.55)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space4
                anchors.rightMargin: Theme.space4
                spacing: Theme.space2

                Text {
                    Layout.fillWidth: true
                    text: "检测到上次未保存的自动恢复草稿，是否恢复？"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 16
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.accentLight
                    textFormat: Text.PlainText
                }

                CockpitButton {
                    variant: "primary"
                    accentColor: Theme.accentLight
                    text: "恢复草稿"
                    onClicked: {
                        if (!overlay.editor)
                            return
                        const err = overlay.editor.restoreDraft()
                        overlay.cue(err ? SoundManager.Error : SoundManager.Success)
                    }
                }

                CockpitButton {
                    variant: "ghost"
                    text: "忽略"
                    onClicked: {
                        if (overlay.editor)
                            overlay.editor.discardDraft()
                        overlay.cue(SoundManager.Click)
                    }
                }
            }
        }

        // ── Main Workspace (Left Palette + Center Canvas/3D + Right Inspector) ──
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            EditorPalette {
                Layout.fillHeight: true
                editor: overlay.editor
                soundManager: overlay.soundManager
                visible: !overlay.preview3d
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                EditorCanvas2D {
                    id: editorCanvas
                    anchors.fill: parent
                    visible: !overlay.preview3d
                    editor: overlay.editor
                    soundManager: overlay.soundManager
                    onStatusReported: (msg, isErr) => overlay.showBanner(msg, isErr)
                }

                CustomHouseScene3D {
                    id: editorPreview3d
                    visible: overlay.preview3d
                    layout: overlay.editor ? overlay.editor.layout : ({})
                    night: true
                    tall: false
                    interactiveCamera: true
                }

                // Inline status toast at bottom center of canvas
                GlassSurface {
                    visible: overlay.bannerText !== ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.space3
                    width: Math.min(parent.width - Theme.space6, bannerLbl.implicitWidth + Theme.space5)
                    height: 36
                    cornerRadius: Theme.radiusPill
                    tintOpacity: 0.76
                    shadowBlur: 14
                    shadowOpacity: 0.22
                    borderColor: overlay.bannerError ? Theme.accentAlarm : Theme.accentSafe

                    Text {
                        id: bannerLbl
                        anchors.centerIn: parent
                        text: overlay.bannerText
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: 16
                        Layout.preferredHeight: 16
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        color: overlay.bannerError ? Theme.alarmText : Theme.textPrimary
                        textFormat: Text.PlainText
                    }
                }
            }

            EditorInspector {
                Layout.fillHeight: true
                editor: overlay.editor
                soundManager: overlay.soundManager
                onStatusReported: (msg, isErr) => overlay.showBanner(msg, isErr)
            }
        }

        // ── Bottom Status Bar ───────────────────────────────────────────────
        GlassSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            cornerRadius: Theme.glassRadius
            tintOpacity: 0.68

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space4
                anchors.rightMargin: Theme.space4
                spacing: Theme.space4

                Text {
                    text: "坐标：(" + editorCanvas.cursorWorldX.toFixed(1) + " m, " + editorCanvas.cursorWorldY.toFixed(1) + " m)"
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

                Text {
                    text: "缩放：" + Math.round(editorCanvas.pixelsPerMeter / 56 * 100) + "%"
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

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: {
                        const t = overlay.editor ? overlay.editor.activeTool : "select"
                        if (overlay.preview3d) return "3D 实时预览：拖拽旋转视角 · 滚轮缩放"
                        const pending = overlay.editor ? overlay.editor.pendingOperation : ""
                        if (pending === "room") return "房间工具：拖拽绘制房间，松开确认 · 自动合并相邻共享墙 · 右键 / Esc 取消"
                        if (pending === "wall") return "墙壁工具：点击确定下一段墙，按住 Shift 自由角度 · 右键 / Esc 取消"
                        if (pending === "move" || pending === "endpoint" || pending === "opening") return "正在拖拽：松开确认新位置 · 右键 / Esc 取消并恢复原位"
                        if (t === "room") return "房间工具：拖拽矩形创建房间并自动合并相邻共享墙 · 滚轮缩放"
                        if (t === "wall") return "墙壁工具：连续点击画墙，按住 Shift 自由角度，右键/Esc 结束"
                        if (t === "door") return "门工具：靠近墙体点击放置门，自动校验不重叠/不越界"
                        if (t === "window") return "窗工具：靠近墙体点击放置窗，可在右侧检查器调整窗台高"
                        if (t === "device") return "设备工具：点击房间内放置智能设备（窗帘/门锁可自动吸附门窗）"
                        return "选择工具：点击选中 · 拖拽移动 · 方向键微调 0.1m · Space/中键拖动画布 · Ctrl+Z/Y/S/D/Del"
                    }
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
        }
    }

    // Unsaved changes confirmation dialog (保存 / 不保存 / 取消)
    Rectangle {
        visible: overlay.exitConfirmVisible
        anchors.fill: parent
        color: Theme.overlayDim
        z: 10

        MouseArea { anchors.fill: parent }

        GlassSurface {
            anchors.centerIn: parent
            width: 380
            height: 168
            cornerRadius: Theme.glassRadius
            tintOpacity: 0.74

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.space5
                spacing: Theme.space3

                Text {
                    text: "有未保存的修改"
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
                    Layout.fillWidth: true
                    text: "是否在退出编辑器前保存当前更改？"
                    font.pixelSize: Theme.fontBody
                    lineHeight: Theme.lineBody
                    lineHeightMode: Text.FixedHeight
                    height: 17
                    Layout.preferredHeight: 17
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.textSecondary
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    CockpitButton {
                        variant: "secondary"
                        text: "取消"
                        onClicked: {
                            overlay.exitConfirmVisible = false
                            overlay.cue(SoundManager.Click)
                        }
                    }

                    Item { Layout.fillWidth: true }

                    CockpitButton {
                        variant: "danger"
                        text: "不保存"
                        onClicked: {
                            if (overlay.editor)
                                overlay.editor.discardDraft()
                            overlay.finishExit()
                            overlay.cue(SoundManager.Click)
                        }
                    }

                    CockpitButton {
                        variant: "primary"
                        accentColor: Theme.accentSafe
                        text: "保存并退出"
                        onClicked: {
                            const err = overlay.runSave()
                            if (!err)
                                overlay.finishExit()
                            else
                                overlay.exitConfirmVisible = false
                        }
                    }
                }
            }
        }
    }
}
