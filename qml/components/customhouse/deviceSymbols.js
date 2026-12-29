.pragma library

// Crisp, centered 2D vector symbols drawn on Qt Quick Canvas for each device
// type. Shared by CustomHousePlan2D and EditorCanvas2D so both views keep
// identical silhouettes and optical centering.
function drawDeviceGlyph(ctx, deviceType, cx, cy, r, strokeColor) {
    ctx.save()
    ctx.translate(cx, cy)
    ctx.strokeStyle = strokeColor
    ctx.fillStyle = strokeColor
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    ctx.lineWidth = Math.max(1.2, r * 0.16)

    const s = r * 0.52

    if (deviceType === "Light") {
        // Bulb circle + base
        ctx.beginPath()
        ctx.arc(0, -s * 0.16, s * 0.52, Math.PI * 0.8, Math.PI * 0.2, false)
        ctx.lineTo(s * 0.24, s * 0.52)
        ctx.lineTo(-s * 0.24, s * 0.52)
        ctx.closePath()
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(-s * 0.24, s * 0.78)
        ctx.lineTo(s * 0.24, s * 0.78)
        ctx.stroke()
    } else if (deviceType === "AirConditioner") {
        // Snowflake / AC unit waves
        ctx.beginPath()
        ctx.moveTo(-s * 0.65, -s * 0.35)
        ctx.lineTo(s * 0.65, -s * 0.35)
        ctx.lineTo(s * 0.65, s * 0.15)
        ctx.lineTo(-s * 0.65, s * 0.15)
        ctx.closePath()
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(-s * 0.4, s * 0.55); ctx.lineTo(-s * 0.2, s * 0.78)
        ctx.moveTo(0, s * 0.55); ctx.lineTo(0, s * 0.82)
        ctx.moveTo(s * 0.4, s * 0.55); ctx.lineTo(s * 0.2, s * 0.78)
        ctx.stroke()
    } else if (deviceType === "Curtain") {
        // Top rod + two drape folds
        ctx.beginPath()
        ctx.moveTo(-s * 0.75, -s * 0.62)
        ctx.lineTo(s * 0.75, -s * 0.62)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(-s * 0.58, -s * 0.55); ctx.lineTo(-s * 0.58, s * 0.68)
        ctx.moveTo(-s * 0.22, -s * 0.55); ctx.lineTo(-s * 0.32, s * 0.68)
        ctx.moveTo(s * 0.22, -s * 0.55); ctx.lineTo(s * 0.32, s * 0.68)
        ctx.moveTo(s * 0.58, -s * 0.55); ctx.lineTo(s * 0.58, s * 0.68)
        ctx.stroke()
    } else if (deviceType === "Sensor") {
        // Thermometer stem + bulb
        ctx.beginPath()
        ctx.moveTo(0, -s * 0.72)
        ctx.lineTo(0, s * 0.26)
        ctx.stroke()
        ctx.beginPath()
        ctx.arc(0, s * 0.46, s * 0.30, 0, Math.PI * 2)
        ctx.fill()
    } else if (deviceType === "DoorLock") {
        // Padlock shackle + body
        ctx.beginPath()
        ctx.arc(0, -s * 0.22, s * 0.34, Math.PI, 0, false)
        ctx.stroke()
        ctx.beginPath()
        ctx.rect(-s * 0.48, -s * 0.16, s * 0.96, s * 0.80)
        ctx.stroke()
        ctx.beginPath()
        ctx.arc(0, s * 0.22, s * 0.12, 0, Math.PI * 2)
        ctx.fill()
    } else if (deviceType === "CeilingFan") {
        // 3 spinning blades + center hub
        for (let i = 0; i < 3; ++i) {
            const a = i * Math.PI * 2 / 3 - Math.PI / 2
            ctx.beginPath()
            ctx.moveTo(0, 0)
            ctx.lineTo(Math.cos(a) * s * 0.85, Math.sin(a) * s * 0.85)
            ctx.stroke()
        }
        ctx.beginPath()
        ctx.arc(0, 0, s * 0.24, 0, Math.PI * 2)
        ctx.fill()
    } else if (deviceType === "SmartTV") {
        // Widescreen panel + base stand
        ctx.beginPath()
        ctx.rect(-s * 0.82, -s * 0.56, s * 1.64, s * 0.96)
        ctx.stroke()
        ctx.beginPath()
        ctx.moveTo(0, s * 0.40); ctx.lineTo(0, s * 0.68)
        ctx.moveTo(-s * 0.42, s * 0.68); ctx.lineTo(s * 0.42, s * 0.68)
        ctx.stroke()
    } else if (deviceType === "AirPurifier") {
        // Tower body + concentric intake ring
        ctx.beginPath()
        ctx.rect(-s * 0.56, -s * 0.72, s * 1.12, s * 1.44)
        ctx.stroke()
        ctx.beginPath()
        ctx.arc(0, -s * 0.08, s * 0.28, 0, Math.PI * 2)
        ctx.stroke()
    } else {
        // Default center dot
        ctx.beginPath()
        ctx.arc(0, 0, s * 0.38, 0, Math.PI * 2)
        ctx.fill()
    }

    ctx.restore()
}
