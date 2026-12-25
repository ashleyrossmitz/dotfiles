import QtQuick
import Quickshell
import Quickshell.Wayland
import "theme"
import "ui"

ShellRoot {
    FloatingWindow {
        id: window

        title: "Ash Control Center"
        implicitWidth: 1120
        implicitHeight: 760
        minimumSize: Qt.size(900, 720)
        color: "transparent"
        mask: Theme.windowRadius > 0 ? windowMask : null
        visible: true
        // Closing through the compositor hides the proxy window; quit so a
        // later watcher reload cannot resurrect the hidden window.
        onClosed: Qt.quit()

        BackgroundEffect.blurRegion: Region {
            item: Theme.blurEnabled ? window.contentItem : null
            radius: Theme.windowRadius
        }

        Rectangle {
            id: backdrop

            anchors.fill: parent
            radius: Theme.windowRadius
            color: Theme.windowSurface

            ControlCenterContent {
                anchors.fill: parent
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.windowRadius
            color: "transparent"
            border.width: Theme.windowRadius > 0 ? Theme.cardBorderWidth : 0
            border.color: Theme.border
            z: 1000
        }

        GlassHighlight {
            cornerRadius: Theme.windowRadius
            z: 1001
        }

        Region {
            id: windowMask

            item: backdrop
            radius: Theme.windowRadius
        }
    }

    DisplayIdentifyOverlay {}

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: Qt.quit()
    }
}
