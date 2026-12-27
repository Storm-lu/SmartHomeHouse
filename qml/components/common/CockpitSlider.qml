import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

Slider {
    id: control
    property color accentColor: Theme.accentCool
    property color trackBgColor: Theme.inputBg
    property bool useGradientTrack: false
    property color gradientStart: "#FFA23A"
    property color gradientEnd: "#CFE8FF"

    implicitHeight: Theme.hitTarget
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        implicitWidth: 160
        implicitHeight: 6
        width: control.availableWidth
        height: 6
        radius: 3
        color: control.trackBgColor

        Rectangle {
            visible: control.useGradientTrack
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: control.gradientStart }
                GradientStop { position: 0.5; color: "#FFE0A3" }
                GradientStop { position: 1.0; color: control.gradientEnd }
            }
        }

        Rectangle {
            visible: !control.useGradientTrack
            width: control.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: control.enabled ? control.accentColor : Theme.inactive
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        implicitWidth: 20
        implicitHeight: 20
        radius: 10
        color: control.enabled ? Theme.textPrimary : Theme.inactive
        border.width: control.pressed || control.activeFocus ? 3 : 2
        border.color: control.enabled ? control.accentColor : Theme.borderSubtle
        scale: control.pressed ? 1.15 : (control.hovered ? 1.06 : 1.0)

        Behavior on scale { NumberAnimation { duration: Theme.motionStateMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.motionStateCurve } }
    }
}
