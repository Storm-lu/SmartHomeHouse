pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import SmartHomeHouse

// Mobile bottom navigation bar matching the desktop ControlPanel TabBar tokens.
// Extends its solid background into the bottom safe area while keeping the four
// touch targets (>= 48 dp) comfortably above the gesture pill.
Item {
    id: navBar

    property int currentIndex: 0
    property real bottomInset: 0
    property SoundManager soundManager: null

    readonly property int barHeight: Math.max(Theme.tabBarHeight, 56)
    implicitHeight: barHeight + bottomInset

    signal tabActivated(int index)

    readonly property var tabs: [
        { label: "设备", icon: Icons.tabDevices },
        { label: "场景", icon: Icons.tabScenes },
        { label: "日志", icon: Icons.tabLogs },
        { label: "设置", icon: Icons.tabSettings }
    ]

    Rectangle {
        anchors.fill: parent
        color: Theme.panelSolid
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Theme.borderSubtle
    }

    RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: navBar.barHeight
        spacing: 0

        Repeater {
            model: navBar.tabs
            delegate: Item {
                id: tabItem
                required property var modelData
                required property int index
                readonly property bool selected: navBar.currentIndex === index

                Layout.fillWidth: true
                Layout.fillHeight: true
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.label

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Item {
                        width: Math.min(64, tabItem.width - Theme.space2)
                        height: 30
                        anchors.horizontalCenter: parent.horizontalCenter

                        Rectangle {
                            anchors.centerIn: parent
                            width: tabItem.selected ? parent.width : 0
                            height: 30
                            radius: height / 2
                            color: Theme.secondaryContainer
                            Behavior on width {
                                NumberAnimation {
                                    duration: Theme.motionPillMs
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.motionStateCurve
                                }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: tabItem.selected ? Theme.secondaryContainerContent : Theme.surfaceVariantContent
                            opacity: tabMouse.pressed ? Theme.statePressedOpacity : 0
                            visible: opacity > 0
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Theme.motionStateMs
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.motionStateCurve
                                }
                            }
                        }

                        SvgIcon {
                            anchors.centerIn: parent
                            pathData: tabItem.modelData.icon
                            size: Theme.iconMd
                            filled: tabItem.selected
                            color: tabItem.selected ? Theme.secondaryContainerContent : Theme.surfaceVariantContent
                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.motionSelectionMs
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.motionStateCurve
                                }
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tabItem.modelData.label
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: Theme.lineCaption
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: tabItem.selected ? Theme.surfaceContent : Theme.surfaceVariantContent
                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.motionSelectionMs
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theme.motionStateCurve
                            }
                        }
                        textFormat: Text.PlainText
                    }
                }

                MouseArea {
                    id: tabMouse
                    anchors.fill: parent
                    onClicked: {
                        if (navBar.soundManager)
                            navBar.soundManager.play(SoundManager.Click)
                        navBar.currentIndex = tabItem.index
                        navBar.tabActivated(tabItem.index)
                    }
                }
            }
        }
    }
}
