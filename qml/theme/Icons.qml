pragma Singleton

import QtQuick

// Consistent 24x24 SVG line icon path library (no emojis, no external assets).
QtObject {
    id: icons

    readonly property string menu: "M4 6h16 M4 12h16 M4 18h16"
    readonly property string close: "M6 6l12 12 M18 6L6 18"
    readonly property string search: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14 Z M20 20l-4.2-4.2"
    readonly property string volumeOn: "M11 5L6 9H3v6h3l5 4V5 Z M15.5 8.5a5 5 0 0 1 0 7 M18.5 5.5a9 9 0 0 1 0 13"
    readonly property string volumeOff: "M11 5L6 9H3v6h3l5 4V5 Z M16 9l5 6 M21 9l-5 6"
    readonly property string power: "M12 3v9 M6.8 6.4a8 8 0 1 0 10.4 0"
    readonly property string check: "M5 12.5l4.5 4.5L19 7"
    readonly property string warning: "M12 4L3 20h18L12 4 Z M12 10v4 M12 17h0.01"
    readonly property string errorCircle: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18 Z M12 8v5 M12 16h0.01"
    readonly property string info: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18 Z M12 11v5 M12 8h0.01"
    readonly property string undo: "M9 14L4 9l5-5 M4 9h10.5a5.5 5.5 0 1 1 0 11H12"
    readonly property string plus: "M12 5v14 M5 12h14"
    readonly property string minus: "M5 12h14"
    readonly property string windowMaximize: "M6 6h12v12H6V6 Z"
    readonly property string windowRestore: "M8 8V4h12v12h-4 M4 8h12v12H4V8 Z"
    readonly property string trash: "M4 7h16 M9 7V5a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2 M6 7l1 13h10l1-13 M10 11v6 M14 11v6"
    readonly property string chevronRight: "M9 6l6 6-6 6"
    readonly property string chevronDown: "M6 9l6 6 6-6"
    readonly property string chevronUp: "M6 15l6-6 6 6"
    readonly property string save: "M5 4h11l3 3v13H5V4 Z M8 4v5h7V4 M8 20v-6h8v6"
    readonly property string folder: "M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7 Z"
    readonly property string exit: "M10 4H5v16h5 M15 8l4 4-4 4 M9 12h10"
    readonly property string refresh: "M20 12a8 8 0 1 1-2.3-5.6 M20 4v4h-4"
    readonly property string wifiOff: "M3 3l18 18 M8.5 16.5a5 5 0 0 1 7 0 M5 13a10 10 0 0 1 5.2-2.7 M14.8 10.6A10 10 0 0 1 19 13 M12 20h0.01"

    // Navigation tabs
    readonly property string tabDevices: "M4 4h7v7H4V4 Z M13 4h7v7h-7V4 Z M4 13h7v7H4v-7 Z M13 13h7v7h-7v-7 Z"
    readonly property string tabScenes: "M12 3l2.2 5.2L19.5 10l-5.3 1.8L12 17l-2.2-5.2L4.5 10l5.3-1.8L12 3 Z M19 16l0.9 2.1L22 19l-2.1 0.9L19 22l-0.9-2.1L16 19l2.1-0.9L19 16 Z"
    readonly property string tabLogs: "M5 19V11 M10 19V6 M15 19v-8 M20 19v-5 M3 19h18"
    readonly property string tabSettings: "M4 7h8 M16 7h4 M14 5v4 M4 12h4 M12 12h8 M10 10v4 M4 17h10 M18 17h2 M16 15v4"

    // Devices & scenes
    readonly property string light: "M9 18h6 M10 21h4 M12 3a6 6 0 0 0-3.7 10.7c0.5 0.4 0.7 1 0.7 1.6V16h6v-0.7c0-0.6 0.2-1.2 0.7-1.6A6 6 0 0 0 12 3 Z"
    readonly property string ac: "M12 3v18 M3 12h18 M5.6 5.6l12.8 12.8 M18.4 5.6L5.6 18.4 M12 3l-2 2 M12 3l2 2 M12 21l-2-2 M12 21l2-2 M3 12l2-2 M3 12l2 2 M21 12l-2-2 M21 12l-2 2"
    readonly property string curtain: "M3 5h18 M5 5v14h4V5 M15 5v14h4V5 M9 11h6"
    readonly property string sensor: "M14 14.8V5a2 2 0 1 0-4 0v9.8a4 4 0 1 0 4 0 Z M12 17h0.01"
    readonly property string lock: "M6 11h12v9H6v-9 Z M8 11V8a4 4 0 1 1 8 0v3 M12 15v2"
    readonly property string unlock: "M6 11h12v9H6v-9 Z M8 11V8a4 4 0 0 1 7.6-1.7 M12 15v2"

    readonly property string sceneHome: "M4 11l8-7 8 7 M6 10v10h12V10 M10 20v-5h4v5"
    readonly property string sceneAway: "M5 20V5h10v15 M3 20h18 M15 12h5 M18 9l3 3-3 3 M12 12h0.01"
    readonly property string sceneSleep: "M21 12.79A9 9 0 1 1 11.21 3A7 7 0 0 0 21 12.79 Z"
    readonly property string sceneMovie: "M4 6h16v12H4V6 Z M8 6v12 M16 6v12 M4 10h4 M4 14h4 M16 10h4 M16 14h4"

    // View controls
    readonly property string view2d: "M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2V6 Z M9 4v14 M15 6v14"
    readonly property string view3d: "M12 3l8 4.5v9L12 21l-8-4.5v-9L12 3 Z M12 12l8-4.5 M12 12v9 M12 12L4 7.5"
    readonly property string sun: "M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8 Z M12 2v2 M12 20v2 M4.9 4.9l1.4 1.4 M17.7 17.7l1.4 1.4 M2 12h2 M20 12h2 M4.9 19.1l1.4-1.4 M17.7 6.3l1.4-1.4"
    readonly property string moon: "M21 12.79A9 9 0 1 1 11.21 3A7 7 0 0 0 21 12.79 Z"
    readonly property string wallHeight: "M4 20h16 M6 20V8l6-4 6 4v12 M12 4v16"
    readonly property string room: "M4 4h16v16H4V4 Z M4 12h9 M13 4v8 M13 15v5"
    readonly property string play: "M7 5l12 7-12 7V5 Z"

    // House editor tools
    readonly property string cursor: "M5 3l14 9-6 2-3 6L5 3 Z"
    readonly property string wall: "M3 7h18v10H3V7 Z M9 7v5 M15 12v5 M3 12h18"
    readonly property string door: "M6 20V4h12v16 M3 20h18 M14 12h0.01"
    readonly property string windowPane: "M4 5h16v14H4V5 Z M12 5v14 M4 12h16"
    readonly property string redo: "M15 14l5-5-5-5 M20 9H9.5a5.5 5.5 0 1 0 0 11H12"
    readonly property string copy: "M9 9h10v10H9V9 Z M5 15V5h10"
    readonly property string edit: "M4 20h4l10-10-4-4L4 16v4 Z M13 7l4 4"
    readonly property string upload: "M12 16V4 M7 9l5-5 5 5 M4 20h16"
    readonly property string download: "M12 4v12 M7 11l5 5 5-5 M4 20h16"

    function forDeviceType(deviceType) {
        if (deviceType === "Light")
            return light
        if (deviceType === "AirConditioner")
            return ac
        if (deviceType === "Curtain")
            return curtain
        if (deviceType === "Sensor")
            return sensor
        if (deviceType === "DoorLock")
            return lock
        return tabDevices
    }

    function forSceneName(sceneName) {
        if (sceneName.indexOf("回家") >= 0)
            return sceneHome
        if (sceneName.indexOf("离家") >= 0)
            return sceneAway
        if (sceneName.indexOf("睡眠") >= 0 || sceneName.indexOf("晚安") >= 0)
            return sceneSleep
        if (sceneName.indexOf("观影") >= 0 || sceneName.indexOf("电影") >= 0)
            return sceneMovie
        return tabScenes
    }
}
