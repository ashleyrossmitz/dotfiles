import QtQuick
import QtQuick.Layouts
import Quickshell
import "../theme"

Item {
    id: root

    property var section: ({})
    property bool active: false
    signal clicked()

    implicitHeight: 42
    Layout.fillWidth: true

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        radius: Theme.radiusSmall
        color: root.active ? Theme.bgRaised : (mouseArea.containsMouse ? Theme.hover : "transparent")
        border.width: root.active ? 1 : 0
        border.color: Theme.border

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 14
        spacing: 12

        Image {
            source: Quickshell.iconPath(root.section.icon || "", true)
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            fillMode: Image.PreserveAspectFit
            opacity: root.active || mouseArea.containsMouse ? 1 : 0.7

            Behavior on opacity {
                NumberAnimation { duration: 120 }
            }
        }

        Text {
            text: root.section.title || ""
            color: root.active || mouseArea.containsMouse ? Theme.fg : Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: 12
            Layout.fillWidth: true
            elide: Text.ElideRight
            wrapMode: Text.NoWrap

            Behavior on color {
                ColorAnimation { duration: 120 }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
