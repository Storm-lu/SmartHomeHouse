pragma ComponentBehavior: Bound

import QtQuick
import SmartHomeHouse

// Factory wrapper that selects the specialized visual card component for each
// concrete device type returned by the backend.
Loader {
    id: factory

    property var device: null
    property var backend: null
    property SoundManager soundManager: null
    property bool expanded: false
    property real roomTemperature: NaN
    property bool hasRoomTemperature: false

    signal toggleExpandRequested(string id)
    signal locateRequested(string roomName, string deviceId)
    signal result(string error, string message)

    readonly property string deviceType: device ? String(device.type) : ""

    readonly property var cardMap: ({
        "Light": lightComp,
        "AirConditioner": acComp,
        "Curtain": curtainComp,
        "Sensor": sensorComp,
        "DoorLock": lockComp,
        "CeilingFan": fanComp,
        "SmartTV": tvComp,
        "AirPurifier": purifierComp
    })

    sourceComponent: cardMap[deviceType] || fallbackComp

    Connections {
        target: factory.item
        ignoreUnknownSignals: true
        function onToggleExpandRequested(id) {
            factory.toggleExpandRequested(id)
        }
        function onLocateRequested(roomName, deviceId) {
            factory.locateRequested(roomName, deviceId)
        }
        function onResult(error, message) {
            factory.result(error, message)
        }
    }

    Component {
        id: lightComp
        LightCard {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
        }
    }

    Component {
        id: acComp
        AcCard {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
            roomTemperature: factory.roomTemperature
            hasRoomTemperature: factory.hasRoomTemperature
        }
    }

    Component {
        id: curtainComp
        CurtainCard {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
        }
    }

    Component {
        id: sensorComp
        SensorCard {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
        }
    }

    Component {
        id: lockComp
        DoorLockCard {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
        }
    }

    Component {
        id: fanComp
        CeilingFanCard {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
        }
    }

    Component {
        id: tvComp
        SmartTvCard {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
        }
    }

    Component {
        id: purifierComp
        AirPurifierCard {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
        }
    }

    Component {
        id: fallbackComp
        DeviceCardBase {
            device: factory.device
            backend: factory.backend
            soundManager: factory.soundManager
            expanded: factory.expanded
        }
    }
}
