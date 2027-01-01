pragma Singleton

import QtQuick

// Central design token singleton for the dark "control cockpit" theme.
// All colors, typography, spacing, radii and animation durations live here.
// Contrast ratios verified against panelBg (#121826), cardBg (#1A2233),
// elevatedBg (#222C42) and hoverBg (#28344E): readable text >= 4.5:1.
QtObject {
    id: theme

    // Surface & border tokens
    readonly property color panelBg: "#e6121826"          // #121826 @ ~90% opacity
    readonly property color panelSolid: "#121826"
    readonly property color cardBg: "#1A2233"
    readonly property color elevatedBg: "#222C42"
    readonly property color hoverBg: "#28344E"
    readonly property color pressedBg: "#2F3D5B"
    readonly property color inputBg: "#0F1522"
    readonly property color overlayDim: "#800B0F18"
    readonly property color borderSubtle: "#2A3650"
    readonly property color borderStrong: "#3A4A6B"
    readonly property color inactive: "#5A6782"
    readonly property color inactiveBg: "#171E2E"
    readonly property color pillOverlayBg: "#e6121826"

    // Frosted glass chrome (drawer, toolbars, dialogs, toasts).
    // The dark tint keeps primary text above 4.5:1 even over the bright day scene.
    readonly property color glassTint: "#0B1322"
    readonly property real glassFillOpacity: 0.66
    readonly property int glassRadius: 16
    readonly property color glassBorder: "#38B7CDE8"
    readonly property color glassHighlight: "#8FE2F4FF"
    readonly property color glassShadow: "#66000000"
    readonly property real glassBlur: 0.82
    readonly property int glassBlurMax: 36
    readonly property real glassDownsample: 4
    readonly property real glassShadowBlur: 26
    readonly property real glassShadowOpacity: 0.34

    // Set once by the main window. GlassSurface captures only this scenic layer,
    // so the frosted panels never include themselves in their backdrop.
    property Item glassBackdropSource: null

    // Text tokens (WCAG >= 4.5:1 on all dark surfaces)
    readonly property color textPrimary: "#F2F5FA"
    readonly property color textSecondary: "#9AA6BF"
    readonly property color textOnAccent: "#0D1320"
    readonly property color alarmText: "#FF707E"          // >= 4.65:1 even on hoverBg
    readonly property color curtainText: "#B1A5FF"        // safe on elevatedBg/hoverBg

    // Semantic accents (color carries meaning: active devices & alerts only)
    readonly property color accentLight: "#FFB547"
    readonly property color accentCool: "#3ED6F5"
    readonly property color accentHeat: "#FF7A45"
    readonly property color accentCurtain: "#9B8CFF"
    readonly property color accentSafe: "#34D399"
    readonly property color accentAlarm: "#FF4D5E"
    readonly property color accentNeutral: "#9AA6BF"

    // Subtle tinted backgrounds for status pills / banners
    readonly property color tintLight: "#29FFB547"
    readonly property color tintCool: "#243ED6F5"
    readonly property color tintHeat: "#29FF7A45"
    readonly property color tintCurtain: "#299B8CFF"
    readonly property color tintSafe: "#2434D399"
    readonly property color tintAlarm: "#2EFF4D5E"

    // Material 3 role colors for buttons, chips, tabs, switches and state layers.
    // Interaction states use these instead of the semantic device accents.
    readonly property color primary: "#A8C7FA"
    readonly property color primaryContent: "#062E6F"
    readonly property color secondaryContainer: "#004A77"
    readonly property color secondaryContainerContent: "#C2E7FF"
    readonly property color surfaceContent: "#E3E3E3"
    readonly property color surfaceVariantContent: "#C4C7C5"
    readonly property color outline: "#8E918F"
    readonly property color outlineSubtle: "#33E3E3E3"   // #E3E3E3 at 20 %
    readonly property color neutralFill: "#14E3E3E3"     // #E3E3E3 at 8 %
    readonly property color deviceOn: "#FFB95C"
    readonly property color deviceOnContent: "#2B1700"
    readonly property real stateHoverOpacity: 0.08
    readonly property real stateFocusOpacity: 0.10
    readonly property real statePressedOpacity: 0.10
    readonly property real disabledFillOpacity: 0.12
    readonly property real disabledContentOpacity: 0.38
    readonly property color tooltipInk: "#303030"

    // Typography. The bundled family fallback stack (Google Sans Flex -> Noto
    // Sans SC -> Microsoft YaHei UI -> sans-serif) is installed once on the
    // application default font in app/UiFonts.cpp. QML's font value only has a
    // single `family` property, so text items intentionally inherit it here.
    // Type scale: 22/28 panel, 16/24 card, 14/20 body and button, 12/16 caption.
    // Large status numbers keep their size (20) and use the 28 px line box so
    // they align with the panel-title rhythm. Nothing goes below 12 px.
    readonly property string fontFamily: "Google Sans Flex"
    readonly property int fontDisplay: 40
    readonly property int fontReading: 32
    readonly property int fontMetric: 20
    readonly property int fontTitle: 22
    readonly property int fontSection: 16
    readonly property int fontBody: 14
    readonly property int fontCaption: 12
    readonly property int lineDisplay: 48
    readonly property int lineReading: 40
    readonly property int lineMetric: 28
    readonly property int lineTitle: 28
    readonly property int lineSection: 24
    readonly property int lineBody: 20
    readonly property int lineCaption: 16

    // 8 px spacing grid (4 px half-step for tight inline groups)
    readonly property int space1: 4
    readonly property int space2: 8
    readonly property int space3: 12
    readonly property int space4: 16
    readonly property int space5: 20
    readonly property int space6: 24

    // Corner radii
    readonly property int radiusCard: 16
    readonly property int radiusControl: 12
    readonly property int radiusTrack: 4
    readonly property int radiusPill: 999

    // Sizing & touch target minimums
    readonly property int iconSm: 16
    readonly property int iconMd: 20
    readonly property int iconLg: 24
    readonly property int iconXl: 32
    readonly property int drawerWidth: 440
    readonly property int drawerMinWidth: 360
    readonly property int hitTarget: Qt.platform.os === "android" ? 48 : 40
    readonly property int topBarHeight: 52
    readonly property int tabBarHeight: 56

    // Custom window chrome (drawn inside the expanded client area).
    // Hit areas meet the 32x32 minimum while the glyphs stay crisp and centered.
    readonly property int windowControlWidth: 36
    readonly property int windowControlHeight: 32
    readonly property int windowGlyphSize: iconSm
    readonly property int windowControlsWidth: windowControlWidth * 3
    readonly property int windowControlsMargin: 4
    readonly property color windowCloseHover: "#C42B1C"
    // Horizontal space reserved so floating title-bar actions stay clear of
    // the caption buttons while the native title bar is hidden.
    readonly property int windowContentRightInset: windowControlsWidth + windowControlsMargin + space2
    // Top safe area for drawer / editor chrome below the caption buttons.
    readonly property int windowChromeHeight: windowControlsMargin + windowControlHeight + space1
    readonly property int windowDragHeight: 36
    readonly property int windowResizeEdge: 6
    readonly property int windowResizeCorner: 12

    // Motion timings (ms)
    readonly property int animFast: 150
    readonly property int animExpand: 220
    readonly property int animDrawer: 280
    readonly property int animNumber: 260
    readonly property int animView: 600
    readonly property int animCamera: 1000

    // Material-style motion.  The Windows "Animation effects" preference
    // shortens every transition to a quick fade rather than removing feedback.
    // systemAnimationsEnabled is injected on the root context by StartupFlow.
    // qmllint disable unqualified
    readonly property bool motionReduced: typeof systemAnimationsEnabled !== "undefined"
                                          ? !systemAnimationsEnabled : false
    // qmllint enable unqualified
    readonly property var motionStateCurve: [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]
    readonly property var motionStandardCurve: [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]
    readonly property var motionEnterCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
    readonly property var motionExitCurve: [0.3, 0.0, 0.8, 0.15, 1.0, 1.0]
    readonly property int motionStateMs: motionReduced ? 100 : 150
    readonly property int motionStandardMs: motionReduced ? 100 : 300
    readonly property int motionEnterMs: motionReduced ? 100 : 400
    readonly property int motionExitMs: motionReduced ? 100 : 200
    readonly property int motionTabOutMs: 90
    readonly property int motionTabInMs: motionReduced ? 100 : 210
    readonly property int motionPillMs: motionReduced ? 100 : 200
    readonly property int motionSelectionMs: motionReduced ? 100 : 200
    readonly property int motionSwitchMs: motionReduced ? 100 : 200
    readonly property int motionCardMs: motionReduced ? 100 : 300
    readonly property int motionCameraMs: motionReduced ? 100 : 450

    // Sky backdrop (shared by the 3D scenes and the transparent 2D plans)
    readonly property color skyNight: "#0f1422"
    readonly property color skyDay3d: "#e7dfd2"
    readonly property color skyDayPlan: "#faf8f4"
    readonly property int animSkyFade: 600

    function withAlpha(col, alpha) {
        return Qt.rgba(col.r, col.g, col.b, alpha)
    }

    function accentForDeviceType(deviceType, mode) {
        if (deviceType === "Light")
            return accentLight
        if (deviceType === "AirConditioner")
            return mode === "制热" ? accentHeat : accentCool
        if (deviceType === "Curtain")
            return accentCurtain
        if (deviceType === "Sensor")
            return accentSafe
        if (deviceType === "DoorLock")
            return accentAlarm
        if (deviceType === "CeilingFan")
            return accentCool
        return accentCool
    }

    // Approximate Kelvin (2700K-6500K) to soft RGB tint for bulbs & 3D lights.
    function lightColorForTemp(kelvin) {
        const t = Math.max(0, Math.min(1, (kelvin - 2700) / (6500 - 2700)))
        if (t <= 0.45) {
            const k = t / 0.45
            return Qt.rgba(1.0, 0.66 + 0.22 * k, 0.28 + 0.42 * k, 1.0)
        }
        const k = (t - 0.45) / 0.55
        return Qt.rgba(1.0 - 0.16 * k, 0.88 + 0.05 * k, 0.70 + 0.30 * k, 1.0)
    }

    function lightLabelForTemp(kelvin) {
        if (kelvin <= 3300)
            return "暖黄光"
        if (kelvin <= 4800)
            return "自然光"
        return "冷白光"
    }
}
