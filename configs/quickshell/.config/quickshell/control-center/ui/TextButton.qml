import QtQuick
import "../theme"

Text {
    id: root

    signal clicked()

    color: !root.enabled ? Theme.fgSubtle
        : mouseArea.containsMouse ? Theme.fg : Theme.accent
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize(12)
    font.underline: mouseArea.containsMouse && root.enabled

    Behavior on color {
        ColorAnimation { duration: Theme.animationDuration }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}
