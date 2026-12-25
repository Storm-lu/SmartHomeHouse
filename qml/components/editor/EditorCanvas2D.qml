pragma ComponentBehavior: Bound

import QtQuick
import SmartHomeHouse

// Interactive top-down 2D CAD-like canvas for designing rooms, walls, doors,
// windows and placing smart device markers in meters (0.1 m snap, 1 m major grid).
Item {
    id: root
    clip: true

    property var editor: null
    property real pixelsPerMeter: 56
    property real panX: 4.5        // World coordinate at canvas center (meters)
    property real panY: 3.5

    property real cursorWorldX: 0
    property real cursorWorldY: 0
    property bool panning: false
    property real panStartX: 0
    property real panStartY: 0
    property real panOriginX: 0
    property real panOriginY: 0
    property bool spaceHeld: false

    // Active drag states
    property bool drawingRoom: false
    property real dragStartX: 0
    property real dragStartY: 0
    property real dragCurrX: 0
    property real dragCurrY: 0

    property bool chainingWall: false
    property real wallAnchorX: 0
    property real wallAnchorY: 0

    property string draggingItemId: ""
    property string draggingEndpoint: ""   // "" | "start" | "end"
    property real moveOffsetX: 0
    property real moveOffsetY: 0
    property bool shiftHeld: false

    property var ghostPreview: null

    readonly property var layout: editor ? editor.layout : ({})
    readonly property var rooms: layout && layout.rooms ? layout.rooms : []
    readonly property var walls: layout && layout.walls ? layout.walls : []
    readonly property var openings: layout && layout.openings ? layout.openings : []
    readonly property var devices: layout && layout.devices ? layout.devices : []
    readonly property string selectedId: editor ? editor.selectedId : ""
    readonly property string activeTool: editor ? editor.activeTool : "select"

    signal statusReported(string msg, bool isError)

    function worldToScreenX(wx) { return width * 0.5 + (wx - panX) * pixelsPerMeter }
    function worldToScreenY(wy) { return height * 0.5 + (wy - panY) * pixelsPerMeter }
    function screenToWorldX(sx) { return (sx - width * 0.5) / pixelsPerMeter + panX }
    function screenToWorldY(sy) { return (sy - height * 0.5) / pixelsPerMeter + panY }

    function snap(val) { return Math.round(val * 10.0) / 10.0 }

    function hexToRgba(hex, alpha) {
        const s = String(hex || "#c59f74").replace("#", "")
        if (s.length !== 6)
            return "rgba(197,159,116," + alpha + ")"
        const r = parseInt(s.substring(0, 2), 16)
        const g = parseInt(s.substring(2, 4), 16)
        const b = parseInt(s.substring(4, 6), 16)
        return "rgba(" + r + "," + g + "," + b + "," + alpha + ")"
    }

    function cancelActiveToolOperation() {
        drawingRoom = false
        chainingWall = false
        draggingItemId = ""
        draggingEndpoint = ""
        ghostPreview = null
        canvas.requestPaint()
    }

    function fitToContent() {
        if (!layout || !layout.bounds)
            return
        const b = layout.bounds
        const bw = Math.max(4, Number(b.width || 10))
        const bd = Math.max(4, Number(b.depth || 8))
        panX = Number(b.centerX || 5)
        panY = Number(b.centerY || 4)
        pixelsPerMeter = Math.max(24, Math.min(120, Math.min((width - 100) / bw, (height - 100) / bd)))
        canvas.requestPaint()
    }

    function constrainedWallEnd(ax, ay, tx, ty) {
        let ex = tx
        let ey = ty
        if (editor) {
            const sp = editor.snapPoint(tx, ty, 0.28)
            ex = Number(sp.x)
            ey = Number(sp.y)
        } else {
            ex = snap(tx)
            ey = snap(ty)
        }
        if (!shiftHeld) {
            if (Math.abs(ex - ax) >= Math.abs(ey - ay))
                ey = ay
            else
                ex = ax
        }
        return { x: ex, y: ey }
    }

    onLayoutChanged: canvas.requestPaint()
    onSelectedIdChanged: canvas.requestPaint()
    onActiveToolChanged: cancelActiveToolOperation()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.fillStyle = "#0D1320"
            c.fillRect(0, 0, width, height)

            const ppm = root.pixelsPerMeter
            const minWX = Math.floor(root.screenToWorldX(0)) - 1
            const maxWX = Math.ceil(root.screenToWorldX(width)) + 1
            const minWY = Math.floor(root.screenToWorldY(0)) - 1
            const maxWY = Math.ceil(root.screenToWorldY(height)) + 1

            // Minor 0.1m grid (only draw when zoomed in enough)
            if (ppm >= 48) {
                c.strokeStyle = "rgba(154,166,191,0.06)"
                c.lineWidth = 1
                c.beginPath()
                for (let mx = minWX; mx <= maxWX; mx += 0.5) {
                    const sx = root.worldToScreenX(mx)
                    c.moveTo(sx, 0); c.lineTo(sx, height)
                }
                for (let my = minWY; my <= maxWY; my += 0.5) {
                    const sy = root.worldToScreenY(my)
                    c.moveTo(0, sy); c.lineTo(width, sy)
                }
                c.stroke()
            }

            // Major 1m architectural grid
            c.strokeStyle = "rgba(154,166,191,0.16)"
            c.lineWidth = 1
            c.beginPath()
            for (let gx = minWX; gx <= maxWX; ++gx) {
                const sx = root.worldToScreenX(gx)
                c.moveTo(sx, 0); c.lineTo(sx, height)
            }
            for (let gy = minWY; gy <= maxWY; ++gy) {
                const sy = root.worldToScreenY(gy)
                c.moveTo(0, sy); c.lineTo(width, sy)
            }
            c.stroke()

            // Origin cross-hair
            const ox = root.worldToScreenX(0)
            const oy = root.worldToScreenY(0)
            c.strokeStyle = "rgba(62,214,245,0.35)"
            c.lineWidth = 1.5
            c.beginPath()
            c.moveTo(ox - 10, oy); c.lineTo(ox + 10, oy)
            c.moveTo(ox, oy - 10); c.lineTo(ox, oy + 10)
            c.stroke()

            // Rooms
            for (let i = 0; i < root.rooms.length; ++i) {
                const r = root.rooms[i]
                const x = root.worldToScreenX(r.x)
                const y = root.worldToScreenY(r.y)
                const w = Number(r.width) * ppm
                const h = Number(r.depth) * ppm
                const isSel = String(r.id) === root.selectedId

                c.fillStyle = root.hexToRgba(r.floor, 0.78)
                c.fillRect(x, y, w, h)

                if (isSel) {
                    c.strokeStyle = "#3ED6F5"
                    c.lineWidth = 3
                    c.strokeRect(x, y, w, h)
                }

                // Room label & area
                c.textAlign = "center"
                c.textBaseline = "middle"
                const cx = x + w * 0.5
                const cy = y + h * 0.5
                c.fillStyle = "rgba(18,24,38,0.82)"
                const lbl = String(r.name) + " (" + Number(r.area).toFixed(1) + "㎡)"
                const bw = Math.max(84, lbl.length * 10 + 18)
                c.fillRect(cx - bw * 0.5, cy - 15, bw, 30)
                c.fillStyle = "#F2F5FA"
                c.font = "bold 13px sans-serif"
                c.fillText(lbl, cx, cy)

                // Dimension hints on selected room
                if (isSel) {
                    c.fillStyle = "#3ED6F5"
                    c.font = "bold 12px sans-serif"
                    c.fillText(Number(r.width).toFixed(1) + " m", cx, y - 10)
                    c.fillText(Number(r.depth).toFixed(1) + " m", x + w + 26, cy)
                }
            }

            // Walls
            c.lineCap = "round"
            for (let wi = 0; wi < root.walls.length; ++wi) {
                const w = root.walls[wi]
                const x1 = root.worldToScreenX(w.startX)
                const y1 = root.worldToScreenY(w.startY)
                const x2 = root.worldToScreenX(w.endX)
                const y2 = root.worldToScreenY(w.endY)
                const isSel = String(w.id) === root.selectedId
                c.strokeStyle = isSel ? "#3ED6F5" : "#C5D0E6"
                c.lineWidth = Math.max(4, Number(w.thickness || 0.2) * ppm)
                c.beginPath()
                c.moveTo(x1, y1); c.lineTo(x2, y2)
                c.stroke()

                // Endpoint drag handles when selected
                if (isSel) {
                    c.fillStyle = "#FFB547"
                    c.beginPath(); c.arc(x1, y1, 7, 0, Math.PI * 2); c.fill()
                    c.beginPath(); c.arc(x2, y2, 7, 0, Math.PI * 2); c.fill()
                    c.fillStyle = "#3ED6F5"
                    c.font = "bold 12px sans-serif"
                    c.textAlign = "center"
                    c.fillText(Number(w.length).toFixed(2) + " m", (x1 + x2) * 0.5, (y1 + y2) * 0.5 - 12)
                }
            }

            // Openings (doors & windows)
            for (let oi = 0; oi < root.openings.length; ++oi) {
                const op = root.openings[oi]
                const ang = Number(op.rotation || 0) * Math.PI / 180.0
                const half = Number(op.width || 0.9) * 0.5
                const x1 = root.worldToScreenX(op.x - Math.cos(ang) * half)
                const y1 = root.worldToScreenY(op.y - Math.sin(ang) * half)
                const x2 = root.worldToScreenX(op.x + Math.cos(ang) * half)
                const y2 = root.worldToScreenY(op.y + Math.sin(ang) * half)
                const isSel = String(op.id) === root.selectedId

                c.strokeStyle = isSel ? "#FFB547" : (op.kind === "window" ? "#3ED6F5" : "#B88A62")
                c.lineWidth = Math.max(8, 0.16 * ppm)
                c.beginPath()
                c.moveTo(x1, y1); c.lineTo(x2, y2)
                c.stroke()

                c.fillStyle = "#0D1320"
                c.font = "bold 11px sans-serif"
                c.textAlign = "center"
                c.textBaseline = "middle"
                c.fillText(op.kind === "window" ? "窗" : "门", (x1 + x2) * 0.5, (y1 + y2) * 0.5)
            }

            // Placed devices
            for (let di = 0; di < root.devices.length; ++di) {
                const d = root.devices[di]
                const sx = root.worldToScreenX(d.x)
                const sy = root.worldToScreenY(d.y)
                const isSel = String(d.id) === root.selectedId
                const col = Theme.accentForDeviceType(String(d.deviceType), "制冷")

                c.beginPath()
                c.arc(sx, sy, isSel ? 13 : 10, 0, Math.PI * 2)
                c.fillStyle = Qt.rgba(col.r, col.g, col.b, 1.0)
                c.fill()
                c.strokeStyle = isSel ? "#FFFFFF" : "#121826"
                c.lineWidth = isSel ? 3 : 2
                c.stroke()

                c.fillStyle = "#F2F5FA"
                c.font = "bold 11px sans-serif"
                c.textAlign = "center"
                c.fillText(String(d.id), sx, sy + 20)
            }

            // Active room drag preview
            if (root.drawingRoom) {
                const x1 = Math.min(root.dragStartX, root.dragCurrX)
                const y1 = Math.min(root.dragStartY, root.dragCurrY)
                const w = Math.abs(root.dragCurrX - root.dragStartX)
                const h = Math.abs(root.dragCurrY - root.dragStartY)
                const valid = w >= 0.8 && h >= 0.8
                const sx = root.worldToScreenX(x1)
                const sy = root.worldToScreenY(y1)
                const sw = w * ppm
                const sh = h * ppm
                c.fillStyle = valid ? "rgba(62,214,245,0.18)" : "rgba(255,77,94,0.22)"
                c.fillRect(sx, sy, sw, sh)
                c.strokeStyle = valid ? "#3ED6F5" : "#FF4D5E"
                c.lineWidth = 2
                c.strokeRect(sx, sy, sw, sh)
                c.fillStyle = valid ? "#F2F5FA" : "#FF707E"
                c.font = "bold 13px sans-serif"
                c.textAlign = "center"
                c.fillText(w.toFixed(1) + " × " + h.toFixed(1) + " m (" + (w * h).toFixed(1) + "㎡)", sx + sw * 0.5, sy + sh * 0.5)
            }

            // Active wall chaining preview
            if (root.chainingWall) {
                const x1 = root.worldToScreenX(root.wallAnchorX)
                const y1 = root.worldToScreenY(root.wallAnchorY)
                const end = root.constrainedWallEnd(root.wallAnchorX, root.wallAnchorY, root.cursorWorldX, root.cursorWorldY)
                const x2 = root.worldToScreenX(end.x)
                const y2 = root.worldToScreenY(end.y)
                const len = Math.hypot(end.x - root.wallAnchorX, end.y - root.wallAnchorY)
                c.strokeStyle = "#3ED6F5"
                c.lineWidth = Math.max(4, 0.2 * ppm)
                c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke()
                c.fillStyle = "#3ED6F5"
                c.font = "bold 13px sans-serif"
                c.textAlign = "center"
                c.fillText(len.toFixed(2) + " m", (x1 + x2) * 0.5, (y1 + y2) * 0.5 - 12)
            }

            // Ghost preview for door / window / device placement
            if (root.ghostPreview) {
                const g = root.ghostPreview
                const ok = Boolean(g.valid)
                if (root.activeTool === "door" || root.activeTool === "window") {
                    if (g.x !== undefined && g.y !== undefined) {
                        const ang = Number(g.angle || 0) * Math.PI / 180.0
                        const half = Number(g.width || 0.9) * 0.5
                        const gx1 = root.worldToScreenX(g.x - Math.cos(ang) * half)
                        const gy1 = root.worldToScreenY(g.y - Math.sin(ang) * half)
                        const gx2 = root.worldToScreenX(g.x + Math.cos(ang) * half)
                        const gy2 = root.worldToScreenY(g.y + Math.sin(ang) * half)
                        c.strokeStyle = ok ? "#34D399" : "#FF4D5E"
                        c.lineWidth = 10
                        c.beginPath(); c.moveTo(gx1, gy1); c.lineTo(gx2, gy2); c.stroke()
                    }
                } else if (root.activeTool === "device") {
                    const gx = root.worldToScreenX(g.x !== undefined ? g.x : root.cursorWorldX)
                    const gy = root.worldToScreenY(g.y !== undefined ? g.y : root.cursorWorldY)
                    c.beginPath(); c.arc(gx, gy, 11, 0, Math.PI * 2)
                    c.fillStyle = ok ? "rgba(52,211,153,0.45)" : "rgba(255,77,94,0.45)"
                    c.fill()
                    c.strokeStyle = ok ? "#34D399" : "#FF4D5E"
                    c.lineWidth = 2
                    c.stroke()
                }
                if (!ok && g.reason) {
                    const tx = root.worldToScreenX(root.cursorWorldX)
                    const ty = root.worldToScreenY(root.cursorWorldY) - 24
                    c.fillStyle = "#FF707E"
                    c.font = "bold 12px sans-serif"
                    c.textAlign = "center"
                    c.fillText(String(g.reason), tx, ty)
                }
            }
        }
    }

    // Friendly empty-state guide
    Rectangle {
        visible: root.rooms.length === 0 && root.walls.length === 0 && !root.drawingRoom && !root.chainingWall
        anchors.centerIn: parent
        width: 340
        height: 82
        radius: Theme.radiusCard
        color: Theme.pillOverlayBg
        border.width: 1
        border.color: Theme.borderStrong

        Text {
            anchors.centerIn: parent
            text: root.activeTool === "room"
                ? "在画布上按住左键拖拽，绘制第一个房间"
                : "点击左侧「房间区域」，在画布上拖拽绘制第一个房间"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontBody
            color: Theme.textPrimary
            textFormat: Text.PlainText
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.panning || root.spaceHeld ? Qt.ClosedHandCursor
            : (root.activeTool === "select" ? Qt.ArrowCursor : Qt.CrossCursor)

        onPressed: (e) => {
            root.shiftHeld = (e.modifiers & Qt.ShiftModifier) !== 0
            const wx = root.snap(root.screenToWorldX(e.x))
            const wy = root.snap(root.screenToWorldY(e.y))
            root.cursorWorldX = wx
            root.cursorWorldY = wy

            if (e.button === Qt.MiddleButton || root.spaceHeld) {
                root.panning = true
                root.panStartX = e.x
                root.panStartY = e.y
                root.panOriginX = root.panX
                root.panOriginY = root.panY
                return
            }

            if (e.button === Qt.RightButton) {
                root.cancelActiveToolOperation()
                return
            }

            if (!root.editor)
                return

            if (root.activeTool === "room") {
                const sp = root.editor.snapPoint(wx, wy, 0.25)
                root.drawingRoom = true
                root.dragStartX = Number(sp.x)
                root.dragStartY = Number(sp.y)
                root.dragCurrX = root.dragStartX
                root.dragCurrY = root.dragStartY
                canvas.requestPaint()
                return
            }

            if (root.activeTool === "wall") {
                const sp = root.editor.snapPoint(wx, wy, 0.28)
                if (!root.chainingWall) {
                    root.chainingWall = true
                    root.wallAnchorX = Number(sp.x)
                    root.wallAnchorY = Number(sp.y)
                } else {
                    const end = root.constrainedWallEnd(root.wallAnchorX, root.wallAnchorY, wx, wy)
                    const err = root.editor.addWallSegment(root.wallAnchorX, root.wallAnchorY, end.x, end.y)
                    if (err) {
                        root.statusReported(err, true)
                    } else {
                        root.wallAnchorX = end.x
                        root.wallAnchorY = end.y
                    }
                }
                canvas.requestPaint()
                return
            }

            if (root.activeTool === "door" || root.activeTool === "window") {
                const err = root.editor.addOpeningAt(root.activeTool, wx, wy)
                root.statusReported(err || (root.activeTool === "door" ? "已添加门" : "已添加窗户"), Boolean(err))
                canvas.requestPaint()
                return
            }

            if (root.activeTool === "device") {
                const err = root.editor.addDeviceAt(root.editor.pendingDeviceType, wx, wy)
                root.statusReported(err || "已添加设备", Boolean(err))
                canvas.requestPaint()
                return
            }

            // Select / move mode: check wall endpoint drag handles first
            if (root.selectedId !== "") {
                for (let wi = 0; wi < root.walls.length; ++wi) {
                    const w = root.walls[wi]
                    if (String(w.id) !== root.selectedId)
                        continue
                    const d1 = Math.hypot(e.x - root.worldToScreenX(w.startX), e.y - root.worldToScreenY(w.startY))
                    const d2 = Math.hypot(e.x - root.worldToScreenX(w.endX), e.y - root.worldToScreenY(w.endY))
                    if (d1 <= 12) {
                        root.draggingItemId = String(w.id)
                        root.draggingEndpoint = "start"
                        return
                    }
                    if (d2 <= 12) {
                        root.draggingItemId = String(w.id)
                        root.draggingEndpoint = "end"
                        return
                    }
                }
            }

            const hitId = root.editor.hitTest(wx, wy)
            root.editor.selectedId = hitId
            if (hitId !== "") {
                const sel = root.editor.selectedItem
                root.draggingItemId = hitId
                root.draggingEndpoint = ""
                root.moveOffsetX = wx - Number(sel.x || 0)
                root.moveOffsetY = wy - Number(sel.y || 0)
            }
            canvas.requestPaint()
        }

        onPositionChanged: (e) => {
            root.shiftHeld = (e.modifiers & Qt.ShiftModifier) !== 0
            if (root.panning) {
                root.panX = root.panOriginX - (e.x - root.panStartX) / root.pixelsPerMeter
                root.panY = root.panOriginY - (e.y - root.panStartY) / root.pixelsPerMeter
                canvas.requestPaint()
                return
            }

            const wx = root.snap(root.screenToWorldX(e.x))
            const wy = root.snap(root.screenToWorldY(e.y))
            root.cursorWorldX = wx
            root.cursorWorldY = wy

            if (root.drawingRoom && root.editor) {
                const sp = root.editor.snapPoint(wx, wy, 0.25)
                root.dragCurrX = Number(sp.x)
                root.dragCurrY = Number(sp.y)
                canvas.requestPaint()
                return
            }

            if (root.chainingWall) {
                canvas.requestPaint()
                return
            }

            if (root.draggingItemId !== "" && root.editor && (e.buttons & Qt.LeftButton)) {
                if (root.draggingEndpoint === "start" || root.draggingEndpoint === "end") {
                    root.editor.moveWallEndpoint(
                        root.draggingItemId, root.draggingEndpoint === "end", wx, wy, true
                    )
                } else {
                    root.editor.moveItemTo(
                        root.draggingItemId, wx - root.moveOffsetX, wy - root.moveOffsetY, true
                    )
                }
                canvas.requestPaint()
                return
            }

            if (root.editor && (root.activeTool === "door" || root.activeTool === "window")) {
                root.ghostPreview = root.editor.previewOpeningAt(root.activeTool, wx, wy)
                canvas.requestPaint()
            } else if (root.editor && root.activeTool === "device") {
                root.ghostPreview = root.editor.previewDeviceAt(root.editor.pendingDeviceType, wx, wy)
                canvas.requestPaint()
            }
        }

        onReleased: (e) => {
            if (root.panning) {
                root.panning = false
                return
            }
            if (root.drawingRoom && root.editor) {
                const err = root.editor.addRoomRect(
                    root.dragStartX, root.dragStartY,
                    root.dragCurrX - root.dragStartX,
                    root.dragCurrY - root.dragStartY
                )
                root.drawingRoom = false
                if (err)
                    root.statusReported(err, true)
                else
                    root.statusReported("已创建房间并自动合并共享墙", false)
                canvas.requestPaint()
                return
            }
            root.draggingItemId = ""
            root.draggingEndpoint = ""
        }

        onWheel: (w) => {
            const factor = w.angleDelta.y > 0 ? 1.15 : 0.87
            root.pixelsPerMeter = Math.max(20, Math.min(180, root.pixelsPerMeter * factor))
            canvas.requestPaint()
        }
    }
}
