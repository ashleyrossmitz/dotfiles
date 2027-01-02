import QtQuick
import "../theme"

Text {
    id: root

    signal clicked()

    color: !root.enabled ? Theme.fgSubtle
        : mouseArea.containsMouse
            ? (Theme.refined ? Qt.lighter(Theme.accent, 1.15) : Theme.fg)
            : Theme.accent
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize(12)
    font.weight: Theme.refined ? Font.Medium : Font.Normal
    font.underline: mouseArea.containsMouse && root.enabled && !Theme.refined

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
