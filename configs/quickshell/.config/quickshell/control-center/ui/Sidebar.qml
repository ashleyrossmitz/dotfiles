import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property var sections: []
    property int currentIndex: 0
    signal sectionSelected(int index)

    implicitWidth: 268
    color: Theme.bgAlt

    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: Theme.border
        opacity: 0.55
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                width: 34
                height: 34
                radius: Theme.radiusSmall
                color: Theme.accent

                Text {
                    anchors.centerIn: parent
                    text: "A"
                    color: Theme.bg
                    font.family: Theme.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.Bold
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: "Ash"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }

                Text {
                    text: "Control Center"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }
        }

        Item { Layout.preferredHeight: 6 }

        Text {
            text: "НАСТРОЙКИ"
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.letterSpacing: 1.2
            Layout.leftMargin: 8
        }

        Repeater {
            model: root.sections.length

            delegate: NavItem {
                required property int index
                section: root.sections[index]
                active: root.currentIndex === index
                onClicked: root.sectionSelected(index)
            }
        }

        Item { Layout.fillHeight: true }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
            opacity: 0.55
        }

        Text {
            text: "niri + Quickshell"
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: 10
            Layout.leftMargin: 6
        }

        Text {
            text: "dotfiles"
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: 10
            Layout.leftMargin: 6
        }
    }
}
