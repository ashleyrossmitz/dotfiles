import QtQuick
import "../theme"

Text {
    id: root

    signal clicked()

    color: !root.enabled ? Theme.fgSubtle
        : mouseArea.containsMouse ? Theme.fg : Theme.accent
    font.family: Theme.fontFamily
    font.pixelSize: 12
    font.underline: mouseArea.containsMouse && root.enabled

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
