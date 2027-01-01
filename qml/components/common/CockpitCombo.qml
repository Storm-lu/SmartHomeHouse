pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import SmartHomeHouse

ComboBox {
    id: control
    property color accentColor: Theme.accentCool
    property bool closeOnBack: false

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

        contentItem: Item {
            implicitHeight: listView.implicitHeight

            ListView {
                id: listView
                anchors.fill: parent
                clip: true
                focus: control.closeOnBack
                implicitHeight: contentHeight
                interactive: !control.closeOnBack
                model: control.popup.visible ? control.delegateModel : null
                currentIndex: control.highlightedIndex
                ScrollIndicator.vertical: ScrollIndicator {}

                Keys.onPressed: (event) => {
                    if (control.popup.visible && control.closeOnBack
                        && (event.key === Qt.Key_Back || event.key === Qt.Key_Escape)) {
                        control.popup.close()
                        control.forceActiveFocus()
                        event.accepted = true
                    }
                }
            }

            // Android popup lists do not receive touch drags through the
            // Flickable reliably. Handle mobile touch scrolling and selection
            // here; desktop keeps the stock interactive list.
            MouseArea {
                anchors.fill: parent
                enabled: control.closeOnBack
                preventStealing: true
                property real pressY: 0
                property real startY: 0
                property bool dragging: false

                onPressed: (mouse) => {
                    pressY = mouse.y
                    startY = listView.contentY
                    dragging = false
                }
                onPositionChanged: (mouse) => {
                    const delta = mouse.y - pressY
                    if (!dragging && Math.abs(delta) > 8)
                        dragging = true
                    if (dragging) {
                        const maxY = Math.max(0, listView.contentHeight - listView.height)
                        listView.contentY = Math.max(0, Math.min(maxY, startY - delta))
                    }
                }
                onReleased: (mouse) => {
                    if (!dragging) {
                        const index = Math.floor((listView.contentY + mouse.y) / Theme.hitTarget)
                        if (index >= 0 && index < control.count) {
                            control.currentIndex = index
                            control.activated(index)
                            control.popup.close()
                        }
                    }
                    dragging = false
                }
                onCanceled: dragging = false
            }
        }

        background: Rectangle {
            radius: Theme.radiusControl
            color: Theme.elevatedBg
            border.width: 1
            border.color: Theme.borderStrong
        }
    }
}
