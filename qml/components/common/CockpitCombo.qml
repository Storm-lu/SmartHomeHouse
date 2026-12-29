pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

ComboBox {
    id: control
    property color accentColor: Theme.accentCool

    implicitHeight: Theme.hitTarget
    leftPadding: Theme.space3
    rightPadding: 34
    font.pixelSize: Theme.fontBody
    font.features: ({ "tnum": 1 })
    hoverEnabled: true

    contentItem: Text {
        leftPadding: 0
        rightPadding: 0
        text: control.displayText
        font: control.font
        lineHeight: Theme.lineBody
        lineHeightMode: Text.FixedHeight
        height: Theme.lineBody
        color: control.enabled ? Theme.textPrimary : Theme.inactive
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    indicator: SvgIcon {
        pathData: Icons.chevronDown
        size: 16
        color: control.enabled ? Theme.textSecondary : Theme.inactive
        anchors.right: parent.right
        anchors.rightMargin: Theme.space3
        anchors.verticalCenter: parent.verticalCenter
    }

    background: Rectangle {
        radius: Theme.radiusControl
        color: control.pressed ? Theme.pressedBg : (control.hovered ? Theme.hoverBg : Theme.inputBg)
        border.width: control.activeFocus || control.popup.visible ? 2 : 1
        border.color: control.activeFocus || control.popup.visible ? control.accentColor
            : (control.hovered ? Theme.borderStrong : Theme.borderSubtle)
    }

    delegate: ItemDelegate {
        id: itemDelegate
        required property int index
        required property var modelData
        width: control.popup.width
        implicitHeight: Theme.hitTarget
        highlighted: control.highlightedIndex === index

        contentItem: Text {
            text: control.textRole ? itemDelegate.modelData[control.textRole] : String(itemDelegate.modelData)
            font.pixelSize: Theme.fontBody
            lineHeight: Theme.lineBody
            lineHeightMode: Text.FixedHeight
            height: Theme.lineBody
            font.features: ({ "tnum": 1 })
            color: itemDelegate.highlighted ? Theme.textOnAccent : Theme.textPrimary
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }

        background: Rectangle {
            radius: Theme.space2
            color: itemDelegate.highlighted ? control.accentColor
                : (itemDelegate.hovered ? Theme.hoverBg : "transparent")
        }
    }

    popup: Popup {
        y: control.height + 4
        width: control.width
        implicitHeight: Math.min(260, contentItem.implicitHeight + 12)
        padding: 6

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}
        }

        background: Rectangle {
            radius: Theme.radiusControl
            color: Theme.elevatedBg
            border.width: 1
            border.color: Theme.borderStrong
        }
    }
}
