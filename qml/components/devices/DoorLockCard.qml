pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

DeviceCardBase {
    id: card

    function propValue(key, fallbackValue) {
        if (!card.device || !card.device.props)
            return fallbackValue
        const prop = card.device.props.find(p => p.key === key)
        return prop ? prop.value : fallbackValue
    }

    readonly property bool locked: String(propValue("locked", "已上锁")) === "已上锁"
    readonly property bool armed: String(propValue("armed", "布防")) === "布防"
    property real holdProgress: 0
    property bool holdCompleted: false
    readonly property bool holding: holdArea.pressed || heroHoldArea.pressed

    // Turning power off on a DoorLock never unlocks it; keep switch hidden or explicit
    showPowerSwitch: false
    accentColor: locked ? Theme.accentSafe : Theme.accentAlarm
    iconPath: locked ? Icons.lock : Icons.unlock
    glowStrength: locked ? 0.16 : 0.34
    statusText: (locked ? "已上锁" : "已解锁") + " · " + (armed ? "已布防" : "已撤防")

    function setLockState(shouldLock) {
        if (!card.backend || !card.isOnline)
            return
        card.finish(
            card.backend.setValue(card.deviceId, "locked", shouldLock ? "已上锁" : "已解锁"),
            shouldLock ? SoundManager.DoorLock : SoundManager.DoorUnlock,
            card.deviceName + (shouldLock ? " 已安全上锁" : " 已解锁，请注意门禁安全")
        )
    }

    function setArmState(shouldArm) {
        if (!card.backend || !card.isOnline)
            return
        card.finish(
            card.backend.setValue(card.deviceId, "armed", shouldArm ? "布防" : "撤防"),
            shouldArm ? SoundManager.KeypadArm : SoundManager.KeypadDisarm,
            card.deviceName + (shouldArm ? " 已布防" : " 已撤防")
        )
    }

    function beginUnlockHold() {
        card.holdCompleted = false
        card.holdProgress = 0
        holdAnim.restart()
    }

    function finishUnlockHold() {
        holdAnim.stop()
        const completed = card.holdCompleted
        card.holdCompleted = false
        card.holdProgress = 0
        if (completed)
            Qt.callLater(() => card.setLockState(false))
    }

    function cancelUnlockHold() {
        holdAnim.stop()
        card.holdCompleted = false
        card.holdProgress = 0
    }

    NumberAnimation {
        id: holdAnim
        target: card
        property: "holdProgress"
        from: 0
        to: 1
        duration: 900
        onFinished: {
            // Arm the unlock here, but commit it from MouseArea.onReleased.
            // setLockState() updates the device list, which makes the Repeater
            // destroy and recreate every card. Doing that while this button's
            // MouseArea still owns the mouse grab tears down a grabbed item and
            // crashes Qt Quick. Waiting for the release keeps the pointer's
            // grab released before the card is rebuilt.
            card.holdProgress = 1
            card.holdCompleted = true
        }
    }

    // Large, unmistakable locked / unlocked hero bar + press-and-hold unlock guard
    bodyContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space3

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            radius: Theme.radiusControl
            color: card.locked ? Theme.tintSafe : Theme.tintAlarm
            opacity: (heroHoldArea.pressed || heroLockArea.pressed) ? 0.78 : 1.0
            border.width: 1
            border.color: card.locked
                ? Theme.withAlpha(Theme.accentSafe, 0.5)
                : Theme.withAlpha(Theme.accentAlarm, 0.65)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space3
                anchors.rightMargin: Theme.space3
                spacing: Theme.space2

                SvgIcon {
                    pathData: card.locked ? Icons.lock : Icons.unlock
                    size: 24
                    color: card.locked ? Theme.accentSafe : Theme.alarmText
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: card.locked ? "已上锁" : "已解锁"
                        font.pixelSize: Theme.fontSection
                        lineHeight: Theme.lineSection
                        lineHeightMode: Text.FixedHeight
                        height: Theme.lineSection
                        Layout.preferredHeight: Theme.lineSection
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: card.locked ? Theme.accentSafe : Theme.alarmText
                        textFormat: Text.PlainText
                    }

                    Text {
                        text: card.armed ? "安防布防中" : "安防已撤防"
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: 16
                        Layout.preferredHeight: 16
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        color: Theme.textSecondary
                        textFormat: Text.PlainText
                    }
                }
            }

            // The large status tile is also a hold target when locked, so the
            // whole lock row behaves consistently instead of being a dead zone.
            MouseArea {
                id: heroHoldArea
                anchors.fill: parent
                visible: card.locked
                enabled: card.isOnline && card.locked
                acceptedButtons: Qt.LeftButton
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => {
                    card.beginUnlockHold()
                }
                onReleased: (mouse) => {
                    card.finishUnlockHold()
                }
                onCanceled: card.cancelUnlockHold()
            }

            // When unlocked, tapping the status tile locks just like the
            // adjacent primary button (holding it also commits on release).
            MouseArea {
                id: heroLockArea
                anchors.fill: parent
                visible: !card.locked
                enabled: card.isOnline && !card.locked
                acceptedButtons: Qt.LeftButton
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onClicked: card.setLockState(true)
            }
        }

        // One-tap lock when unlocked
        CockpitButton {
            visible: !card.locked
            Layout.preferredWidth: 112
            Layout.preferredHeight: 56
            variant: "primary"
            accentColor: Theme.accentSafe
            iconPath: Icons.lock
            text: "立即上锁"
            tooltipText: "一键锁定门锁"
            onClicked: card.setLockState(true)
        }

        // Press-and-hold (0.9s) to unlock when locked
        Rectangle {
            id: holdUnlockBtn
            visible: card.locked
            Layout.preferredWidth: 122
            Layout.preferredHeight: 56
            radius: Theme.radiusControl
            clip: true
            color: card.holding ? Theme.withAlpha(Theme.accentAlarm, 0.25) : Theme.elevatedBg
            border.width: 1
            border.color: card.holding ? Theme.accentAlarm : Theme.borderStrong

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * card.holdProgress
                color: Theme.withAlpha(Theme.accentAlarm, 0.4)
            }

            Row {
                anchors.centerIn: parent
                spacing: 6

                SvgIcon {
                    pathData: Icons.unlock
                    size: 16
                    color: Theme.alarmText
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: card.holding
                        ? (card.holdCompleted ? "松开解锁" : "继续按住…")
                        : "长按解锁"
                    font.pixelSize: Theme.fontBody
                    lineHeight: Theme.lineBody
                    lineHeightMode: Text.FixedHeight
                    height: Theme.lineBody
                    Layout.preferredHeight: Theme.lineBody
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    font.weight: Font.Medium
                    color: Theme.alarmText
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                }
            }

            MouseArea {
                id: holdArea
                anchors.fill: parent
                enabled: card.isOnline
                acceptedButtons: Qt.LeftButton
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => {
                    card.beginUnlockHold()
                }
                onReleased: (mouse) => {
                    card.finishUnlockHold()
                }
                onCanceled: card.cancelUnlockHold()
            }
        }
    }

    // Expanded security mode selector
    expandedContent: RowLayout {
        Layout.fillWidth: true
        spacing: Theme.space2

        CockpitButton {
            Layout.fillWidth: true
            variant: "chip"
            text: "安防布防"
            active: card.armed
            accentColor: Theme.accentSafe
            onClicked: card.setArmState(true)
        }

        CockpitButton {
            Layout.fillWidth: true
            variant: "chip"
            text: "安防撤防"
            active: !card.armed
            accentColor: Theme.accentLight
            onClicked: card.setArmState(false)
        }
    }
}
