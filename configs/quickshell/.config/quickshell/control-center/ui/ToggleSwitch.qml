import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property bool checked: false
    readonly property int knobSize: Theme.refined ? 18 : 16
    signal toggled()

    implicitWidth: 42
    implicitHeight: Theme.refined ? 24 : 22
    radius: Theme.pillControls ? height / 2 : 0
    color: root.checked ? Theme.accent : Theme.raisedSurface
    border.width: Theme.refined ? 0 : Theme.controlBorderWidth
    border.color: root.checked ? Theme.accent : Theme.border
    opacity: root.enabled ? 1 : 0.45

    Behavior on color {
        ColorAnimation {
            duration: Theme.animationDuration
            easing.type: Theme.refined ? Easing.OutCubic : Easing.Linear
        }
    }

    Behavior on border.color {
        ColorAnimation { duration: Theme.animationDuration }
    }

    Rectangle {
        width: root.knobSize
        height: root.knobSize
        radius: Theme.pillControls ? width / 2 : 0
        y: (root.height - height) / 2
        x: root.checked ? root.width - width - y : y
        color: root.checked ? Theme.accentText
            : (Theme.refined ? Theme.fg : Theme.fgMuted)

        Behavior on x {
            NumberAnimation {
                duration: Theme.animationDuration
                easing.type: Theme.refined ? Easing.OutCubic : Easing.Linear
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
