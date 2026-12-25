import QtQuick
import SmartHomeHouse
import "house.js" as H

Rectangle {
    id: splash
    anchors.fill: parent
    color: "#0d1320"
    property real t: 0          // timeline, 0 to 1
    property SoundManager soundManager: null
    signal finished()

    function clamp(v) { return Math.max(0, Math.min(1, v)) }
    function skip() {
        if (!run.running && !fade.running) return
        if (soundManager)
            soundManager.play(SoundManager.Click)
        run.stop()
        t = 1
        fade.stop()
        fade.start()
    }
    onTChanged: art.requestPaint()
    onSoundManagerChanged: if (soundManager) soundManager.playStartupOnce()
    Component.onCompleted: if (soundManager) soundManager.playStartupOnce()

    NumberAnimation {
        id: run
        target: splash; property: "t"
        from: 0; to: 1; duration: 3200
        running: true
        onFinished: fade.start()
    }
    SequentialAnimation {
        id: fade
        PauseAnimation { duration: 300 }
        ScriptAction { script: splash.finished() }
        NumberAnimation { target: splash; property: "opacity"; to: 0; duration: 700 }
        PropertyAction { target: splash; property: "visible"; value: false }
    }

    Canvas {
        id: art
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d")
            c.reset()
            const s = Math.min(width / 1900, height / 1400)
            c.translate(width / 2 - 1155 * s, height * 0.42 - 749 * s)
            c.scale(s, s)

            // 1. lamps light up room by room
            H.rooms.forEach((r, i) => {
                const a = splash.clamp((splash.t - 0.6 - i * 0.04) * 8)
                const g = c.createRadialGradient(r[1], r[2], 0, r[1], r[2], 200)
                g.addColorStop(0, Qt.rgba(1, 0.77, 0.42, 0.55 * a))
                g.addColorStop(1, Qt.rgba(1, 0.7, 0.35, 0))
                c.fillStyle = g
                c.fillRect(r[1] - 200, r[2] - 200, 400, 400)
            })

            // 2. walls and windows draw themselves
            const lines = H.walls.concat(H.windows)
            c.strokeStyle = "#9fd4ff"
            c.lineWidth = 7
            c.lineCap = "round"
            lines.forEach((w, i) => {
                const p = splash.clamp((splash.t - 0.5 * i / lines.length) * 6)
                if (p === 0) return
                c.beginPath()
                c.moveTo(w[0], w[1])
                c.lineTo(w[0] + (w[2] - w[0]) * p, w[1] + (w[3] - w[1]) * p)
                c.stroke()
            })

            // 3. furniture outlines fade in
            c.globalAlpha = 0.55 * splash.clamp((splash.t - 0.45) * 3)
            c.lineWidth = 2
            for (const b of H.items) {
                if (b[5] <= 1) continue          // skip floors and rugs
                if (b[7]) {
                    c.beginPath()
                    c.ellipse(b[0], b[1], b[2] - b[0], b[3] - b[1])
                    c.stroke()
                } else {
                    c.strokeRect(b[0], b[1], b[2] - b[0], b[3] - b[1])
                }
            }
        }
    }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: bar.top; bottomMargin: 20 }
        text: "SmartHome 全屋智能"
        color: "#eef2f8"
        font.pixelSize: 34; font.bold: true
        opacity: splash.clamp((splash.t - 0.3) * 3)
    }
    Rectangle {
        id: bar
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 56 }
        width: 320; height: 4
        color: "#27344d"
        Rectangle { width: parent.width * splash.t; height: parent.height; color: "#ffc46b" }
    }
    MouseArea { anchors.fill: parent; onClicked: splash.skip() }
}
