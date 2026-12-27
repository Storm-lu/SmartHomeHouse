pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

// Right-hand "control cockpit" drawer for the whole smart-home application.
// All device, scene, log, room-management and storage operations live inside
// this panel. Exposes drawerVisualOffset so Main.qml keeps the 3D/2D view and
// bottom room pills unobstructed as the drawer slides in and out.
Item {
    id: root
    anchors.fill: parent

    property var backend: null
    property SoundManager soundManager: null
    property SkySettings skySettings: null
    property string currentRoom: ""
    property real chromeRightInset: 0
    property real topChromeInset: 0
    // True while a house dialog or the house editor owns the interaction.
    // The drawer and the editor are mutually exclusive; the trigger shows that
    // state by dimming instead of letting the two surfaces overlap.
    property bool externalEditingActive: false

    readonly property bool drawerOpen: drawer.opened
    readonly property real drawerWidth: Math.min(Theme.drawerWidth, Math.max(Theme.drawerMinWidth, width * 0.42))
    readonly property real drawerVisualOffset: drawer.width * drawer.position

    readonly property var rooms: backend ? backend.rooms : []
    readonly property var devices: backend ? backend.devices : []
    readonly property var scenes: backend ? backend.scenes : []
    readonly property bool editorTriggerAvailable: !drawer.opened && !externalEditingActive

    readonly property bool hasCurrentRoom: currentRoom !== ""
        && rooms.some(room => room.name === currentRoom)
    readonly property int activeDeviceCount: devices.filter(d => d.on).length
    readonly property int totalDeviceCount: devices.length
    readonly property int offlineDeviceCount: devices.filter(d => !d.online).length
    readonly property int unlockedDoorCount: devices.filter(d => {
        if (d.type !== "DoorLock" || !d.props)
            return false
        const lockProp = d.props.find(p => p.key === "locked")
        return lockProp && String(lockProp.value) === "已解锁"
    }).length
    readonly property int alertCount: offlineDeviceCount + unlockedDoorCount

    readonly property string primaryTemperatureText: {
        let candidate = null
        if (currentRoom !== "")
            candidate = devices.find(d => d.room === currentRoom && d.type === "Sensor")
        if (!candidate)
            candidate = devices.find(d => d.type === "Sensor")
        if (!candidate)
            return "--"
        const readingProp = candidate.props.find(p => p.key === "reading")
        if (!readingProp)
            return "--"
        return Number(readingProp.value).toFixed(1) + "°C"
    }

    readonly property string primaryTemperatureLabel: {
        if (currentRoom !== "" && devices.some(d => d.room === currentRoom && d.type === "Sensor"))
            return currentRoom + "室温"
        const firstSensor = devices.find(d => d.type === "Sensor")
        return firstSensor ? firstSensor.room + "室温" : "室温"
    }

    property int animatedActiveCount: activeDeviceCount
    Behavior on animatedActiveCount {
        NumberAnimation { duration: Theme.motionStandardMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStandardCurve }
    }

    // Toast & Undo state
    property string toastMessage: ""
    property string toastKind: "success"   // "success" | "error" | "undo"
    property var undoSnapshot: []          // [{ id, on }]
    property real undoProgress: 0

    signal roomRequested(string roomName)
    signal deviceHighlightRequested(string roomName, string deviceId)
    signal replaySplashRequested()
    signal housesPanelRequested()

    function showToast(message, kind) {
        toastMessage = message
        toastKind = kind
        if (kind === "undo") {
            toastTimer.stop()
            undoProgress = 1
            undoAnim.restart()
        } else {
            undoAnim.stop()
            undoProgress = 0
            toastTimer.interval = kind === "error" ? 4200 : 2500
            toastTimer.restart()
        }
    }

    function run(error, successSound, customSuccessMessage) {
        if (error) {
            showToast(error, "error")
            if (soundManager)
                soundManager.play(SoundManager.Error)
            return
        }
        showToast(customSuccessMessage || "操作已完成", "success")
        if (successSound !== undefined && soundManager)
            soundManager.play(successSound)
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

    function syncLoopStateFromBackend() {
        if (!soundManager || !backend)
            return
        let hasPoweredAc = false
        let hasPoweredCurtain = false
        const currentDevices = backend.devices || []
        for (let i = 0; i < currentDevices.length; ++i) {
            const dev = currentDevices[i]
            if (!dev.on)
                continue
            if (dev.type === "AirConditioner")
                hasPoweredAc = true
            else if (dev.type === "Curtain")
                hasPoweredCurtain = true
        }
        soundManager.syncLoopState(SoundManager.AcFan, hasPoweredAc)
        soundManager.syncLoopState(SoundManager.CurtainMotor, hasPoweredCurtain)
    }

    function snapshotDevices(predicate) {
        const snap = []
        for (let i = 0; i < devices.length; ++i) {
            const dev = devices[i]
            if (predicate(dev))
                snap.push({ id: dev.id, on: dev.on })
        }
        return snap
    }

    function turnAllPowerWithUndo(powered) {
        if (!backend)
            return
        if (powered) {
            run(backend.setAllPower(true), SoundManager.LightOn, "已开启全屋设备")
            return
        }
        const snap = snapshotDevices(d => d.on)
        const error = backend.setAllPower(false)
        if (error) {
            run(error)
            return
        }
        if (soundManager)
            soundManager.play(SoundManager.LightOff)
        if (snap.length > 0) {
            undoSnapshot = snap
            showToast("已关闭全屋 " + snap.length + " 台设备", "undo")
        } else {
            showToast("当前没有开启的设备", "success")
        }
    }

    function toggleCurrentRoomLightWithUndo() {
        if (!backend || !hasCurrentRoom)
            return
        const roomName = currentRoom
        const wasLit = backend.roomLit(roomName)
        const snap = wasLit
            ? snapshotDevices(d => d.room === roomName && d.type === "Light" && d.on)
            : []
        const error = backend.toggleRoomLight(roomName)
        if (error) {
            run(error)
            return
        }
        const nowLit = backend.roomLit(roomName)
        if (soundManager)
            soundManager.play(nowLit ? SoundManager.LightOn : SoundManager.LightOff)
        if (wasLit && !nowLit && snap.length > 0) {
            undoSnapshot = snap
            showToast("已关闭 " + roomName + " 灯光", "undo")
        } else {
            showToast(roomName + (nowLit ? " 已开灯" : " 已关灯"), "success")
        }
    }

    function executeUndo() {
        if (!backend || undoSnapshot.length === 0)
            return
        let firstError = ""
        for (let i = 0; i < undoSnapshot.length; ++i) {
            const item = undoSnapshot[i]
            const err = backend.setPower(item.id, item.on)
            if (err && !firstError)
                firstError = err
        }
        undoSnapshot = []
        undoAnim.stop()
        undoProgress = 0
        if (firstError)
            run(firstError)
        else
            run("", SoundManager.Success, "已撤销上一次批量操作")
    }

    function openDrawer(tabIndex) {
        if (externalEditingActive)
            return
        if (tabIndex !== undefined)
            tabBar.currentIndex = tabIndex
        drawer.open()
    }

    function openToRoomAndDevice(roomName, deviceId) {
        if (externalEditingActive)
            return
        tabBar.currentIndex = 0
        if (deviceId && deviceId !== "")
            devicePageItem.openDevice(deviceId)
        drawer.open()
    }

    onExternalEditingActiveChanged: {
        if (externalEditingActive && drawer.opened)
            drawer.close()
    }

    onCurrentRoomChanged: {
        // Keep room chip scrolled into view whenever 3D view changes room.
        if (roomChipsFlick.width <= 0)
            return
        Qt.callLater(() => {
            if (root.currentRoom === "")
                roomChipsFlick.contentX = 0
        })
    }

    Connections {
        target: root.backend
        function onStateChanged() {
            root.syncLoopStateFromBackend()
        }
    }

    Timer {
        id: toastTimer
        interval: 2500
        onTriggered: {
            if (root.toastKind !== "undo")
                root.toastMessage = ""
        }
    }

    NumberAnimation {
        id: undoAnim
        target: root
        property: "undoProgress"
        from: 1
        to: 0
        duration: 5000
        onFinished: {
            if (root.toastKind === "undo") {
                root.undoSnapshot = []
                root.toastMessage = ""
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: drawer.opened
        onActivated: drawer.close()
    }

    // Floating "+" custom house button attached to the outer left edge of the drawer.
    // When the drawer is closed it sits cleanly to the left of the "控制面板" pill
    // without overlapping, and moves smoothly with the drawer when opened.
    CockpitButton {
        id: customHouseTrigger
        readonly property real closedRightReserved: openTrigger.width + Theme.space4 + Theme.space2 + root.chromeRightInset
        readonly property real openRightReserved: root.drawerVisualOffset + Theme.space3
        readonly property real rightOffset: drawer.position < 0.05
            ? closedRightReserved
            : Math.max(openRightReserved, closedRightReserved * (1.0 - drawer.position))
        x: root.width - width - rightOffset
        y: Theme.space4
        width: Theme.hitTarget
        height: Theme.hitTarget
        variant: "outlined"
        glass: true
        iconPath: Icons.plus
        tooltipText: root.editorTriggerAvailable
            ? "自定义房屋"
            : (drawer.opened ? "请先收起控制面板，再编辑房屋" : "正在编辑房屋")
        enabled: root.editorTriggerAvailable
        onClicked: {
            if (!enabled)
                return
            if (root.soundManager)
                root.soundManager.play(SoundManager.Click)
            root.housesPanelRequested()
        }
    }

    // Floating trigger pill when drawer is closed
    CockpitButton {
        id: openTrigger
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: Theme.space4 + root.chromeRightInset
        anchors.topMargin: Theme.space4
        visible: drawer.position < 0.05
        enabled: !root.externalEditingActive
        variant: "outlined"
        glass: true
        iconPath: Icons.menu
        text: "控制面板"
        tooltipText: enabled ? "打开控制面板 (Esc 关闭)" : "编辑房屋时不可打开控制面板"
        onClicked: if (enabled) drawer.open()
    }

    Drawer {
        id: drawer
        edge: Qt.RightEdge
        width: root.drawerWidth
        height: root.height
        modal: false
        dim: false
        interactive: true
        closePolicy: Popup.CloseOnEscape
        padding: 0

        enter: Transition {
            NumberAnimation { property: "position"; to: 1.0; duration: Theme.motionEnterMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionEnterCurve }
        }
        exit: Transition {
            NumberAnimation { property: "position"; to: 0.0; duration: Theme.motionExitMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionExitCurve }
        }

        onAboutToShow: if (root.soundManager) root.soundManager.play(SoundManager.DrawerOpen)
        onAboutToHide: if (root.soundManager) root.soundManager.play(SoundManager.DrawerClose)

        background: GlassSurface {
            cornerRadius: Theme.glassRadius
            tintOpacity: 0.69
            highlightEnabled: false
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: root.topChromeInset
            spacing: 0

            // ── Header + KPI Summary + Scenes + Room Chips ──────────────────
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space4
                Layout.topMargin: Theme.space3
                Layout.bottomMargin: Theme.space2
                spacing: Theme.space3

                // Title bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    Rectangle {
                        Layout.preferredWidth: 10
                        Layout.preferredHeight: 10
                        radius: 5
                        color: root.alertCount > 0 ? Theme.accentAlarm : Theme.accentSafe
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "SmartHome 驾驶舱"
                        font.pixelSize: Theme.fontTitle
                        lineHeight: Theme.lineTitle
                        lineHeightMode: Text.FixedHeight
                        height: 25
                        Layout.preferredHeight: 25
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    CockpitButton {
                        id: quickMuteButton
                        variant: "ghost"
                        iconPath: root.soundManager && root.soundManager.muted ? Icons.volumeOff : Icons.volumeOn
                        accentColor: root.soundManager && root.soundManager.muted ? Theme.accentAlarm : Theme.accentCool
                        textColor: root.soundManager && root.soundManager.muted ? Theme.alarmText : Theme.textSecondary
                        tooltipText: root.soundManager && root.soundManager.muted ? "取消静音" : "静音"
                        enabled: root.soundManager !== null
                        onClicked: {
                            if (!root.soundManager)
                                return
                            const nextMuted = !root.soundManager.muted
                            root.soundManager.setMuted(nextMuted)
                            if (!nextMuted)
                                root.soundManager.play(SoundManager.Click)
                        }
                    }

                    CockpitButton {
                        id: closeButton
                        variant: "ghost"
                        iconPath: Icons.close
                        textColor: Theme.textSecondary
                        tooltipText: "收起控制面板 (Esc)"
                        onClicked: drawer.close()
                    }
                }

                // 1. Home summary strip (real backend metrics only)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    // Active devices
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 60
                        radius: Theme.radiusControl
                        color: Theme.cardBg
                        border.width: 1
                        border.color: root.activeDeviceCount > 0
                            ? Theme.withAlpha(Theme.accentLight, 0.35) : Theme.borderSubtle

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.space2
                            spacing: 0

                            Text {
                                text: root.animatedActiveCount + " / " + root.totalDeviceCount
                                font.pixelSize: Theme.fontMetric
                                lineHeight: Theme.lineMetric
                                lineHeightMode: Text.FixedHeight
                                height: 25
                                Layout.preferredHeight: 25
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                font.weight: Font.Bold
                                color: root.activeDeviceCount > 0 ? Theme.accentLight : Theme.textPrimary
                                textFormat: Text.PlainText
                            }
                            Text {
                                text: "开启中"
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

                    // Indoor temperature from real sensor
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 60
                        radius: Theme.radiusControl
                        color: Theme.cardBg
                        border.width: 1
                        border.color: Theme.borderSubtle

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.space2
                            spacing: 0

                            Text {
                                text: root.primaryTemperatureText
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
                                text: root.primaryTemperatureLabel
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
                    }

                    // Security / offline alert status
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 60
                        radius: Theme.radiusControl
                        color: root.alertCount > 0 ? Theme.tintAlarm : Theme.cardBg
                        border.width: 1
                        border.color: root.alertCount > 0
                            ? Theme.withAlpha(Theme.accentAlarm, 0.5) : Theme.borderSubtle

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.space2
                            spacing: 0

                            Text {
                                text: root.offlineDeviceCount > 0
                                    ? (root.offlineDeviceCount + " 离线")
                                    : (root.unlockedDoorCount > 0 ? "门未锁" : "安全")
                                font.pixelSize: Theme.fontMetric
                                lineHeight: Theme.lineMetric
                                lineHeightMode: Text.FixedHeight
                                height: 25
                                Layout.preferredHeight: 25
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                font.weight: Font.Bold
                                color: root.alertCount > 0 ? Theme.alarmText : Theme.accentSafe
                                textFormat: Text.PlainText
                            }
                            Text {
                                text: root.alertCount > 0 ? (root.alertCount + " 项告警") : "安防状态"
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

                // 2. One-tap scene buttons (always visible on Devices tab or compact strip)
                Flickable {
                    visible: tabBar.currentIndex === 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.hitTarget
                    contentWidth: sceneChipRow.implicitWidth
                    contentHeight: Theme.hitTarget
                    clip: true
                    flickableDirection: Flickable.HorizontalFlick

                    Row {
                        id: sceneChipRow
                        spacing: Theme.space2
                        height: Theme.hitTarget

                        Repeater {
                            model: root.scenes
                            delegate: CockpitButton {
                                id: sceneChip
                                required property var modelData
                                variant: "secondary"
                                iconPath: Icons.forSceneName(modelData.name)
                                text: modelData.name
                                enabled: modelData.enabled
                                tooltipText: modelData.enabled
                                    ? ("一键执行「" + modelData.name + "」场景（" + modelData.actions.length + " 个动作）")
                                    : ("「" + modelData.name + "」场景已禁用")
                                onClicked: {
                                    if (!root.backend)
                                        return
                                    const err = root.backend.runScene(sceneChip.modelData.name)
                                    root.run(err, root.sceneSoundFor(sceneChip.modelData.name), "已执行场景「" + sceneChip.modelData.name + "」")
                                }
                            }
                        }
                    }
                }

                // 3. Room chips synced bidirectionally with 3D view
                RowLayout {
                    visible: tabBar.currentIndex === 0
                    Layout.fillWidth: true
                    spacing: Theme.space2

                    Flickable {
                        id: roomChipsFlick
                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.hitTarget
                        contentWidth: roomChipRow.implicitWidth
                        contentHeight: Theme.hitTarget
                        clip: true
                        flickableDirection: Flickable.HorizontalFlick

                        Row {
                            id: roomChipRow
                            spacing: Theme.space2
                            height: Theme.hitTarget

                            CockpitButton {
                                variant: "chip"
                                text: "全屋"
                                active: root.currentRoom === ""
                                accentColor: Theme.accentCool
                                tooltipText: "显示全部房间设备"
                                onClicked: {
                                    if (root.soundManager)
                                        root.soundManager.play(SoundManager.TabSwitch)
                                    root.roomRequested("")
                                }
                            }

                            Repeater {
                                model: root.rooms
                                delegate: CockpitButton {
                                    id: rChip
                                    required property var modelData
                                    readonly property int litCount: modelData.devices.filter(d => d.on).length
                                    variant: "chip"
                                    text: modelData.name + (litCount > 0 ? " · " + litCount : "")
                                    active: root.currentRoom === modelData.name
                                    accentColor: Theme.accentCool
                                    tooltipText: modelData.name + "（" + litCount + "/" + modelData.devices.length + " 开启）"
                                    onClicked: {
                                        if (root.soundManager)
                                            root.soundManager.play(SoundManager.TabSwitch)
                                        root.roomRequested(rChip.modelData.name)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Hairline divider
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            // ── Main Content Host (4 cross-fading tabs) ─────────────────────
            Item {
                id: tabContentHost
                readonly property int activeIndex: tabBar.currentIndex
                Layout.fillWidth: true
                Layout.fillHeight: true

                DevicePage {
                    id: devicePageItem
                    anchors.fill: parent
                    readonly property bool activePage: tabContentHost.activeIndex === 0
                    visible: activePage || opacity > 0.001
                    opacity: activePage ? 1 : 0
                    z: activePage ? 2 : 1
                    Behavior on opacity {
                        NumberAnimation {
                            duration: devicePageItem.activePage ? Theme.motionTabInMs : Theme.motionTabOutMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStateCurve
                        }
                    }
                    backend: root.backend
                    soundManager: root.soundManager
                    selectedRoom: root.currentRoom
                    onResult: (error, msg) => root.run(error, undefined, msg)
                    onClearRoomFilter: root.roomRequested("")
                    onDeviceFocused: (roomName, deviceId) => {
                        if (roomName !== "")
                            root.roomRequested(roomName)
                        root.deviceHighlightRequested(roomName, deviceId)
                    }
                }

                ScenePage {
                    id: scenePageItem
                    anchors.fill: parent
                    readonly property bool activePage: tabContentHost.activeIndex === 1
                    visible: activePage || opacity > 0.001
                    opacity: activePage ? 1 : 0
                    z: activePage ? 2 : 1
                    Behavior on opacity {
                        NumberAnimation {
                            duration: scenePageItem.activePage ? Theme.motionTabInMs : Theme.motionTabOutMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStateCurve
                        }
                    }
                    backend: root.backend
                    soundManager: root.soundManager
                    onResult: (error, msg) => root.run(error, undefined, msg)
                }

                LogPage {
                    id: logPageItem
                    anchors.fill: parent
                    readonly property bool activePage: tabContentHost.activeIndex === 2
                    visible: activePage || opacity > 0.001
                    opacity: activePage ? 1 : 0
                    z: activePage ? 2 : 1
                    Behavior on opacity {
                        NumberAnimation {
                            duration: logPageItem.activePage ? Theme.motionTabInMs : Theme.motionTabOutMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStateCurve
                        }
                    }
                    backend: root.backend
                    soundManager: root.soundManager
                }

                SettingsPage {
                    id: settingsPageItem
                    anchors.fill: parent
                    readonly property bool activePage: tabContentHost.activeIndex === 3
                    visible: activePage || opacity > 0.001
                    opacity: activePage ? 1 : 0
                    z: activePage ? 2 : 1
                    Behavior on opacity {
                        NumberAnimation {
                            duration: settingsPageItem.activePage ? Theme.motionTabInMs : Theme.motionTabOutMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStateCurve
                        }
                    }
                    backend: root.backend
                    soundManager: root.soundManager
                    skySettings: root.skySettings
                    onResult: (error, msg) => root.run(error, undefined, msg)
                    onReplaySplashRequested: {
                        drawer.close()
                        root.replaySplashRequested()
                    }
                }
            }

            // ── Toast / Undo Banner ─────────────────────────────────────────
            GlassSurface {
                visible: root.toastMessage !== ""
                Layout.fillWidth: true
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space4
                Layout.topMargin: Theme.space2
                implicitHeight: Math.max(44, toastRow.implicitHeight + Theme.space2 * 2)
                cornerRadius: Theme.radiusControl
                tintOpacity: 0.76
                shadowBlur: 16
                shadowOpacity: 0.24
                borderColor: root.toastKind === "error" ? Theme.accentAlarm
                    : (root.toastKind === "undo" ? Theme.accentLight : Theme.accentSafe)

                RowLayout {
                    id: toastRow
                    anchors.fill: parent
                    anchors.leftMargin: Theme.space3
                    anchors.rightMargin: Theme.space2
                    spacing: Theme.space2

                    SvgIcon {
                        pathData: root.toastKind === "error" ? Icons.errorCircle
                            : (root.toastKind === "undo" ? Icons.undo : Icons.check)
                        size: 18
                        color: root.toastKind === "error" ? Theme.alarmText
                            : (root.toastKind === "undo" ? Theme.accentLight : Theme.accentSafe)
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.toastMessage
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: 16
                        Layout.preferredHeight: 16
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: root.toastKind === "error" ? Theme.alarmText : Theme.textPrimary
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }

                    CockpitButton {
                        visible: root.toastKind === "undo"
                        variant: "primary"
                        accentColor: Theme.accentLight
                        text: "撤销"
                        implicitHeight: Theme.hitTarget
                        tooltipText: "恢复上一次批量操作前的设备状态"
                        onClicked: root.executeUndo()
                    }

                CockpitButton {
                    variant: "ghost"
                    iconPath: Icons.close
                    textColor: Theme.textSecondary
                        tooltipText: "关闭提示"
                        onClicked: {
                            root.toastMessage = ""
                            root.undoSnapshot = []
                            undoAnim.stop()
                            if (root.soundManager)
                                root.soundManager.play(SoundManager.Click)
                        }
                    }
                }

                // Undo countdown bar
                Rectangle {
                    visible: root.toastKind === "undo"
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    height: 3
                    width: parent.width * root.undoProgress
                    color: Theme.accentLight
                }
            }

            // ── Quick Bottom Actions (Room light toggle + All On/Off) ───────
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.space4
                Layout.rightMargin: Theme.space4
                Layout.topMargin: Theme.space2
                Layout.bottomMargin: Theme.space2
                spacing: Theme.space2

                CockpitButton {
                    Layout.fillWidth: true
                    enabled: root.hasCurrentRoom
                    variant: "outlined"
                    iconPath: Icons.light
                    text: root.hasCurrentRoom ? root.currentRoom + " 灯" : "未选房间"
                    tooltipText: root.hasCurrentRoom
                        ? ("一键切换 " + root.currentRoom + " 的灯光开关")
                        : "请先在视图或上方选择房间"
                    onClicked: root.toggleCurrentRoomLightWithUndo()
                }

                CockpitButton {
                    variant: "tonal"
                    iconPath: Icons.power
                    text: "全屋开"
                    tooltipText: "开启所有在线设备"
                    onClicked: root.turnAllPowerWithUndo(true)
                }

                CockpitButton {
                    variant: "outlined"
                    iconPath: Icons.power
                    text: "全屋关"
                    tooltipText: "关闭所有设备（提供 5 秒撤销）"
                    onClicked: root.turnAllPowerWithUndo(false)
                }
            }

            // Hairline divider above tab bar
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            // ── Bottom Tab Bar (Max 4 tabs: 设备 / 场景 / 日志 / 设置) ──────
            TabBar {
                id: tabBar
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.tabBarHeight
                background: Rectangle {
                    color: Theme.panelSolid
                }

                Repeater {
                    model: [
                        { label: "设备", icon: Icons.tabDevices },
                        { label: "场景", icon: Icons.tabScenes },
                        { label: "日志", icon: Icons.tabLogs },
                        { label: "设置", icon: Icons.tabSettings }
                    ]
                    delegate: TabButton {
                        id: tabBtn
                        required property var modelData
                        required property int index
                        height: Theme.tabBarHeight
                        hoverEnabled: true
                        focusPolicy: Qt.StrongFocus
                        padding: 0

                        onClicked: if (root.soundManager) root.soundManager.play(SoundManager.Click)

                        background: Rectangle {
                            color: "transparent"
                        }

                        HoverHandler { cursorShape: Qt.PointingHandCursor }

                        contentItem: Item {
                            id: tabContent
                            anchors.fill: parent
                            implicitWidth: 56
                            implicitHeight: Theme.tabBarHeight

                            Rectangle {
                                id: tabPillSlot
                                width: Math.min(56, tabContent.width)
                                height: 28
                                radius: height / 2
                                y: 5
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: "transparent"

                                // The selected pill grows from/returns to its centre.
                                Rectangle {
                                    id: activePill
                                    anchors.centerIn: parent
                                    width: tabBtn.checked ? parent.width : 0
                                    height: 28
                                    radius: height / 2
                                    color: Theme.secondaryContainer
                                    Behavior on width { NumberAnimation { duration: Theme.motionPillMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
                                    Behavior on color { ColorAnimation { duration: Theme.motionSelectionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: tabBtn.checked ? Theme.secondaryContainerContent : Theme.surfaceVariantContent
                                    opacity: !tabBtn.enabled ? 0
                                        : (tabBtn.down ? Theme.statePressedOpacity
                                            : (tabBtn.visualFocus ? Theme.stateFocusOpacity
                                                : (tabBtn.hovered ? Theme.stateHoverOpacity : 0)))
                                    visible: opacity > 0
                                    Behavior on opacity { NumberAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
                                    Behavior on color { ColorAnimation { duration: Theme.motionSelectionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: -5
                                    visible: tabBtn.enabled && tabBtn.visualFocus
                                    color: "transparent"
                                    radius: Math.min(width, height) / 2
                                    border.width: 3
                                    border.color: Theme.secondaryContainerContent
                                    antialiasing: true
                                }
                            }

                            SvgIcon {
                                anchors.centerIn: tabPillSlot
                                pathData: tabBtn.modelData.icon
                                size: 20
                                filled: tabBtn.checked
                                color: tabBtn.checked ? Theme.secondaryContainerContent : Theme.surfaceVariantContent
                                Behavior on color { ColorAnimation { duration: Theme.motionSelectionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
                            }

                            Text {
                                id: tabLabel
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 31
                                text: tabBtn.modelData.label
                                font.pixelSize: Theme.fontCaption
                                lineHeight: Theme.lineCaption
                                lineHeightMode: Text.FixedHeight
                                height: 16
                                Layout.preferredHeight: 16
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                font.weight: Font.Medium
                                color: tabBtn.checked ? Theme.surfaceContent : Theme.surfaceVariantContent
                                Behavior on color { ColorAnimation { duration: Theme.motionSelectionMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
                                textFormat: Text.PlainText
                            }
                        }
                    }
                }
            }
        }
    }
}
