import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

Button {
    id: control
    property string iconPath: ""
    property color accentColor: Theme.accentCool
    property color textColor: variant === "primary" ? Theme.textOnAccent
        : (variant === "danger" ? Theme.alarmText : Theme.textPrimary)
    property string variant: "secondary"   // "secondary" | "primary" | "ghost" | "danger" | "chip"
    property bool active: false
    property bool glass: false
    property string tooltipText: ""
    property real iconSize: 16
    property int buttonRadius: variant === "chip" ? Theme.radiusPill : Theme.radiusControl

    implicitHeight: Theme.hitTarget
    implicitWidth: Math.max(Theme.hitTarget, contentRow.implicitWidth + leftPadding + rightPadding)
    leftPadding: iconPath !== "" && text === "" ? Theme.space2 : Theme.space3
    rightPadding: leftPadding
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    font.pixelSize: Theme.fontBody
    font.features: ({ "tnum": 1 })
    font.weight: Font.Medium

    ToolTip.visible: hovered && tooltipText !== ""
    ToolTip.delay: 450
    ToolTip.text: tooltipText

    contentItem: Row {
        id: contentRow
        spacing: control.iconPath !== "" && control.text !== "" ? 6 : 0
        anchors.centerIn: parent

        SvgIcon {
            visible: control.iconPath !== ""
            pathData: control.iconPath
            size: control.iconSize
            anchors.verticalCenter: parent.verticalCenter
            color: !control.enabled ? Theme.inactive
                : ((control.variant === "primary" && !control.glass) || (control.variant === "chip" && control.active)
                   ? Theme.textOnAccent
                   : (control.variant === "danger" ? Theme.alarmText
                      : (control.active ? control.accentColor : control.textColor)))
        }

        Text {
            visible: control.text !== ""
            text: control.text
            font: control.font
            lineHeight: Theme.lineBody
            lineHeightMode: Text.FixedHeight
            color: !control.enabled ? Theme.inactive
                : (control.active && control.variant === "chip" ? Theme.textOnAccent : control.textColor)
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
        }
    }

    background: Item {
        // Frosted variant used by the floating "+" and control-panel triggers.
        GlassSurface {
            anchors.fill: parent
            visible: control.glass
            cornerRadius: control.buttonRadius
            tintOpacity: 0.62
            borderColor: {
                if (control.activeFocus)
                    return control.accentColor
                if (control.variant === "primary")
                    return Theme.withAlpha(control.accentColor, control.hovered ? 0.95 : 0.7)
                return control.hovered ? Theme.glassHighlight : Theme.glassBorder
            }
            highlightColor: control.variant === "primary"
                ? Theme.withAlpha(control.accentColor, 0.8) : Theme.glassHighlight

            Rectangle {
                anchors.fill: parent
                radius: control.buttonRadius
                color: control.down ? Theme.pressedBg : Theme.hoverBg
                opacity: control.hovered ? (control.down ? 0.6 : 0.38) : 0
                antialiasing: true
                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
            }
        }

        // Solid fallback for every ordinary action button.
        Rectangle {
            anchors.fill: parent
            visible: !control.glass
            radius: control.buttonRadius
            border.width: control.activeFocus ? 2 : 1
            border.color: {
                if (control.activeFocus)
                    return control.accentColor
                if (!control.enabled)
                    return Theme.borderSubtle
                if (control.variant === "primary")
                    return control.accentColor
                if (control.variant === "danger")
                    return Theme.withAlpha(Theme.accentAlarm, 0.55)
                if (control.variant === "chip" && control.active)
                    return control.accentColor
                if (control.variant === "ghost" && !control.hovered)
                    return "transparent"
                return control.hovered ? Theme.borderStrong : Theme.borderSubtle
            }
            color: {
                if (!control.enabled)
                    return Theme.inactiveBg
                if (control.variant === "primary")
                    return control.down ? Theme.withAlpha(control.accentColor, 0.85)
                        : (control.hovered ? Qt.lighter(control.accentColor, 1.08) : control.accentColor)
                if (control.variant === "danger")
                    return control.down ? Theme.withAlpha(Theme.accentAlarm, 0.32)
                        : (control.hovered ? Theme.withAlpha(Theme.accentAlarm, 0.22) : Theme.tintAlarm)
                if (control.variant === "chip" && control.active)
                    return control.accentColor
                if (control.variant === "ghost")
                    return control.down ? Theme.pressedBg : (control.hovered ? Theme.hoverBg : "transparent")
                return control.down ? Theme.pressedBg : (control.hovered ? Theme.hoverBg : Theme.elevatedBg)
            }

            Behavior on color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            Behavior on border.color { ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        }
    }
}
