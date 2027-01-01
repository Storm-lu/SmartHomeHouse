pragma ComponentBehavior: Bound

import QtQuick
import SmartHomeHouse
import "../house.js" as H

// Mobile interactive 2D architectural blueprint copied from qml/Main.qml's Canvas.
// Keeps the exact desktop drawing (dot grid, furniture, room light glow, walls,
// doors/windows, selected highlight, door lock dot, room labels with live sensor/
// AC/curtain summary) while adding touch pan, pinch zoom, double-tap reset and
// tap-to-select positioned inside the visible area above the bottom sheet.
Item {
    id: plan2d

    property var backend: null
    property bool nightMode: true
    property string selectedRoomName: ""
    property real topInset: 0
    property real coveredHeight: 0

    // Interactive pan (blueprint pixels) and zoom multiplier
    property real panX: 0
    property real panY: 0
    property real zoom: 1.0
    property bool userTransformed: false

    readonly property var roomBounds: ({
        "客厅": [566, 849, 1096, 1250],
        "主卧": [553, 446, 1071, 824],
        "卧室1": [1096, 248, 1508, 668],
        "卧室2": [1534, 315, 1928, 666],
        "餐厅": [1096, 693, 1508, 1093],
        "厨房": [1508, 899, 1862, 1093],
        "卫生间": [1508, 690, 1862, 873],
        "阳台": [382, 929, 566, 1250]
    })

    // Bounding box of the default blueprint
    readonly property real blueprintCenterX: 1155
    readonly property real blueprintCenterY: 749
    readonly property real blueprintWidth: 1620
    readonly property real blueprintHeight: 1100

    readonly property real visibleHeight: Math.max(120, height - topInset - coveredHeight)
    readonly property real visibleCenterY: topInset + visibleHeight * 0.5
    readonly property real baseScale: width > 0 && height > 0
        ? Math.min((width - Theme.space4 * 2) / blueprintWidth, (visibleHeight - Theme.space4 * 2) / blueprintHeight)
        : 0.25
    readonly property real effectiveScale: baseScale * zoom

    // Animated framing when the sheet changes height or on reset
    property bool animatingReset: false
    Behavior on panX {
        enabled: plan2d.animatingReset
        NumberAnimation {
            duration: Theme.motionCameraMs
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on panY {
        enabled: plan2d.animatingReset
        NumberAnimation {
            duration: Theme.motionCameraMs
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }
    Behavior on zoom {
        enabled: plan2d.animatingReset
        NumberAnimation {
            duration: Theme.motionCameraMs
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.motionStandardCurve
        }
    }

    property var roomStates: H.rooms.map(r => ({
        name: r[0],
        lit: true,
        brightness: 80,
        colorTemp: 4000,
        acOn: false,
        acMode: "制冷",
        acTemp: 26,
        hasCurtain: false,
        curtainOpen: 60,
        hasSensor: false,
        sensorTemp: 0,
        doorLocked: true
    }))

    readonly property bool frontDoorLocked: {
        const st = roomStates.find(s => s.name === "客厅")
        return st ? st.doorLocked : true
    }

    signal roomPicked(string name)
    signal viewReset()

    function findProp(device, key, fallback) {
        if (!device || !device.props)
            return fallback
        const p = device.props.find(item => item.key === key)
        return p ? p.value : fallback
    }

    function syncRoomStates() {
        if (!backend)
            return
        const devices = backend.devices || []
        roomStates = H.rooms.map(r => {
            const roomName = r[0]
            const roomDevs = devices.filter(d => d.room === roomName)
            const litLights = roomDevs.filter(d => d.type === "Light" && d.on)
            const acs = roomDevs.filter(d => d.type === "AirConditioner")
            const activeAcs = acs.filter(d => d.on)
            const curtains = roomDevs.filter(d => d.type === "Curtain")
            const sensors = roomDevs.filter(d => d.type === "Sensor")
            const locks = roomDevs.filter(d => d.type === "DoorLock")

            let avgBright = 80
            let avgTemp = 4000
            if (litLights.length > 0) {
                let sumB = 0
                let sumK = 0
                for (let i = 0; i < litLights.length; ++i) {
                    sumB += Number(findProp(litLights[i], "brightness", 80))
                    sumK += Number(findProp(litLights[i], "colorTemp", 4000))
                }
                avgBright = Math.round(sumB / litLights.length)
                avgTemp = Math.round(sumK / litLights.length)
            }

            const mainAc = activeAcs.length > 0 ? activeAcs[0] : (acs.length > 0 ? acs[0] : null)
            const mainCurtain = curtains.length > 0 ? curtains[0] : null
            const mainSensor = sensors.length > 0 ? sensors[0] : null

            return {
                name: roomName,
                lit: litLights.length > 0,
                brightness: avgBright,
                colorTemp: avgTemp,
                acOn: activeAcs.length > 0,
                acMode: mainAc ? String(findProp(mainAc, "mode", "制冷")) : "制冷",
                acTemp: mainAc ? Number(findProp(mainAc, "temp", 26)) : 26,
                hasCurtain: mainCurtain !== null,
                curtainOpen: mainCurtain ? Number(findProp(mainCurtain, "open", 60)) : 60,
                hasSensor: mainSensor !== null,
                sensorTemp: mainSensor ? Number(findProp(mainSensor, "reading", 24.5)) : 0,
                doorLocked: locks.every(lk => String(findProp(lk, "locked", "已上锁")) === "已上锁")
            }
        })
        if (visible)
            canvas.requestPaint()
    }

    function resetView() {
        animatingReset = true
        panX = 0
        panY = 0
        zoom = 1.0
        userTransformed = false
        resetTimer.restart()
        canvas.requestPaint()
    }

    function screenToBlueprint(sx, sy) {
        const s = effectiveScale
        const ox = width * 0.5 - (blueprintCenterX - panX) * s
        const oy = visibleCenterY - (blueprintCenterY - panY) * s
        return { x: (sx - ox) / s, y: (sy - oy) / s }
    }

    function requestRepaint() {
        canvas.requestPaint()
    }

    Timer {
        id: resetTimer
        interval: Theme.motionCameraMs + 40
        onTriggered: plan2d.animatingReset = false
    }

    Connections {
        target: plan2d.backend
        function onStateChanged() { plan2d.syncRoomStates() }
    }

    onNightModeChanged: if (visible) canvas.requestPaint()
    onSelectedRoomNameChanged: if (visible) canvas.requestPaint()
    onEffectiveScaleChanged: if (visible) canvas.requestPaint()
    onPanXChanged: if (visible) canvas.requestPaint()
    onPanYChanged: if (visible) canvas.requestPaint()
    onVisibleCenterYChanged: if (visible) canvas.requestPaint()
    onVisibleChanged: if (visible) canvas.requestPaint()
    Component.onCompleted: syncRoomStates()

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            const c = getContext("2d")
            c.reset()
            // Keep transparent so the shared sky backdrop (and meteors at night) shows through.
            c.clearRect(0, 0, width, height)

            if (plan2d.nightMode) {
                c.fillStyle = "rgba(154,166,191,0.10)"
                for (let gx = 0; gx < width; gx += 40) {
                    for (let gy = 0; gy < height; gy += 40)
                        c.fillRect(gx, gy, 1.5, 1.5)
                }
            }

            const s = plan2d.effectiveScale
            if (s <= 0)
                return

            c.save()
            c.translate(
                width * 0.5 - (plan2d.blueprintCenterX - plan2d.panX) * s,
                plan2d.visibleCenterY - (plan2d.blueprintCenterY - plan2d.panY) * s
            )
            c.scale(s, s)

            const line = (w, t, color) => {
                c.strokeStyle = color
                c.lineWidth = t
                c.beginPath()
                c.moveTo(w[0], w[1])
                c.lineTo(w[2], w[3])
                c.stroke()
            }

            for (const b of H.items) {
                const w = b[2] - b[0]
                const h = b[3] - b[1]
                c.save()
                c.translate(b[0] + w / 2, b[1] + h / 2)
                c.rotate(-(b[8] || 0) * Math.PI / 180)
                c.beginPath()
                if (b[7])
                    c.ellipse(-w / 2, -h / 2, w, h)
                else
                    c.rect(-w / 2, -h / 2, w, h)
                c.fillStyle = b[6]
                c.fill()
                if (b[5] !== 0) {
                    c.lineWidth = 1
                    c.strokeStyle = plan2d.nightMode ? "#3a4a6b" : "#6d665e"
                    c.stroke()
                }
                c.restore()
            }

            // Live radial lighting glow per room following brightness + colorTemp
            for (let i = 0; i < H.rooms.length; ++i) {
                const r = H.rooms[i]
                const st = plan2d.roomStates[i]
                if (!st || !st.lit)
                    continue
                const lCol = Theme.lightColorForTemp(st.colorTemp)
                const alpha = 0.14 + 0.36 * (st.brightness / 100.0)
                const grad = c.createRadialGradient(r[1], r[2], 12, r[1], r[2], 210)
                grad.addColorStop(0, Qt.rgba(lCol.r, lCol.g, lCol.b, alpha))
                grad.addColorStop(1, Qt.rgba(lCol.r, lCol.g, lCol.b, 0))
                c.fillStyle = grad
                c.fillRect(r[1] - 220, r[2] - 220, 440, 440)
            }

            H.walls.forEach(w => line(w, w[4] || 25, plan2d.nightMode ? "#6b7d9e" : "#8f8b8d"))
            H.windows.forEach(w => {
                line(w, 22, plan2d.nightMode ? "#465878" : "#8f8b8d")
                line(w, 10, "#3ED6F5")
            })
            H.doors.forEach(d => line(d, 5, "#b88a62"))

            // Selected room highlight rectangle
            if (plan2d.selectedRoomName !== "") {
                const b = plan2d.roomBounds[plan2d.selectedRoomName]
                if (b) {
                    c.strokeStyle = "#3ED6F5"
                    c.lineWidth = 6
                    c.strokeRect(b[0], b[1], b[2] - b[0], b[3] - b[1])
                }
            }

            // Entrance door lock status indicator
            c.beginPath()
            c.arc(1143, 1237, 16, 0, Math.PI * 2)
            c.fillStyle = plan2d.frontDoorLocked ? "#34D399" : "#FF4D5E"
            c.fill()
            c.strokeStyle = "#121826"
            c.lineWidth = 4
            c.stroke()

            // Room titles + live compact state summary
            c.textAlign = "center"
            for (let j = 0; j < H.rooms.length; ++j) {
                const r = H.rooms[j]
                const st = plan2d.roomStates[j]
                const cx = r[1]
                const cy = r[2]

                c.fillStyle = plan2d.nightMode ? "rgba(18,24,38,0.78)" : "rgba(250,248,244,0.86)"
                c.fillRect(cx - 88, cy - 28, 176, st && (st.hasSensor || st.acOn || st.hasCurtain) ? 62 : 40)

                c.fillStyle = plan2d.nightMode ? "#F2F5FA" : "#17120d"
                c.font = "bold 21px sans-serif"
                c.fillText(r[0] + " " + r[3] + "㎡", cx, cy - 2)

                if (st) {
                    const parts = []
                    if (st.hasSensor)
                        parts.push(st.sensorTemp.toFixed(1) + "°C")
                    if (st.acOn)
                        parts.push(st.acMode + st.acTemp + "°")
                    if (st.hasCurtain)
                        parts.push("帘" + st.curtainOpen + "%")
                    if (parts.length > 0) {
                        c.fillStyle = plan2d.nightMode ? "#3ED6F5" : "#0b5c73"
                        c.font = "bold 17px sans-serif"
                        c.fillText(parts.join(" · "), cx, cy + 24)
                    }
                }
            }

            c.restore()
        }
    }

    // Restrict gestures to the area above the bottom sheet so touches on the
    // page's Flickable are never treated as pan/zoom of the plan behind it.
    Item {
        id: gestureSurface
        x: 0
        y: 0
        width: plan2d.width
        height: Math.max(0, plan2d.height - plan2d.coveredHeight)

        // One-finger pan
        DragHandler {
            id: panDrag
            target: null
            minimumPointCount: 1
            maximumPointCount: 1
            dragThreshold: 8
            property real startPanX: 0
            property real startPanY: 0
            onActiveChanged: {
                if (active) {
                    plan2d.animatingReset = false
                    plan2d.userTransformed = true
                    startPanX = plan2d.panX
                    startPanY = plan2d.panY
                }
            }
            onTranslationChanged: {
                if (!active || plan2d.effectiveScale <= 0)
                    return
                const nextX = startPanX + translation.x / plan2d.effectiveScale
                const nextY = startPanY + translation.y / plan2d.effectiveScale
                plan2d.panX = Math.max(-900, Math.min(900, nextX))
                plan2d.panY = Math.max(-700, Math.min(700, nextY))
            }
        }

        // Two-finger pinch zoom + pan
        PinchHandler {
            id: pinchZoom
            target: null
            minimumPointCount: 2
            maximumPointCount: 2
            property real startZoom: 1
            property real lastCx: 0
            property real lastCy: 0
            onActiveChanged: {
                if (active) {
                    plan2d.animatingReset = false
                    plan2d.userTransformed = true
                    startZoom = plan2d.zoom
                    lastCx = centroid.position.x
                    lastCy = centroid.position.y
                }
            }
            onActiveScaleChanged: {
                if (!active)
                    return
                plan2d.zoom = Math.max(0.65, Math.min(4.0, startZoom * activeScale))
            }
            onCentroidChanged: {
                if (!active || plan2d.effectiveScale <= 0)
                    return
                const dx = centroid.position.x - lastCx
                const dy = centroid.position.y - lastCy
                lastCx = centroid.position.x
                lastCy = centroid.position.y
                plan2d.panX = Math.max(-900, Math.min(900, plan2d.panX + dx / plan2d.effectiveScale))
                plan2d.panY = Math.max(-700, Math.min(700, plan2d.panY + dy / plan2d.effectiveScale))
            }
        }

        // Tap to select a room, double-tap to reset (drags are ignored automatically)
        TapHandler {
            id: tapHandler
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onSingleTapped: (eventPoint) => {
                if (panDrag.active || pinchZoom.active)
                    return
                const bp = plan2d.screenToBlueprint(eventPoint.position.x, eventPoint.position.y)
                for (let i = 0; i < H.rooms.length; ++i) {
                    const name = H.rooms[i][0]
                    const b = plan2d.roomBounds[name]
                    if (b && bp.x >= b[0] && bp.x <= b[2] && bp.y >= b[1] && bp.y <= b[3]) {
                        plan2d.roomPicked(name)
                        return
                    }
                }
            }
            onDoubleTapped: {
                plan2d.resetView()
                plan2d.viewReset()
            }
        }
    }
}
