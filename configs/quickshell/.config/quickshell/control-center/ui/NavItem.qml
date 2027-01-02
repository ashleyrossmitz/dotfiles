import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import "../theme"

Item {
    id: root

    property var section: ({})
    property bool active: false
    signal clicked()

    implicitHeight: Theme.refined ? Math.min(40, Theme.rowHeight - 6)
        : Math.min(48, Theme.rowHeight - 2)
    Layout.fillWidth: true

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: Theme.refined ? 0 : 8
        anchors.rightMargin: Theme.refined ? 0 : 8
        radius: Theme.radiusSmall
        color: root.active
            ? (Theme.refined ? Theme.accentSoft : Theme.raisedSurface)
            : (mouseArea.containsMouse ? Theme.hover : "transparent")
        border.width: root.active && !Theme.refined ? Theme.controlBorderWidth : 0
        border.color: Theme.border

        Behavior on color {
            ColorAnimation { duration: Theme.animationDuration }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 14
        spacing: 12

        Item {
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18

            Image {
                id: iconImage

                anchors.fill: parent
                source: Quickshell.iconPath(root.section.icon || "", true)
                fillMode: Image.PreserveAspectFit
                visible: !Theme.monochromeIcons
                opacity: root.active || mouseArea.containsMouse ? 1 : 0.7

                Behavior on opacity {
                    NumberAnimation { duration: Theme.animationDuration }
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: iconImage
                visible: Theme.monochromeIcons
                colorization: 1.0
                colorizationColor: Theme.refined && root.active
                    ? Theme.accent
                    : (root.active || mouseArea.containsMouse ? Theme.fg : Theme.fgMuted)
                autoPaddingEnabled: false

                Behavior on colorizationColor {
                    ColorAnimation { duration: Theme.animationDuration }
                }
            }
        }

        Text {
            text: root.section.title || ""
            color: root.active || mouseArea.containsMouse ? Theme.fg : Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
            font.weight: Theme.refined && root.active ? Font.DemiBold : Font.Normal
            Layout.fillWidth: true
            elide: Text.ElideRight
            wrapMode: Text.NoWrap

            Behavior on color {
                ColorAnimation { duration: Theme.animationDuration }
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
