pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import SmartHomeHouse
import "scene"
import "components"
import "pages"

Window {
    id: rootWindow
    visible: true
    visibility: Window.FullScreen
    width: 360
    height: 720
    title: "SmartHome 全屋智能驾驶舱"
    color: Theme.panelSolid

    readonly property var smartHome: homeBackend
    readonly property SoundManager audio: soundManager
    readonly property var skyCfg: skySettings
    readonly property var rooms: smartHome ? smartHome.rooms : []
    readonly property var devices: smartHome ? smartHome.devices : []
    readonly property var scenes: smartHome ? smartHome.scenes : []

    property string currentRoom: ""
    property int currentTab: 0
    property bool mode3d: true
    property bool nightMode: true
    property bool fullWalls: false

    readonly property bool meteorShowerOn: skyCfg ? skyCfg.meteorShowerEnabled : true
    readonly property bool snowfallOn: skyCfg ? skyCfg.snowfallEnabled : true
    readonly property bool hasCurrentRoom: currentRoom !== ""
        && rooms.some(room => String(room.name) === currentRoom)

    // Toast & 5-second undo state ported from ControlPanel.qml
    property string toastMessage: ""
    property string toastKind: "success"    // "success" | "error" | "undo"
    property var undoSnapshot: []           // [{ id, on }]
    property real undoProgress: 0

    // Live metrics mirrored from ControlPanel.qml
    readonly property int activeDeviceCount: devices.filter(d => d.on).length
    readonly property int totalDeviceCount: devices.length
    readonly property int offlineDeviceCount: devices.filter(d => !d.online).length
    readonly property var alertDevices: devices.filter(d => Boolean(d.alertActive))
    readonly property int activeAlertCount: alertDevices.length
    readonly property int alertCount: offlineDeviceCount + activeAlertCount
    readonly property string primaryAlertText: {
        if (offlineDeviceCount > 0)
            return offlineDeviceCount + " 离线"
        if (activeAlertCount > 0)
            return String(alertDevices[0].alertMessage || "告警")
        return "安全"
    }
    readonly property string primaryTemperatureText: {
        let candidate = null
        if (currentRoom !== "")
            candidate = devices.find(d => d.room === currentRoom && d.type === "Sensor")
        if (!candidate)
            candidate = devices.find(d => d.type === "Sensor")
        if (!candidate || !candidate.props)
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

    function clearToast() {
        toastMessage = ""
        undoSnapshot = []
        undoProgress = 0
        toastTimer.stop()
        undoAnim.stop()
    }

    function run(error, successSound, customSuccessMessage) {
        if (error) {
            showToast(error, "error")
            if (audio)
                audio.play(SoundManager.Error)
            return
        }
        showToast(customSuccessMessage || "操作已完成", "success")
        if (successSound !== undefined && audio)
            audio.play(successSound)
    }

    // Pages play their own success/error sound before emitting result.
    function showPageResult(error, message) {
        if (error)
            showToast(error, "error")
        else
            showToast(message || "操作已完成", "success")
    }

    // Settings → 重播启动动画 replays the in-window startup overlay.
    function replaySplash() {
        if (startupState)
            startupState.requestReplay()
    }

    function sceneSoundFor(name) {
        const key = String(name || "").trim()
        if (key === "离家")
            return SoundManager.SceneAway
        if (key === "睡眠")
            return SoundManager.SceneSleep
        if (key === "观影")
            return SoundManager.SceneMovie
        return SoundManager.SceneHome
    }

    function syncLoopStateFromBackend() {
        if (!audio || !smartHome)
            return
        let hasPoweredAc = false
        let hasPoweredCurtain = false
        const currentDevices = smartHome.devices || []
        for (let i = 0; i < currentDevices.length; ++i) {
            const dev = currentDevices[i]
            if (!dev.on)
                continue
            if (dev.type === "AirConditioner")
                hasPoweredAc = true
            else if (dev.type === "Curtain")
                hasPoweredCurtain = true
        }
        audio.syncLoopState(SoundManager.AcFan, hasPoweredAc)
        audio.syncLoopState(SoundManager.CurtainMotor, hasPoweredCurtain)
    }

    function stopAllLoops() {
        if (!audio)
            return
        // stop() ends loops immediately; stopLoop() fades on the UI animation
        // clock, which is suspended once Android backgrounds the app.
        audio.stop(SoundManager.AcFan)
        audio.stop(SoundManager.CurtainMotor)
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
        if (!smartHome)
            return
        if (powered) {
            run(smartHome.setAllPower(true), SoundManager.LightOn, "已开启全屋设备")
            return
        }
        const snap = snapshotDevices(d => d.on && d.participatesInAllOff !== false)
        const error = smartHome.setAllPower(false)
        if (error) {
            run(error)
            return
        }
        if (audio)
            audio.play(SoundManager.LightOff)
        if (snap.length > 0) {
            undoSnapshot = snap
            showToast("已关闭全屋 " + snap.length + " 台设备", "undo")
        } else {
            showToast("当前没有开启的设备", "success")
        }
    }

    function toggleCurrentRoomLightWithUndo() {
        if (!smartHome || !hasCurrentRoom)
            return
        const roomName = currentRoom
        const wasLit = smartHome.roomLit(roomName)
        const snap = wasLit
            ? snapshotDevices(d => d.room === roomName && d.type === "Light" && d.on)
            : []
        const error = smartHome.toggleRoomLight(roomName)
        if (error) {
            run(error)
            return
        }
        const nowLit = smartHome.roomLit(roomName)
        if (audio)
            audio.play(nowLit ? SoundManager.LightOn : SoundManager.LightOff)
        if (wasLit && !nowLit && snap.length > 0) {
            undoSnapshot = snap
            showToast("已关闭 " + roomName + " 灯光", "undo")
        } else {
            showToast(roomName + (nowLit ? " 已开灯" : " 已关灯"), "success")
        }
    }

    function executeUndo() {
        if (!smartHome || undoSnapshot.length === 0)
            return
        let firstError = ""
        for (let i = 0; i < undoSnapshot.length; ++i) {
            const item = undoSnapshot[i]
            const err = smartHome.setPower(item.id, item.on)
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

    function selectRoom(roomName) {
        currentRoom = roomName
        // HouseScene3D.focusRoom ignores unknown room names (runtime-added rooms filter only).
        houseScene.focusRoom(roomName)
        if (!mode3d)
            housePlan.requestRepaint()
    }

    // If a saved configuration or a room deletion removes the selected room,
    // drop the stale device-page filter too (instead of leaving its banner text
    // and search placeholder pointing at a room that no longer exists).
    function clearStaleRoomSelection() {
        if (currentRoom === "" || hasCurrentRoom)
            return
        currentRoom = ""
        houseScene.focusRoom("")
        if (!mode3d)
            housePlan.requestRepaint()
    }

    onRoomsChanged: Qt.callLater(rootWindow.clearStaleRoomSelection)

    function canHandleBack() {
        if (startupState.active)
            return true
        if (currentTab === 0 && devicePage.canHandleBack())
            return true
        if (currentTab === 1 && scenePage.canHandleBack())
            return true
        if (currentTab === 3 && settingsPage.canHandleBack())
            return true
        return bottomSheet.sheetState !== "collapsed"
    }

    function handleBack() {
        // Priority order: dialog/popup -> open card/form -> sheet full->half->collapsed -> exit.
        if (startupState.active) {
            startupState.requestSkip()
            return true
        }
        if (currentTab === 0 && devicePage.handleBack())
            return true
        if (currentTab === 1 && scenePage.handleBack())
            return true
        if (currentTab === 3 && settingsPage.handleBack())
            return true
        if (bottomSheet.stepDown())
            return true
        return false
    }

    // Lifecycle: stop looping sounds whenever the app leaves the foreground.
    onActiveChanged: {
        if (!active)
            stopAllLoops()
    }

    Connections {
        target: startupState
        function onApplicationActiveChanged() {
            if (!startupState.applicationActive)
                rootWindow.stopAllLoops()
        }
    }

    Connections {
        target: rootWindow.smartHome
        function onStateChanged() {
            rootWindow.syncLoopStateFromBackend()
            Qt.callLater(rootWindow.clearStaleRoomSelection)
        }
    }

    Connections {
        target: startupState
        function onHandoverFinished() {
            houseScene.playIntro()
        }
    }

    Timer {
        id: toastTimer
        interval: 2500
        onTriggered: {
            if (rootWindow.toastKind !== "undo")
                rootWindow.toastMessage = ""
        }
    }

    NumberAnimation {
        id: undoAnim
        target: rootWindow
        property: "undoProgress"
        from: 1
        to: 0
        duration: 5000
        onFinished: {
            if (rootWindow.toastKind === "undo") {
                rootWindow.undoSnapshot = []
                rootWindow.toastMessage = ""
            }
        }
    }

    Item {
        id: safeRoot
        anchors.fill: parent
        opacity: startupState.mainWindowVisible ? 1 : 0
        enabled: startupState.mainWindowVisible
        focus: true

        readonly property real safeTop: SafeArea.margins.top
        readonly property real safeLeft: SafeArea.margins.left
        readonly property real safeRight: SafeArea.margins.right
        readonly property real safeBottom: SafeArea.margins.bottom
        readonly property real keyboardInset: Qt.inputMethod.visible
            ? Math.max(0, Qt.inputMethod.keyboardRectangle.height
                / Math.max(1, rootWindow.screen.devicePixelRatio) - safeBottom)
            : 0

        Connections {
            target: Qt.inputMethod
            function onVisibleChanged() {
                if (Qt.inputMethod.visible && bottomSheet.sheetState === "half")
                    bottomSheet.snapTo("full", true, false)
            }
        }

        // Accept Back on press when we will handle it so Android does not finish
        // the Activity prematurely; execute the step-down on release.
        Keys.onPressed: (event) => {
            if (event.key !== Qt.Key_Back && event.key !== Qt.Key_Escape)
                return
            if (event.isAutoRepeat) {
                event.accepted = true
                return
            }
            if (rootWindow.canHandleBack())
                event.accepted = true
        }
        Keys.onReleased: (event) => {
            if (event.key !== Qt.Key_Back && event.key !== Qt.Key_Escape)
                return
            if (rootWindow.handleBack())
                event.accepted = true
        }

        // Scenic layer captured by GlassSurface for frosted-glass panels.
        // Shared sky backdrop sits behind both 3D and 2D views; snowfall sits on top.
        Item {
            id: sceneBackdrop
            anchors.fill: parent
            Component.onCompleted: Theme.glassBackdropSource = sceneBackdrop

            Rectangle {
                id: skyBackdrop
                anchors.fill: parent
                color: rootWindow.nightMode
                    ? Theme.skyNight
                    : (rootWindow.mode3d ? Theme.skyDay3d : Theme.skyDayPlan)
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.motionStandardMs
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.motionStandardCurve
                    }
                }

                MeteorShowerItem {
                    anchors.fill: parent
                    active: rootWindow.nightMode && rootWindow.meteorShowerOn && rootWindow.active
                    paused: !rootWindow.active
                    fadeDuration: Theme.animSkyFade
                }
            }

            HouseScene3D {
                id: houseScene
                anchors.fill: parent
                visible: rootWindow.mode3d
                showSkyBackdrop: false
                nightMode: rootWindow.nightMode
                fullWalls: rootWindow.fullWalls
                active: rootWindow.active
                topInset: safeRoot.safeTop
                coveredHeight: bottomSheet.coveredHeight
                onRoomPicked: (name) => {
                    rootWindow.selectRoom(name)
                    rootWindow.currentTab = 0
                    bottomSheet.snapTo("half", true)
                }
                onDevicePicked: (roomName, deviceId) => {
                    rootWindow.selectRoom(roomName)
                    rootWindow.currentTab = 0
                    devicePage.openDevice(deviceId)
                    bottomSheet.snapTo("half", true)
                }
                onViewReset: {
                    rootWindow.currentRoom = ""
                }
            }

            HousePlan2D {
                id: housePlan
                anchors.fill: parent
                opacity: rootWindow.mode3d ? 0 : 1
                visible: opacity > 0.001
                backend: rootWindow.smartHome
                nightMode: rootWindow.nightMode
                selectedRoomName: rootWindow.currentRoom
                topInset: safeRoot.safeTop
                coveredHeight: bottomSheet.coveredHeight
                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.motionStandardMs
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.motionStandardCurve
                    }
                }
                onRoomPicked: (name) => {
                    rootWindow.selectRoom(name)
                    rootWindow.currentTab = 0
                    bottomSheet.snapTo("half", true)
                }
                onViewReset: {
                    rootWindow.currentRoom = ""
                }
            }

            // Passive snowfall breeze: PointHandler never steals grabs from 3D/2D gestures.
            SnowfallItem {
                id: snowLayer
                anchors.fill: parent
                active: rootWindow.snowfallOn && rootWindow.active
                paused: !rootWindow.active
                fadeDuration: Theme.animSkyFade

                PointHandler {
                    target: null
                    onPointChanged: {
                        if (active)
                            snowLayer.pointerMoved(point.position.x, point.position.y)
                    }
                    onActiveChanged: {
                        if (!active)
                            snowLayer.clearPointer()
                    }
                }
            }
        }

        // Floating right-edge view controls inside top safe area
        ViewToolbar {
            id: viewToolbar
            anchors.top: parent.top
            anchors.topMargin: safeRoot.safeTop + Theme.space3
            anchors.right: parent.right
            anchors.rightMargin: safeRoot.safeRight + Theme.space3
            visible: bottomSheet.sheetState !== "full"
            opacity: bottomSheet.visualHeight < bottomSheet.fullHeight - 120 ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: Theme.motionStateMs }
            }
            mode3d: rootWindow.mode3d
            nightMode: rootWindow.nightMode
            fullWalls: rootWindow.fullWalls
            soundManager: rootWindow.audio
            onMode3dToggled: {
                rootWindow.mode3d = !rootWindow.mode3d
                if (!rootWindow.mode3d)
                    housePlan.requestRepaint()
            }
            onNightModeToggled: {
                rootWindow.nightMode = !rootWindow.nightMode
                if (!rootWindow.mode3d)
                    housePlan.requestRepaint()
            }
            onFullWallsToggled: {
                rootWindow.fullWalls = !rootWindow.fullWalls
            }
        }

        BottomSheet {
            id: bottomSheet
            anchors.fill: parent
            topInset: safeRoot.safeTop + Theme.space2
            bottomInset: navBar.height
            showRoomAndScenes: rootWindow.currentTab === 0

            backend: rootWindow.smartHome
            soundManager: rootWindow.audio
            currentRoom: rootWindow.currentRoom
            activeDeviceCount: rootWindow.activeDeviceCount
            totalDeviceCount: rootWindow.totalDeviceCount
            alertCount: rootWindow.alertCount
            primaryAlertText: rootWindow.primaryAlertText
            primaryTemperatureText: rootWindow.primaryTemperatureText
            primaryTemperatureLabel: rootWindow.primaryTemperatureLabel
            scenes: rootWindow.scenes

            onSceneTriggered: (sceneName) => {
                if (!rootWindow.smartHome)
                    return
                const err = rootWindow.smartHome.runScene(sceneName)
                rootWindow.run(err, rootWindow.sceneSoundFor(sceneName), "已执行场景「" + sceneName + "」")
            }

            roomRowContent: RoomChipRow {
                anchors.fill: parent
                anchors.bottomMargin: Theme.space2
                rooms: rootWindow.rooms
                currentRoom: rootWindow.currentRoom
                soundManager: rootWindow.audio
                onRoomSelected: (roomName) => rootWindow.selectRoom(roomName)
            }

            bodyContent: Item {
                id: tabHost
                anchors.fill: parent

                DevicePage {
                    id: devicePage
                    anchors.fill: parent
                    readonly property bool activePage: rootWindow.currentTab === 0
                    visible: activePage || opacity > 0.001
                    opacity: activePage ? 1 : 0
                    z: activePage ? 2 : 1
                    backend: rootWindow.smartHome
                    soundManager: rootWindow.audio
                    selectedRoom: rootWindow.currentRoom
                    onDeviceFocused: (roomName, deviceId) => {
                        if (roomName !== "")
                            rootWindow.selectRoom(roomName)
                    }
                    onClearRoomFilter: {
                        rootWindow.currentRoom = ""
                        houseScene.focusRoom("")
                        if (!rootWindow.mode3d)
                            housePlan.requestRepaint()
                    }
                    onResult: (error, msg) => rootWindow.showPageResult(error, msg)
                    Behavior on opacity {
                        NumberAnimation {
                            duration: devicePage.activePage ? Theme.motionTabInMs : Theme.motionTabOutMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStateCurve
                        }
                    }
                }

                ScenePage {
                    id: scenePage
                    anchors.fill: parent
                    readonly property bool activePage: rootWindow.currentTab === 1
                    visible: activePage || opacity > 0.001
                    opacity: activePage ? 1 : 0
                    z: activePage ? 2 : 1
                    backend: rootWindow.smartHome
                    soundManager: rootWindow.audio
                    onResult: (error, msg) => rootWindow.showPageResult(error, msg)
                    Behavior on opacity {
                        NumberAnimation {
                            duration: scenePage.activePage ? Theme.motionTabInMs : Theme.motionTabOutMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStateCurve
                        }
                    }
                }

                LogPage {
                    id: logPage
                    anchors.fill: parent
                    readonly property bool activePage: rootWindow.currentTab === 2
                    visible: activePage || opacity > 0.001
                    opacity: activePage ? 1 : 0
                    z: activePage ? 2 : 1
                    backend: rootWindow.smartHome
                    soundManager: rootWindow.audio
                    Behavior on opacity {
                        NumberAnimation {
                            duration: logPage.activePage ? Theme.motionTabInMs : Theme.motionTabOutMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStateCurve
                        }
                    }
                }

                SettingsPage {
                    id: settingsPage
                    anchors.fill: parent
                    readonly property bool activePage: rootWindow.currentTab === 3
                    visible: activePage || opacity > 0.001
                    opacity: activePage ? 1 : 0
                    z: activePage ? 2 : 1
                    backend: rootWindow.smartHome
                    soundManager: rootWindow.audio
                    skySettings: rootWindow.skyCfg
                    storage: mobileStorage
                    onResult: (error, msg) => rootWindow.showPageResult(error, msg)
                    onReplaySplashRequested: rootWindow.replaySplash()
                    Behavior on opacity {
                        NumberAnimation {
                            duration: settingsPage.activePage ? Theme.motionTabInMs : Theme.motionTabOutMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.motionStateCurve
                        }
                    }
                }
            }

            quickActionsContent: Item {
                anchors.left: parent.left
                anchors.right: parent.right
                implicitHeight: quickBar.implicitHeight + Theme.space2 * 2
                height: implicitHeight

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 1
                    color: Theme.borderSubtle
                }

                QuickActionsBar {
                    id: quickBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Theme.space4
                    anchors.rightMargin: Theme.space4
                    hasCurrentRoom: rootWindow.hasCurrentRoom
                    currentRoom: rootWindow.currentRoom
                    onToggleRoomLightRequested: rootWindow.toggleCurrentRoomLightWithUndo()
                    onAllPowerRequested: (on) => rootWindow.turnAllPowerWithUndo(on)
                }
            }
        }

        // Single Toast / Undo banner floating just above quick actions when
        // expanded, or right above the sheet top edge when collapsed.
        ToastBanner {
            id: toastBanner
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.space4
            anchors.rightMargin: Theme.space4
            y: bottomSheet.sheetState === "collapsed"
                ? (safeRoot.height - bottomSheet.coveredHeight - height - Theme.space2)
                : (safeRoot.height - bottomSheet.bottomInset - (Theme.hitTarget + Theme.space2 * 2) - height - Theme.space2)
            z: 20
            message: rootWindow.toastMessage
            kind: rootWindow.toastKind
            undoProgress: rootWindow.undoProgress
            soundManager: rootWindow.audio
            onUndoRequested: rootWindow.executeUndo()
            onCloseRequested: rootWindow.clearToast()
        }

        BottomNavBar {
            id: navBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            bottomInset: safeRoot.safeBottom + safeRoot.keyboardInset
            currentIndex: rootWindow.currentTab
            soundManager: rootWindow.audio
            onTabActivated: (index) => {
                Qt.inputMethod.hide()
                safeRoot.forceActiveFocus()
                rootWindow.currentTab = index
                if (bottomSheet.sheetState === "collapsed")
                    bottomSheet.snapTo("half", true)
            }
        }
    }

    StartupSplash {
        id: splashOverlay
        anchors.fill: parent
        z: 1000
        visible: startupState.active
        appActive: startupState.applicationActive
        topInset: safeRoot.safeTop
        bottomInset: safeRoot.safeBottom
    }

}
