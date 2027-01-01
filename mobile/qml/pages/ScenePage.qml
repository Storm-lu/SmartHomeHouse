pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import SmartHomeHouse
import "../components"
import "../components/common"

KeyboardScrollView {
    id: page
    property var backend: null
    property SoundManager soundManager: null
    readonly property var devices: backend ? backend.devices : []
    readonly property var scenes: backend ? backend.scenes : []
    property bool addActionExpanded: false
    property string expandedSceneName: ""

    // Smart property-aware value editor state
    property bool actionPowerValue: true
    property int actionSliderValue: 50

    signal result(string error, string message)

    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    readonly property var selectedDevice: devices.find(d => d.id === inDevice.currentValue) || null
    readonly property var selectedProp: {
        if (!inKey.currentValue || inKey.currentValue === "on")
            return { key: "on", label: "开关", kind: "bool" }
        if (!selectedDevice || !selectedDevice.props)
            return { key: "on", label: "开关", kind: "bool" }
        const p = selectedDevice.props.find(item => item.key === inKey.currentValue)
        if (!p)
            return { key: "on", label: "开关", kind: "bool" }
        if (p.options)
            return { key: p.key, label: p.label, kind: "options", options: p.options, value: p.value }
        if (p.max !== undefined)
            return { key: p.key, label: p.label, kind: "range", min: p.min || 0, max: p.max, value: Number(p.value) }
        return { key: p.key, label: p.label, kind: "text", value: String(p.value) }
    }

    onSelectedPropChanged: {
        if (selectedProp.kind === "range")
            actionSliderValue = Math.round(selectedProp.value)
    }

    function finish(error, okSound, okMessage) {
        if (soundManager) {
            if (error)
                soundManager.play(SoundManager.Error)
            else if (okSound !== undefined)
                soundManager.play(okSound)
        }
        page.result(error, okMessage || "")
    }

    function sceneSoundFor(name) {
        const key = String(name || "").trim()
        if (key === "离家")
            return SoundManager.SceneAway
        if (key === "睡眠")
            return SoundManager.SceneSleep
        if (key === "观影")
            return SoundManager.SceneMovie
        // 回家 and user-created scenes share the warm, neutral chime.
        return SoundManager.SceneHome
    }

    function deviceLabel(dev) {
        return dev.room + " · " + dev.name + " (" + dev.id + ")"
    }

    function actionSummary(action) {
        const dev = devices.find(d => d.id === action.device)
        const devText = dev ? (dev.room + "·" + dev.name) : action.device
        let keyLabel = action.key
        if (action.key === "on")
            keyLabel = "开关"
        else if (dev && dev.props) {
            const p = dev.props.find(item => item.key === action.key)
            if (p) keyLabel = p.label
        }
        return devText + "  " + keyLabel + " → " + String(action.value)
    }

    function addSceneFromForm() {
        const name = sceneNameField.text.trim()
        const error = page.backend.addScene(name)
        if (!error) {
            sceneNameField.text = ""
            Qt.callLater(() => {
                if (inScene.count > 0)
                    inScene.currentIndex = inScene.count - 1
            })
            page.finish("", SoundManager.Success, "已创建场景「" + name + "」")
            return
        }
        page.finish(error, SoundManager.Success)
    }

    function addActionFromForm() {
        const deviceId = inDevice.currentValue || ""
        let payload = ""
        if (selectedProp.kind === "bool")
            payload = actionPowerValue ? "开" : "关"
        else if (selectedProp.kind === "options")
            payload = actionOptionCombo.currentText
        else if (selectedProp.kind === "range")
            payload = Math.round(actionSlider.value)
        else
            payload = actionTextFallback.text

        const error = page.backend.addAction(
            inScene.currentText, deviceId, inKey.currentValue, payload
        )
        if (!error) {
            actionTextFallback.text = ""
            page.finish("", SoundManager.Success, "已添加动作到「" + inScene.currentText + "」")
            return
        }
        page.finish(error, SoundManager.Success)
    }

    function canHandleBack() {
        return page.addActionExpanded || page.expandedSceneName !== ""
    }

    function handleBack() {
        if (page.addActionExpanded) {
            page.addActionExpanded = false
            return true
        }
        if (page.expandedSceneName !== "") {
            page.expandedSceneName = ""
            return true
        }
        return false
    }

    Connections {
        target: page.backend
        function onStateChanged() {
            if (page.expandedSceneName !== ""
                && !page.scenes.some(s => String(s.name) === page.expandedSceneName))
                page.expandedSceneName = ""
        }
    }

    Timer {
        id: actionRevealTimer
        interval: 320
        repeat: false
        onTriggered: page.scrollToItemTop(customCard, Theme.space3)
    }

    ColumnLayout {
        width: page.availableWidth
        spacing: Theme.space3

        Item { Layout.preferredHeight: Theme.space1 }

        // Friendly empty state for new custom houses with zero scenes
        Rectangle {
            visible: page.scenes.length === 0
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            implicitHeight: 120
            radius: Theme.radiusCard
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.borderSubtle

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theme.space2

                SvgIcon {
                    Layout.alignment: Qt.AlignHCenter
                    pathData: Icons.tabScenes
                    size: Theme.iconXl
                    color: Theme.textSecondary
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "暂无场景，可在下方创建第一个智能场景"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    Layout.preferredHeight: Theme.lineCaption
                    verticalAlignment: Text.AlignVCenter
                    color: Theme.textSecondary
                    textFormat: Text.PlainText
                }
            }
        }

        // Scene cards with expandable action preview list
        Repeater {
            model: page.scenes
            delegate: Rectangle {
                id: sceneCard
                required property var modelData
                readonly property bool isExpanded: page.expandedSceneName === String(modelData.name)

                Layout.fillWidth: true
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space4
                implicitHeight: sceneCol.implicitHeight + Theme.space3 * 2
                radius: Theme.radiusCard
                color: modelData.enabled ? Theme.cardBg : Theme.inactiveBg
                border.width: 1
                border.color: isExpanded
                    ? Theme.withAlpha(Theme.accentLight, 0.55)
                    : (modelData.enabled ? Theme.borderSubtle : Theme.withAlpha(Theme.borderSubtle, 0.5))

                ColumnLayout {
                    id: sceneCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.space3
                    spacing: Theme.space2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space2

                        Rectangle {
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 40
                            radius: Theme.radiusControl
                            color: sceneCard.modelData.enabled ? Theme.tintLight : Theme.inputBg

                            SvgIcon {
                                anchors.centerIn: parent
                                pathData: Icons.forSceneName(sceneCard.modelData.name)
                                size: 20
                                color: sceneCard.modelData.enabled ? Theme.accentLight : Theme.inactive
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.max(Theme.hitTarget, titleCol.implicitHeight)

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const name = String(sceneCard.modelData.name)
                                    page.expandedSceneName = (page.expandedSceneName === name ? "" : name)
                                    if (page.soundManager)
                                        page.soundManager.play(SoundManager.Click)
                                }
                            }

                            ColumnLayout {
                                id: titleCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: sceneCard.modelData.name
                                    font.pixelSize: Theme.fontSection
                                    lineHeight: Theme.lineSection
                                    lineHeightMode: Text.FixedHeight
                                    Layout.preferredHeight: Theme.lineSection
                                    verticalAlignment: Text.AlignVCenter
                                    font.features: ({ "tnum": 1 })
                                    font.weight: Font.Medium
                                    color: sceneCard.modelData.enabled ? Theme.textPrimary : Theme.textSecondary
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: sceneCard.modelData.actions.length + " 个动作 · 已执行 "
                                        + sceneCard.modelData.runs + " 次"
                                    font.pixelSize: Theme.fontCaption
                                    lineHeight: Theme.lineCaption
                                    lineHeightMode: Text.FixedHeight
                                    Layout.preferredHeight: 16
                                    verticalAlignment: Text.AlignVCenter
                                    font.features: ({ "tnum": 1 })
                                    color: Theme.textSecondary
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }
                            }
                        }

                        CockpitSwitch {
                            checked: sceneCard.modelData.enabled
                            accentColor: Theme.primary
                            thumbOnColor: Theme.primaryContent
                            tooltipText: sceneCard.modelData.enabled ? "禁用该场景" : "启用该场景"
                            onToggled: page.finish(
                                page.backend.setSceneEnabled(sceneCard.modelData.name, checked),
                                checked ? SoundManager.SceneOn : SoundManager.SceneOff,
                                "场景「" + sceneCard.modelData.name + "」" + (checked ? "已启用" : "已禁用")
                            )
                        }

                    }

                    CockpitButton {
                        Layout.fillWidth: true
                        variant: "tonal"
                        iconPath: Icons.play
                        text: "执行"
                        enabled: sceneCard.modelData.enabled
                        tooltipText: "立即执行该场景的全部动作"
                        onClicked: page.finish(
                            page.backend.runScene(sceneCard.modelData.name),
                            page.sceneSoundFor(sceneCard.modelData.name),
                            "已执行场景「" + sceneCard.modelData.name + "」"
                        )
                    }

                    // Expandable list of scene actions
                    Item {
                        id: sceneActionsClip
                        Layout.fillWidth: true
                        Layout.preferredHeight: revealHeight
                        clip: true
                        visible: revealHeight > 0.01
                        property real revealHeight: sceneCard.isExpanded ? sceneActionsWrap.implicitHeight : 0
                        Behavior on revealHeight {
                            NumberAnimation {
                                duration: Theme.motionCardMs
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theme.motionStandardCurve
                            }
                        }

                        ColumnLayout {
                            id: sceneActionsWrap
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: Theme.space1

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: Theme.borderSubtle
                        }

                        Text {
                            visible: sceneCard.modelData.actions.length === 0
                            Layout.fillWidth: true
                            text: "暂无动作，可在下方「为场景添加动作」中添加"
                            font.pixelSize: Theme.fontCaption
                            lineHeight: Theme.lineCaption
                            lineHeightMode: Text.FixedHeight
                            verticalAlignment: Text.AlignVCenter
                            font.features: ({ "tnum": 1 })
                            color: Theme.textSecondary
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }

                        Repeater {
                            model: sceneCard.modelData.actions
                            delegate: Rectangle {
                                id: actChip
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: actText.implicitHeight + Theme.space2
                                radius: Theme.space2
                                color: Theme.inputBg

                                Text {
                                    id: actText
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: Theme.space2
                                    anchors.rightMargin: Theme.space2
                                    text: page.actionSummary(actChip.modelData)
                                    font.pixelSize: Theme.fontCaption
                                    lineHeight: Theme.lineCaption
                                    lineHeightMode: Text.FixedHeight
                                    verticalAlignment: Text.AlignVCenter
                                    font.features: ({ "tnum": 1 })
                                    color: Theme.textPrimary
                                    wrapMode: Text.Wrap
                                    textFormat: Text.PlainText
                                }
                            }
                        }
                        }
                    }
                }
            }
        }

        // Custom scene creation + visual action editor
        Rectangle {
            id: customCard
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            implicitHeight: customCol.implicitHeight + Theme.space3 * 2
            radius: Theme.radiusCard
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: customCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.space3
                spacing: Theme.space2

                Text {
                    text: "自定义场景"
                    font.pixelSize: Theme.fontSection
                    lineHeight: Theme.lineSection
                    lineHeightMode: Text.FixedHeight
                    Layout.preferredHeight: Theme.lineSection
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    font.weight: Font.Medium
                    color: Theme.accentLight
                    textFormat: Text.PlainText
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    CockpitField {
                        id: sceneNameField
                        Layout.fillWidth: true
                        placeholderText: "新场景名称（例如 读书）"
                    }

                    CockpitButton {
                        variant: "primary"
                        accentColor: Theme.accentLight
                        iconPath: Icons.plus
                        text: "添加"
                        onClicked: page.addSceneFromForm()
                    }
                }

                CockpitButton {
                    Layout.fillWidth: true
                    variant: "ghost"
                    iconPath: page.addActionExpanded ? Icons.chevronUp : Icons.plus
                    text: page.addActionExpanded ? "收起添加动作" : "为场景添加动作"
                    textColor: Theme.accentCool
                    accentColor: Theme.accentCool
                    onClicked: {
                        const willExpand = !page.addActionExpanded
                        page.addActionExpanded = willExpand
                        if (page.soundManager)
                            page.soundManager.play(SoundManager.Click)
                        if (willExpand)
                            actionRevealTimer.restart()
                    }
                }

                Item {
                    id: sceneAddClip
                    Layout.fillWidth: true
                    Layout.preferredHeight: revealHeight
                    clip: true
                    visible: revealHeight > 0.01
                    property real revealHeight: page.addActionExpanded ? sceneAddWrap.implicitHeight : 0
                    Behavior on revealHeight {
                        NumberAnimation {
                            duration: Theme.motionCardMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStandardCurve
                        }
                    }

                    ColumnLayout {
                        id: sceneAddWrap
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        spacing: Theme.space2

                    CockpitCombo {
                        id: inScene
                        Layout.fillWidth: true
                        closeOnBack: true
                        model: page.scenes.map(s => s.name)
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    CockpitCombo {
                        id: inDevice
                        Layout.fillWidth: true
                        closeOnBack: true
                        textRole: "label"
                        valueRole: "id"
                        model: page.devices.map(d => ({ id: d.id, label: page.deviceLabel(d) }))
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    CockpitCombo {
                        id: inKey
                        Layout.fillWidth: true
                        closeOnBack: true
                        textRole: "label"
                        valueRole: "key"
                        model: {
                            const device = page.selectedDevice
                            return [{ key: "on", label: "开关" }].concat(
                                device ? device.props.filter(p => !p.readOnly) : []
                            )
                        }
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    // Property-aware value control (bool chips / options combo / range slider)
                    RowLayout {
                        visible: page.selectedProp.kind === "bool"
                        Layout.fillWidth: true
                        spacing: Theme.space2

                        CockpitButton {
                            Layout.fillWidth: true
                            variant: "chip"
                            text: "开"
                            active: page.actionPowerValue
                            accentColor: Theme.accentSafe
                            onClicked: {
                                page.actionPowerValue = true
                                if (page.soundManager)
                                    page.soundManager.play(SoundManager.Click)
                            }
                        }
                        CockpitButton {
                            Layout.fillWidth: true
                            variant: "chip"
                            text: "关"
                            active: !page.actionPowerValue
                            accentColor: Theme.accentAlarm
                            onClicked: {
                                page.actionPowerValue = false
                                if (page.soundManager)
                                    page.soundManager.play(SoundManager.Click)
                            }
                        }
                    }

                    CockpitCombo {
                        id: actionOptionCombo
                        visible: page.selectedProp.kind === "options"
                        Layout.fillWidth: true
                        closeOnBack: true
                        model: page.selectedProp.options || []
                        onActivated: if (page.soundManager) page.soundManager.play(SoundManager.Click)
                    }

                    RowLayout {
                        visible: page.selectedProp.kind === "range"
                        Layout.fillWidth: true
                        spacing: Theme.space2

                        CockpitSlider {
                            id: actionSlider
                            Layout.fillWidth: true
                            from: page.selectedProp.min || 0
                            to: page.selectedProp.max || 100
                            stepSize: page.selectedProp.key === "colorTemp" ? 100 : 1
                            useGradientTrack: page.selectedProp.key === "colorTemp"
                            value: page.actionSliderValue
                            onMoved: if (page.soundManager) page.soundManager.play(SoundManager.SliderTick)
                        }

                        Text {
                            Layout.preferredWidth: 54
                            horizontalAlignment: Text.AlignRight
                            text: String(Math.round(actionSlider.value))
                            font.pixelSize: Theme.fontBody
                            lineHeight: Theme.lineBody
                            lineHeightMode: Text.FixedHeight
                            Layout.preferredHeight: Theme.lineBody
                            verticalAlignment: Text.AlignVCenter
                            font.features: ({ "tnum": 1 })
                            font.weight: Font.Medium
                            color: Theme.textPrimary
                            textFormat: Text.PlainText
                        }
                    }

                    CockpitField {
                        id: actionTextFallback
                        visible: page.selectedProp.kind === "text"
                        Layout.fillWidth: true
                        placeholderText: "请输入动作值"
                    }

                    CockpitButton {
                        Layout.fillWidth: true
                        variant: "secondary"
                        iconPath: Icons.plus
                        text: "添加动作"
                        accentColor: Theme.accentCool
                        onClicked: page.addActionFromForm()
                    }
                    }
                }
            }
        }

        Item { Layout.preferredHeight: Theme.space2 }
    }
}
