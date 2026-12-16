import QtQuick
import Quickshell
import "theme"
import "ui"

ShellRoot {
    FloatingWindow {
        id: window

        title: "Ash Control Center"
        implicitWidth: 1120
        implicitHeight: 760
        minimumSize: Qt.size(900, 720)
        color: Theme.bg
        visible: true

        ControlCenterContent {
            anchors.fill: parent
        }
    }

    DisplayIdentifyOverlay {}

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: Qt.quit()
    }
}
