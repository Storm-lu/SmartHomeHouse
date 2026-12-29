pragma Singleton

import QtQuick

// Material Symbols Rounded icon names. SvgIcon resolves these to bundled local
// SVGs (outlined by default, filled for selected states). No emojis or network.
QtObject {
    id: icons

    readonly property string menu: "menu"
    readonly property string close: "close"
    readonly property string search: "search"
    readonly property string volumeOn: "volume_up"
    readonly property string volumeOff: "volume_off"
    readonly property string power: "power_settings_new"
    readonly property string check: "check"
    readonly property string warning: "warning"
    readonly property string errorCircle: "error"
    readonly property string info: "info"
    readonly property string undo: "undo"
    readonly property string plus: "add"
    readonly property string minus: "remove"
    readonly property string minimize: "minimize"
    readonly property string windowMaximize: "crop_square"
    readonly property string windowRestore: "filter_none"
    readonly property string trash: "delete"
    readonly property string chevronRight: "chevron_right"
    readonly property string chevronDown: "expand_more"
    readonly property string chevronUp: "expand_less"
    readonly property string save: "save"
    readonly property string folder: "folder"
    readonly property string exit: "exit_to_app"
    readonly property string refresh: "refresh"
    readonly property string wifiOff: "wifi_off"

    // Navigation tabs
    readonly property string tabDevices: "grid_view"
    readonly property string tabScenes: "auto_awesome"
    readonly property string tabLogs: "bar_chart"
    readonly property string tabSettings: "tune"

    // Devices & scenes
    readonly property string light: "lightbulb"
    readonly property string ac: "ac_unit"
    readonly property string curtain: "curtains"
    readonly property string sensor: "sensors"
    readonly property string lock: "lock"
    readonly property string unlock: "lock_open"
    readonly property string fan: "ceiling_fan"
    readonly property string tv: "tv"
    readonly property string purifier: "air_purifier"

    readonly property string sceneHome: "home"
    readonly property string sceneAway: "logout"
    readonly property string sceneSleep: "bedtime"
    readonly property string sceneMovie: "movie"

    // View controls
    readonly property string view2d: "map"
    readonly property string view3d: "deployed_code"
    readonly property string sun: "light_mode"
    readonly property string moon: "dark_mode"
    readonly property string wallHeight: "height"
    readonly property string room: "meeting_room"
    readonly property string play: "play_arrow"

    // House editor tools
    readonly property string cursor: "arrow_selector_tool"
    readonly property string wall: "table_rows"
    readonly property string door: "door_front"
    readonly property string windowPane: "window"
    readonly property string redo: "redo"
    readonly property string copy: "content_copy"
    readonly property string edit: "edit"
    readonly property string upload: "upload"
    readonly property string download: "download"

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
        if (deviceType === "CeilingFan")
            return fan
        if (deviceType === "SmartTV")
            return tv
        if (deviceType === "AirPurifier")
            return purifier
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
