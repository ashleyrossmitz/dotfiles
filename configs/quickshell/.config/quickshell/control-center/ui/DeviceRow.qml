import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    id: root

    property string title: ""
    property bool active: false
    signal clicked()

    implicitHeight: Theme.pillControls ? 56 : 52
    Layout.fillWidth: true

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
        color: mouseArea.containsMouse ? Theme.hover : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animationDuration }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 2
        anchors.rightMargin: 2
        spacing: 12

        Rectangle {
            implicitWidth: 14
            implicitHeight: 14
            radius: Theme.pillControls ? width / 2 : 0
            color: "transparent"
            border.width: Theme.controlBorderWidth
            border.color: root.active ? Theme.accent : Theme.fgSubtle
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                anchors.centerIn: parent
                width: 6
                height: 6
                radius: Theme.pillControls ? width / 2 : 0
                color: Theme.accent
                visible: root.active
            }
        }

        Text {
            text: root.title
            color: root.active || Theme.refined ? Theme.fg : Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(Theme.refined ? 13 : 12)
            font.weight: Theme.refined && root.active ? Font.DemiBold : Font.Normal
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            elide: Text.ElideRight
        }

        Text {
            text: root.active ? "selected" : ""
            color: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(Theme.refined ? 11 : 10)
            font.weight: Theme.refined ? Font.Medium : Font.Normal
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
