pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import SmartHomeHouse
import "../common"

// Reusable cockpit base card shared by all device types.
// Owns surface styling, active accent glow (MultiEffect when on & online),
// offline banner, header with power switch, expand/collapse toggle, and
// inline confirm-to-delete guard calling backend.removeDevice().
Rectangle {
    id: card

    property var device: null
    property var backend: null
    property SoundManager soundManager: null
    property bool expanded: false
    property bool confirmingDelete: false
    property bool showPowerSwitch: true
    property bool customPower: false
    property int powerOnSound: SoundManager.Relay
    property int powerOffSound: SoundManager.Relay
    property color accentColor: Theme.accentCool
    property string statusText: ""
    property string iconPath: Icons.tabDevices
    property real glowStrength: 0.28
    property alias bodyContent: bodyContainer.data
    property alias expandedContent: expandedContainer.data
    property alias badgeContent: iconBadge.data

    readonly property bool isOn: device ? Boolean(device.on) : false
    readonly property bool isOnline: device ? Boolean(device.online) : false
    readonly property string deviceId: device ? String(device.id) : ""
    readonly property string deviceName: device ? String(device.name) : ""
    readonly property string roomName: device ? String(device.room) : ""

    signal toggleExpandRequested(string id)
    signal locateRequested(string roomName, string deviceId)
    signal powerChangeRequested(bool on)
    signal result(string error, string message)

    implicitHeight: contentCol.implicitHeight + Theme.space4 * 2
    radius: Theme.radiusCard
    color: !isOnline ? Theme.inactiveBg : (isOn ? Theme.elevatedBg : Theme.cardBg)
    border.width: expanded ? 1.5 : 1
    border.color: confirmingDelete ? Theme.accentAlarm
        : (!isOnline ? Theme.withAlpha(Theme.accentAlarm, 0.55)
           : (isOn ? Theme.withAlpha(accentColor, expanded ? 0.85 : 0.55) : Theme.borderSubtle))

    Behavior on color { ColorAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
    Behavior on border.color { ColorAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }

    // Subtle localized halo behind the card border when active & visible
    layer.enabled: card.visible && card.isOnline && card.isOn && card.glowStrength > 0.01
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.55
        shadowOpacity: card.glowStrength
        shadowColor: card.accentColor
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 0
        autoPaddingEnabled: true
    }

    function finish(error, okSound, okMessage) {
        if (soundManager) {
            if (error)
                soundManager.play(SoundManager.Error)
            else if (okSound !== undefined)
                soundManager.play(okSound)
        }
        card.result(error, okMessage || "")
    }

    ColumnLayout {
        id: contentCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.space4
        spacing: Theme.space3

        // Header row (clickable to expand/collapse)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space3

            Rectangle {
                id: iconBadge
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                radius: Theme.radiusControl
                color: !card.isOnline ? Theme.tintAlarm
                    : (card.isOn ? Theme.withAlpha(card.accentColor, 0.18) : Theme.inputBg)
                border.width: 1
                border.color: !card.isOnline ? Theme.withAlpha(Theme.accentAlarm, 0.45)
                    : (card.isOn ? Theme.withAlpha(card.accentColor, 0.45) : Theme.borderSubtle)

                SvgIcon {
                    visible: iconBadge.children.length === 1
                    anchors.centerIn: parent
                    pathData: !card.isOnline ? Icons.wifiOff : card.iconPath
                    size: 22
                    color: !card.isOnline ? Theme.alarmText
                        : (card.isOn ? card.accentColor : Theme.inactive)
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: titleCol.implicitHeight

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (card.soundManager)
                            card.soundManager.play(SoundManager.Click)
                        card.toggleExpandRequested(card.deviceId)
                    }
                }

                ColumnLayout {
                    id: titleCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: card.deviceName
                        font.pixelSize: Theme.fontSection
                        lineHeight: Theme.lineSection
                        lineHeightMode: Text.FixedHeight
                        height: 20
                        Layout.preferredHeight: 20
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: card.isOnline ? Theme.textPrimary : Theme.textSecondary
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    Text {
                        Layout.fillWidth: true
                        text: card.roomName + " · " + card.deviceId + " · "
                            + (!card.isOnline ? "离线"
                               : (card.statusText !== "" ? card.statusText : (card.isOn ? "已开启" : "已关闭")))
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: 16
                        Layout.preferredHeight: 16
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        color: !card.isOnline ? Theme.alarmText
                            : (card.isOn ? card.accentColor : Theme.textSecondary)
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }
            }

            CockpitSwitch {
                visible: card.showPowerSwitch
                checked: card.isOn
                enabled: card.isOnline && card.backend !== null
                accentColor: Theme.deviceOn
                thumbOnColor: Theme.deviceOnContent
                tooltipText: !card.isOnline ? "设备离线，无法操作"
                    : (card.isOn ? ("关闭 " + card.deviceName) : ("开启 " + card.deviceName))
                onToggled: {
                    if (!card.backend)
                        return
                    if (card.customPower) {
                        card.powerChangeRequested(checked)
                        return
                    }
                    card.finish(
                        card.backend.setPower(card.deviceId, checked),
                        checked ? card.powerOnSound : card.powerOffSound,
                        card.deviceName + (checked ? " 已开启" : " 已关闭")
                    )
                }
            }

            CockpitButton {
                variant: "ghost"
                iconPath: Icons.chevronDown
                iconRotation: card.expanded ? 180 : 0
                textColor: Theme.textSecondary
                tooltipText: card.expanded ? "收起详情" : "展开详情"
                onClicked: {
                    if (card.soundManager)
                        card.soundManager.play(SoundManager.Click)
                    card.toggleExpandRequested(card.deviceId)
                }
            }
        }

        // Offline lock notice
        Rectangle {
            visible: !card.isOnline
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            radius: Theme.radiusControl
            color: Theme.tintAlarm
            border.width: 1
            border.color: Theme.withAlpha(Theme.accentAlarm, 0.45)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.space3
                anchors.rightMargin: Theme.space3
                spacing: Theme.space2

                SvgIcon {
                    pathData: Icons.warning
                    size: 16
                    color: Theme.alarmText
                }

                Text {
                    Layout.fillWidth: true
                    text: "设备连接已断开，操作控件已锁定"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 16
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.alarmText
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
        }

        // Main per-device visual control area
        ColumnLayout {
            id: bodyContainer
            Layout.fillWidth: true
            spacing: Theme.space2
            enabled: card.isOnline
            opacity: card.isOnline ? 1.0 : 0.55
        }

        // Expandable details section: animate the clip height instead of
        // painting a jump between collapsed and expanded content.
        Item {
            id: expandedClip
            Layout.fillWidth: true
            Layout.preferredHeight: revealHeight
            clip: true
            visible: revealHeight > 0.01
            property real revealHeight: card.expanded ? expandedWrap.implicitHeight : 0
            Behavior on revealHeight {
                NumberAnimation {
                    duration: Theme.motionCardMs
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.motionStandardCurve
                }
            }

            ColumnLayout {
                id: expandedWrap
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: Theme.space3

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            ColumnLayout {
                id: expandedContainer
                Layout.fillWidth: true
                spacing: Theme.space2
                enabled: card.isOnline
                opacity: card.isOnline ? 1.0 : 0.55
            }

            // Status summary line from backend describe()
            Text {
                Layout.fillWidth: true
                text: card.backend && card.deviceId !== "" ? card.backend.describe(card.deviceId) : ""
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                height: 16
                Layout.preferredHeight: 16
                verticalAlignment: Text.AlignVCenter
                font.features: ({ "tnum": 1 })
                color: Theme.textSecondary
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            // Delete device confirmation guard & locate in 3D view
            RowLayout {
                visible: !card.confirmingDelete
                Layout.fillWidth: true
                spacing: Theme.space2

                CockpitButton {
                    variant: "ghost"
                    iconPath: Icons.room
                    text: "定位房间"
                    textColor: Theme.accentCool
                    accentColor: Theme.accentCool
                    tooltipText: "在 3D/2D 视图中聚焦该设备所在房间"
                    onClicked: {
                        if (card.soundManager)
                            card.soundManager.play(SoundManager.ViewSwitch)
                        card.locateRequested(card.roomName, card.deviceId)
                    }
                }

                Item { Layout.fillWidth: true }

                CockpitButton {
                    variant: "danger"
                    iconPath: Icons.trash
                    text: "删除设备"
                    tooltipText: "从当前房间移除该设备（需二次确认）"
                    onClicked: {
                        card.confirmingDelete = true
                        if (card.soundManager)
                            card.soundManager.play(SoundManager.Click)
                    }
                }
            }

            RowLayout {
                visible: card.confirmingDelete
                Layout.fillWidth: true
                spacing: Theme.space2

                Text {
                    Layout.fillWidth: true
                    text: "确定删除「" + card.deviceName + "」？"
                    font.pixelSize: Theme.fontCaption
                    lineHeight: Theme.lineCaption
                    lineHeightMode: Text.FixedHeight
                    height: 16
                    Layout.preferredHeight: 16
                    verticalAlignment: Text.AlignVCenter
                    font.features: ({ "tnum": 1 })
                    color: Theme.alarmText
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                CockpitButton {
                    variant: "secondary"
                    text: "取消"
                    onClicked: {
                        card.confirmingDelete = false
                        if (card.soundManager)
                            card.soundManager.play(SoundManager.Click)
                    }
                }

                CockpitButton {
                    variant: "danger"
                    text: "确认删除"
                    onClicked: {
                        card.confirmingDelete = false
                        if (!card.backend)
                            return
                        const name = card.deviceName
                        card.finish(
                            card.backend.removeDevice(card.deviceId),
                            SoundManager.Success,
                            "已删除设备「" + name + "」"
                        )
                    }
                }
            }
            }
        }
    }
}
