pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse
import "common"

// Frosted toast and 5-second undo banner matching desktop ControlPanel styling.
Item {
    id: toast

    property string message: ""
    property string kind: "success"    // "success" | "error" | "undo"
    property real undoProgress: 0
    property SoundManager soundManager: null

    signal undoRequested()
    signal closeRequested()

    readonly property color accent: kind === "error"
        ? Theme.accentAlarm
        : (kind === "undo" ? Theme.accentLight : Theme.accentSafe)

    visible: message !== ""
    implicitHeight: visible ? Math.max(Theme.hitTarget + Theme.space1, toastRow.implicitHeight + Theme.space2 * 2) : 0

    GlassSurface {
        anchors.fill: parent
        cornerRadius: Theme.radiusControl
        tintOpacity: 0.88
        shadowBlur: 16
        shadowOpacity: 0.24
        borderColor: toast.accent
        highlightEnabled: false
    }

    RowLayout {
        id: toastRow
        anchors.fill: parent
        anchors.leftMargin: Theme.space3
        anchors.rightMargin: Theme.space1
        spacing: Theme.space2

        SvgIcon {
            pathData: toast.kind === "error"
                ? Icons.errorCircle
                : (toast.kind === "undo" ? Icons.undo : Icons.check)
            size: Theme.iconMd
            color: toast.kind === "error"
                ? Theme.alarmText
                : (toast.kind === "undo" ? Theme.accentLight : Theme.accentSafe)
        }

        Text {
            Layout.fillWidth: true
            text: toast.message
            font.pixelSize: Theme.fontCaption
            lineHeight: Theme.lineCaption
            lineHeightMode: Text.FixedHeight
            verticalAlignment: Text.AlignVCenter
            font.features: ({ "tnum": 1 })
            font.weight: Font.Medium
            color: toast.kind === "error" ? Theme.alarmText : Theme.textPrimary
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
        }

        CockpitButton {
            visible: toast.kind === "undo"
            variant: "primary"
            accentColor: Theme.accentLight
            text: "撤销"
            onClicked: toast.undoRequested()
        }

        CockpitButton {
            variant: "ghost"
            iconPath: Icons.close
            textColor: Theme.textSecondary
            onClicked: {
                if (toast.soundManager)
                    toast.soundManager.play(SoundManager.Click)
                toast.closeRequested()
            }
        }
    }

    // 5-second undo countdown bar
    Rectangle {
        visible: toast.kind === "undo"
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        height: 3
        width: parent.width * Math.max(0, Math.min(1, toast.undoProgress))
        color: Theme.accentLight
        radius: 1.5
    }
}
