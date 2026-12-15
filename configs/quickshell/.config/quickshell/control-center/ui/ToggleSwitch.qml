import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property bool checked: false
    signal toggled()

    implicitWidth: 42
    implicitHeight: 22
    radius: height / 2
    color: root.checked ? Theme.accent : Theme.bgRaised
    border.width: 1
    border.color: root.checked ? Theme.accent : Theme.border
    opacity: root.enabled ? 1 : 0.45

    Rectangle {
        width: 16
        height: 16
        radius: 8
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? Theme.bg : Theme.fgMuted

        Behavior on x {
            NumberAnimation { duration: 120 }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
