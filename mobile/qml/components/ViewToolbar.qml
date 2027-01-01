pragma ComponentBehavior: Bound

import QtQuick
import SmartHomeHouse
import "common"

// Vertical floating view buttons positioned along the right safe area, matching
// the desktop top toolbar controls (2D/3D, day/night, full-height walls).
Item {
    id: toolbar

    property bool mode3d: true
    property bool nightMode: true
    property bool fullWalls: false
    property SoundManager soundManager: null

    signal mode3dToggled()
    signal nightModeToggled()
    signal fullWallsToggled()

    implicitWidth: Theme.hitTarget + Theme.space2
    implicitHeight: col.implicitHeight + Theme.space2

    GlassSurface {
        anchors.fill: parent
        cornerRadius: Theme.radiusPill
        tintOpacity: 0.72
        highlightEnabled: false
        shadowBlur: 18
        shadowOpacity: 0.28
    }

    Column {
        id: col
        anchors.centerIn: parent
        spacing: Theme.space1

        CockpitButton {
            width: Theme.hitTarget
            height: Theme.hitTarget
            variant: "chip"
            active: !toolbar.mode3d
            iconPath: toolbar.mode3d ? Icons.view2d : Icons.view3d
            accentColor: Theme.accentCool
            onClicked: {
                if (toolbar.soundManager)
                    toolbar.soundManager.play(SoundManager.ViewSwitch)
                toolbar.mode3dToggled()
            }
        }

        CockpitButton {
            width: Theme.hitTarget
            height: Theme.hitTarget
            variant: "chip"
            active: toolbar.nightMode
            iconPath: toolbar.nightMode ? Icons.moon : Icons.sun
            accentColor: Theme.accentCurtain
            onClicked: {
                if (toolbar.soundManager)
                    toolbar.soundManager.play(SoundManager.ViewSwitch)
                toolbar.nightModeToggled()
            }
        }

        CockpitButton {
            width: Theme.hitTarget
            height: Theme.hitTarget
            variant: "chip"
            active: toolbar.fullWalls
            enabled: toolbar.mode3d
            iconPath: Icons.wallHeight
            accentColor: Theme.accentLight
            onClicked: {
                if (toolbar.soundManager)
                    toolbar.soundManager.play(SoundManager.ViewSwitch)
                toolbar.fullWallsToggled()
            }
        }
    }
}
