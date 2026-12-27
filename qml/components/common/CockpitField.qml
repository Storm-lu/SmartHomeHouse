import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

TextField {
    id: control
    property string leadingIcon: ""
    property color accentColor: Theme.accentCool

    implicitHeight: Theme.hitTarget
    leftPadding: leadingIcon !== "" ? 38 : Theme.space3
    rightPadding: Theme.space3
    color: Theme.textPrimary
    placeholderTextColor: Theme.textSecondary
    selectionColor: Theme.withAlpha(accentColor, 0.35)
    selectedTextColor: Theme.textPrimary
    font.pixelSize: Theme.fontBody
    font.features: ({ "tnum": 1 })
    verticalAlignment: TextInput.AlignVCenter

    SvgIcon {
        visible: control.leadingIcon !== ""
        pathData: control.leadingIcon
        size: 16
        color: control.activeFocus ? control.accentColor : Theme.textSecondary
        anchors.left: parent.left
        anchors.leftMargin: Theme.space3
        anchors.verticalCenter: parent.verticalCenter
    }

    background: Rectangle {
        radius: Theme.radiusControl
        color: control.activeFocus ? Theme.cardBg : Theme.inputBg
        border.width: control.activeFocus ? 2 : 1
        border.color: control.activeFocus ? control.accentColor
            : (control.hovered ? Theme.borderStrong : Theme.borderSubtle)

        Behavior on border.color { ColorAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
    }
}
