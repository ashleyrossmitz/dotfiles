import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property bool checked: false
    signal toggled()

    implicitWidth: 42
    implicitHeight: 22
    radius: Theme.pillControls ? height / 2 : 0
    color: root.checked ? Theme.accent : Theme.raisedSurface
    border.width: Theme.controlBorderWidth
    border.color: root.checked ? Theme.accent : Theme.border
    opacity: root.enabled ? 1 : 0.45

    Behavior on color {
        ColorAnimation { duration: Theme.animationDuration }
    }

    Behavior on border.color {
        ColorAnimation { duration: Theme.animationDuration }
    }

    Rectangle {
        width: 16
        height: 16
        radius: Theme.pillControls ? width / 2 : 0
        y: (root.height - height) / 2
        x: root.checked ? root.width - width - y : y
        color: root.checked ? Theme.accentText : Theme.fgMuted

        Behavior on x {
            NumberAnimation { duration: Theme.animationDuration }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
