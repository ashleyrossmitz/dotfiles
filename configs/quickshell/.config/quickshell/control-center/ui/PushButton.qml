import QtQuick
import "../theme"

Rectangle {
    id: root

    property string text: ""
    property bool primary: false

    signal clicked()

    implicitWidth: label.implicitWidth + 30
    implicitHeight: 32 + Theme.fontSizeDelta * 2
    radius: Theme.pillControls ? height / 2 : Theme.radiusSmall
    color: !root.enabled ? Theme.raisedSurface
        : root.primary ? (mouseArea.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
        : (mouseArea.containsMouse ? Theme.raisedSurface : "transparent")
    border.width: Theme.controlBorderWidth
    border.color: !root.enabled ? Theme.border
        : root.primary ? Theme.accent : Theme.border

    Behavior on color {
        ColorAnimation { duration: Theme.animationDuration }
    }

    Text {
        id: label

        anchors.centerIn: parent
        text: root.text
        color: !root.enabled ? Theme.fgSubtle
            : root.primary ? Theme.accentText : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(12)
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
