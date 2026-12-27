pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import SmartHomeHouse
import "../common"

// Settings tab consolidating room management, JSON storage, audio controls and quit.
ScrollView {
    id: page
    property var backend: null
    property SoundManager soundManager: null
    property SkySettings skySettings: null
    property int sectionIndex: 0   // 0: 空间管理, 1: 配置与系统

    signal result(string error, string message)
    signal replaySplashRequested()

    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    ColumnLayout {
        width: page.availableWidth
        spacing: Theme.space3

        Item { Layout.preferredHeight: Theme.space1 }

        // Sub-navigation pills
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            spacing: Theme.space2

            CockpitButton {
                Layout.fillWidth: true
                variant: "chip"
                active: page.sectionIndex === 0
                accentColor: Theme.accentCool
                iconPath: Icons.room
                text: "空间管理"
                onClicked: {
                    page.sectionIndex = 0
                    if (page.soundManager)
                        page.soundManager.play(SoundManager.Click)
                }
            }

            CockpitButton {
                Layout.fillWidth: true
                variant: "chip"
                active: page.sectionIndex === 1
                accentColor: Theme.accentCool
                iconPath: Icons.save
                text: "存储与系统"
                onClicked: {
                    page.sectionIndex = 1
                    if (page.soundManager)
                        page.soundManager.play(SoundManager.Click)
                }
            }
        }

        // Section 0: Room management
        RoomPage {
            visible: page.sectionIndex === 0
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            backend: page.backend
            soundManager: page.soundManager
            onResult: (error, msg) => page.result(error, msg)
        }

        // Section 1: Storage + Audio + Quit
        ColumnLayout {
            visible: page.sectionIndex === 1
            Layout.fillWidth: true
            Layout.leftMargin: Theme.space4
            Layout.rightMargin: Theme.space4
            spacing: Theme.space3

            StoragePage {
                Layout.fillWidth: true
                backend: page.backend
                soundManager: page.soundManager
                onResult: (error, msg) => page.result(error, msg)
            }

            // Audio settings card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: audioCol.implicitHeight + Theme.space4 * 2
                radius: Theme.radiusCard
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderSubtle

                ColumnLayout {
                    id: audioCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.space4
                    spacing: Theme.space3

                    Text {
                        text: "音效设置"
                        font.pixelSize: Theme.fontSection
                        lineHeight: Theme.lineSection
                        lineHeightMode: Text.FixedHeight
                        height: 20
                        Layout.preferredHeight: 20
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                        textFormat: Text.PlainText
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space2

                        CockpitButton {
                            variant: "secondary"
                            iconPath: page.soundManager && page.soundManager.muted ? Icons.volumeOff : Icons.volumeOn
                            text: page.soundManager && page.soundManager.muted ? "已静音" : "声音开启"
                            enabled: page.soundManager !== null
                            tooltipText: "切换静音状态"
                            onClicked: {
                                if (!page.soundManager)
                                    return
                                const nextMuted = !page.soundManager.muted
                                page.soundManager.setMuted(nextMuted)
                                if (!nextMuted)
                                    page.soundManager.play(SoundManager.Click)
                            }
                        }

                        CockpitSlider {
                            id: volumeSlider
                            Layout.fillWidth: true
                            from: 0
                            to: 1
                            stepSize: 0.01
                            enabled: page.soundManager !== null
                            accentColor: Theme.accentCool
                            value: page.soundManager ? page.soundManager.volume : 0.8
                            property int lastTickStep: Math.round(value * 100)
                            onValueChanged: {
                                if (!pressed)
                                    lastTickStep = Math.round(value * 100)
                            }
                            onMoved: {
                                if (!page.soundManager)
                                    return
                                page.soundManager.setVolume(value)
                                const step = Math.round(value * 100)
                                if (step !== lastTickStep) {
                                    lastTickStep = step
                                    page.soundManager.play(SoundManager.SliderTick)
                                }
                            }
                        }

                        Text {
                            Layout.preferredWidth: 44
                            horizontalAlignment: Text.AlignRight
                            text: Math.round(volumeSlider.value * 100) + "%"
                            font.pixelSize: Theme.fontCaption
                            lineHeight: Theme.lineCaption
                            lineHeightMode: Text.FixedHeight
                            height: 16
                            Layout.preferredHeight: 16
                            verticalAlignment: Text.AlignVCenter
                            font.features: ({ "tnum": 1 })
                            color: Theme.textPrimary
                            textFormat: Text.PlainText
                        }
                    }

                    Text {
                        visible: page.soundManager !== null && !page.soundManager.available
                        text: "未检测到音频输出设备，已自动静默运行。"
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
                }
            }

            // Sky effects card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: skyCol.implicitHeight + Theme.space4 * 2
                radius: Theme.radiusCard
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderSubtle

                ColumnLayout {
                    id: skyCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.space4
                    spacing: Theme.space3

                    Text {
                        text: "天空效果"
                        font.pixelSize: Theme.fontSection
                        lineHeight: Theme.lineSection
                        lineHeightMode: Text.FixedHeight
                        height: 20
                        Layout.preferredHeight: 20
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                        textFormat: Text.PlainText
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space2

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: "夜间流星雨"
                                font.pixelSize: Theme.fontBody
                                lineHeight: Theme.lineBody
                                lineHeightMode: Text.FixedHeight
                                height: 17
                                Layout.preferredHeight: 17
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                font.weight: Font.Medium
                                color: Theme.textPrimary
                                textFormat: Text.PlainText
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "夜间模式下，在 3D 场景与 2D 平面图后方随机划过流星。"
                                font.pixelSize: Theme.fontCaption
                                lineHeight: Theme.lineCaption
                                lineHeightMode: Text.FixedHeight
                                height: 32
                                Layout.preferredHeight: 32
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                color: Theme.textSecondary
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                            }
                        }

                        CockpitSwitch {
                            Layout.alignment: Qt.AlignVCenter
                            enabled: page.skySettings !== null
                            checked: page.skySettings ? page.skySettings.meteorShowerEnabled : true
                            accentColor: Theme.primary
                            thumbOnColor: Theme.primaryContent
                            tooltipText: "切换夜间流星雨（立即生效并自动保存）"
                            onToggled: {
                                if (!page.skySettings)
                                    return
                                page.skySettings.meteorShowerEnabled = checked
                                if (page.soundManager)
                                    page.soundManager.play(checked ? SoundManager.SwitchOn : SoundManager.SwitchOff)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space2

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: "冬季飘雪"
                                font.pixelSize: Theme.fontBody
                                lineHeight: Theme.lineBody
                                lineHeightMode: Text.FixedHeight
                                height: 17
                                Layout.preferredHeight: 17
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                font.weight: Font.Medium
                                color: Theme.textPrimary
                                textFormat: Text.PlainText
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "主视图上方飘落柔和雪花；鼠标划过时可带起一阵微风。默认在 12 月至 2 月开启。"
                                font.pixelSize: Theme.fontCaption
                                lineHeight: Theme.lineCaption
                                lineHeightMode: Text.FixedHeight
                                height: 32
                                Layout.preferredHeight: 32
                                verticalAlignment: Text.AlignVCenter
                                font.features: ({ "tnum": 1 })
                                color: Theme.textSecondary
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                            }
                        }

                        CockpitSwitch {
                            Layout.alignment: Qt.AlignVCenter
                            enabled: page.skySettings !== null
                            checked: page.skySettings ? page.skySettings.snowfallEnabled : true
                            accentColor: Theme.primary
                            thumbOnColor: Theme.primaryContent
                            tooltipText: "切换冬季飘雪（立即生效并自动保存）"
                            onToggled: {
                                if (!page.skySettings)
                                    return
                                page.skySettings.snowfallEnabled = checked
                                if (page.soundManager)
                                    page.soundManager.play(checked ? SoundManager.SwitchOn : SoundManager.SwitchOff)
                            }
                        }
                    }
                }
            }

            // Replay startup animation & quick tips
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: tipsCol.implicitHeight + Theme.space4 * 2
                radius: Theme.radiusCard
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderSubtle

                ColumnLayout {
                    id: tipsCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.space4
                    spacing: Theme.space2

                    Text {
                        text: "体验与快捷键"
                        font.pixelSize: Theme.fontSection
                        lineHeight: Theme.lineSection
                        lineHeightMode: Text.FixedHeight
                        height: 20
                        Layout.preferredHeight: 20
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        font.weight: Font.Medium
                        color: Theme.textPrimary
                        textFormat: Text.PlainText
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "· Esc 收起控制面板\n· 点击 3D/2D 任意房间直达对应设备卡\n· 窗帘支持直接在小窗户上左右拖拽\n· 门锁解锁需长按 0.9 秒确认"
                        font.pixelSize: Theme.fontCaption
                        lineHeight: Theme.lineCaption
                        lineHeightMode: Text.FixedHeight
                        height: 87
                        Layout.preferredHeight: 87
                        verticalAlignment: Text.AlignVCenter
                        font.features: ({ "tnum": 1 })
                        color: Theme.textSecondary
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }

                    CockpitButton {
                        Layout.fillWidth: true
                        variant: "secondary"
                        iconPath: Icons.refresh
                        text: "重播启动动画"
                        accentColor: Theme.accentCool
                        tooltipText: "重新播放蓝图启动动画与 3D 墙体升起开场"
                        onClicked: {
                            if (page.soundManager)
                                page.soundManager.play(SoundManager.Click)
                            page.replaySplashRequested()
                        }
                    }
                }
            }

            // Quit card
            CockpitButton {
                Layout.fillWidth: true
                variant: "danger"
                iconPath: Icons.exit
                text: "退出程序"
                tooltipText: "关闭 SmartHomeHouse 应用"
                onClicked: {
                    if (page.soundManager)
                        page.soundManager.play(SoundManager.Click)
                    Qt.quit()
                }
            }
        }

        Item { Layout.preferredHeight: Theme.space2 }
    }
}
