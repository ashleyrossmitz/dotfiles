import QtQuick
import "../theme"

Rectangle {
    id: root

    property string text: ""
    property bool primary: false

    signal clicked()

    implicitWidth: label.implicitWidth + 30
    implicitHeight: 32
    radius: Theme.radiusSmall
    color: !root.enabled ? Theme.bgRaised
        : root.primary ? (mouseArea.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
        : (mouseArea.containsMouse ? Theme.bgRaised : "transparent")
    border.width: 1
    border.color: !root.enabled ? Theme.border
        : root.primary ? Theme.accent : Theme.border

    Behavior on color {
        ColorAnimation { duration: 120 }
    }

    Text {
        id: label

        anchors.centerIn: parent
        text: root.text
        color: !root.enabled ? Theme.fgSubtle
            : root.primary ? Theme.bg : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.weight: root.primary ? Font.DemiBold : Font.Normal
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}
