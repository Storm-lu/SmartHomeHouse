pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse

// Labelled placeholder page used while a mobile tab is awaiting its milestone.
Item {
    id: placeholder

    property string iconPath: Icons.tabDevices
    property string title: ""
    property string subtitle: "此页面将在后续步骤实现"

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.space4
        implicitHeight: contentCol.implicitHeight + Theme.space6 * 2
        radius: Theme.radiusCard
        color: Theme.cardBg
        border.width: 1
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Theme.space4
            spacing: Theme.space2

            SvgIcon {
                Layout.alignment: Qt.AlignHCenter
                pathData: placeholder.iconPath
                size: Theme.iconXl
                color: Theme.accentCool
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: placeholder.title
                font.pixelSize: Theme.fontSection
                lineHeight: Theme.lineSection
                lineHeightMode: Text.FixedHeight
                font.weight: Font.Medium
                color: Theme.textPrimary
                textFormat: Text.PlainText
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: placeholder.subtitle
                font.pixelSize: Theme.fontCaption
                lineHeight: Theme.lineCaption
                lineHeightMode: Text.FixedHeight
                color: Theme.textSecondary
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }
}
