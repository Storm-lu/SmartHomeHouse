pragma ComponentBehavior: Bound

import QtQuick
import SmartHomeHouse
import "deviceSymbols.js" as DeviceSymbols

// Main-app interactive 2D floor plan view for user-defined houses.
Canvas {
    id: plan
    anchors.fill: parent

    property var layout: ({})
    property var runtimeDevices: []
    property bool night: true
    property string selectedRoomName: ""
    property real drawerOffset: 0

    signal itemPicked(string roomName, string deviceId)

    readonly property var bounds: layout && layout.bounds ? layout.bounds : ({ x: 0, y: 0, width: 10, depth: 8, centerX: 5, centerY: 4 })
    readonly property var rooms: layout && layout.rooms ? layout.rooms : []
    readonly property var walls: layout && layout.walls ? layout.walls : []
    readonly property var openings: layout && layout.openings ? layout.openings : []
    readonly property var placedDevices: layout && layout.devices ? layout.devices : []

    transform: Translate { x: -plan.drawerOffset * 0.5 }

    onLayoutChanged: requestPaint()
    onRuntimeDevicesChanged: requestPaint()
    onNightChanged: requestPaint()
    onSelectedRoomNameChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function scaleFactor() {
        const bw = Math.max(3, Number(bounds.width || 10))
        const bd = Math.max(3, Number(bounds.depth || 8))
        return Math.min((width - 140) / bw, (height - 180) / bd)
    }

    function toWorld(sx, sy) {
        const s = scaleFactor()
        const cx = Number(bounds.centerX || 0)
        const cy = Number(bounds.centerY || 0)
        return {
            x: (sx - width * 0.5) / s + cx,
            y: (sy - height * 0.5) / s + cy
        }
    }

    function findProp(device, key, fallback) {
        if (!device || !device.props)
            return fallback
        const p = device.props.find(item => item.key === key)
        return p ? p.value : fallback
    }

    onPaint: {
        const c = getContext("2d")
        c.reset()
        // Transparent over the shared sky backdrop (Main.qml) so night meteors
        // stay visible behind the floor plan. The night dot grid is kept.
        c.clearRect(0, 0, width, height)

        if (night) {
            c.fillStyle = "rgba(154,166,191,0.10)"
            for (let gx = 0; gx < width; gx += 40) {
                for (let gy = 0; gy < height; gy += 40)
                    c.fillRect(gx, gy, 1.5, 1.5)
            }
        }

        const s = scaleFactor()
        const cx = Number(bounds.centerX || 0)
        const cy = Number(bounds.centerY || 0)
        c.translate(width * 0.5 - cx * s, height * 0.5 - cy * s)
        c.scale(s, s)

        // Room floor fills
        for (let i = 0; i < rooms.length; ++i) {
            const r = rooms[i]
            c.fillStyle = String(r.floor || "#c59f74")
            c.fillRect(r.x, r.y, r.width, r.depth)

            // Live light glow
            const litLights = runtimeDevices.filter(d => String(d.room) === String(r.name) && d.type === "Light" && d.on)
            if (litLights.length > 0) {
                const kelvin = Number(findProp(litLights[0], "colorTemp", 4000))
                const bright = Number(findProp(litLights[0], "brightness", 80))
                const lCol = Theme.lightColorForTemp(kelvin)
                const rcx = r.x + r.width * 0.5
                const rcy = r.y + r.depth * 0.5
                const rad = Math.max(r.width, r.depth) * 0.55
                const grad = c.createRadialGradient(rcx, rcy, 0.1, rcx, rcy, rad)
                grad.addColorStop(0, Qt.rgba(lCol.r, lCol.g, lCol.b, 0.14 + 0.34 * (bright / 100.0)))
                grad.addColorStop(1, Qt.rgba(lCol.r, lCol.g, lCol.b, 0))
                c.fillStyle = grad
                c.fillRect(r.x, r.y, r.width, r.depth)
            }

            if (selectedRoomName === String(r.name)) {
                c.strokeStyle = "#3ED6F5"
                c.lineWidth = 6 / s
                c.strokeRect(r.x, r.y, r.width, r.depth)
            }
        }

        // Walls
        c.lineCap = "round"
        for (let wi = 0; wi < walls.length; ++wi) {
            const w = walls[wi]
            c.strokeStyle = night ? "#6b7d9e" : "#8f8b8d"
            c.lineWidth = Number(w.thickness || 0.2)
            c.beginPath()
            c.moveTo(w.startX, w.startY)
            c.lineTo(w.endX, w.endY)
            c.stroke()
        }

        // Openings
        for (let oi = 0; oi < openings.length; ++oi) {
            const op = openings[oi]
            const ang = Number(op.rotation || 0) * Math.PI / 180.0
            const half = Number(op.width || 0.9) * 0.5
            const dx = Math.cos(ang) * half
            const dy = Math.sin(ang) * half
            c.strokeStyle = op.kind === "window" ? "#3ED6F5" : "#b88a62"
            c.lineWidth = op.kind === "window" ? 0.14 : 0.10
            c.beginPath()
            c.moveTo(op.x - dx, op.y - dy)
            c.lineTo(op.x + dx, op.y + dy)
            c.stroke()
        }

        // Placed devices with distinct type symbols
        for (let di = 0; di < placedDevices.length; ++di) {
            const d = placedDevices[di]
            const rt = runtimeDevices.find(item => String(item.id) === String(d.id))
            const isOn = rt ? Boolean(rt.on) : Boolean(d.powered)
            const devType = String(d.deviceType || "Light")
            const devColor = isOn ? Theme.accentForDeviceType(devType, "制冷") : "#5A6782"
            const radius = 14 / s
            c.beginPath()
            c.arc(d.x, d.y, radius, 0, Math.PI * 2)
            c.fillStyle = isOn ? Qt.rgba(devColor.r, devColor.g, devColor.b, 0.95) : "#222C42"
            c.fill()
            c.strokeStyle = isOn ? "#121826" : "#5A6782"
            c.lineWidth = 2.2 / s
            c.stroke()
            DeviceSymbols.drawDeviceGlyph(c, devType, d.x, d.y, radius, isOn ? "#0D1320" : "#9AA6BF")
        }

        // Room labels
        c.textAlign = "center"
        c.textBaseline = "middle"
        const fontSize = Math.max(0.24, Math.min(0.45, 16 / s))
        c.font = "bold " + fontSize + "px sans-serif"
        for (let ri = 0; ri < rooms.length; ++ri) {
            const r = rooms[ri]
            const rx = r.x + r.width * 0.5
            const ry = r.y + r.depth * 0.5
            const label = String(r.name) + " " + Number(r.area).toFixed(1) + "㎡"
            const boxW = Math.max(1.8, label.length * fontSize * 0.72)
            c.fillStyle = night ? "rgba(18,24,38,0.80)" : "rgba(250,248,244,0.88)"
            c.fillRect(rx - boxW * 0.5, ry - fontSize * 0.9, boxW, fontSize * 1.8)
            c.fillStyle = night ? "#F2F5FA" : "#17120d"
            c.fillText(label, rx, ry)
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: (e) => {
            const p = plan.toWorld(e.x, e.y)
            // Check devices first
            for (let di = 0; di < plan.placedDevices.length; ++di) {
                const d = plan.placedDevices[di]
                if (Math.hypot(p.x - d.x, p.y - d.y) <= 0.45) {
                    plan.itemPicked(String(d.roomName || ""), String(d.id))
                    return
                }
            }
            // Then rooms
            for (let ri = 0; ri < plan.rooms.length; ++ri) {
                const r = plan.rooms[ri]
                if (p.x >= r.x && p.x <= r.x + r.width && p.y >= r.y && p.y <= r.y + r.depth) {
                    plan.itemPicked(String(r.name), "")
                    return
                }
            }
        }
    }
}
