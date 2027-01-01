import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property var sections: []
    property int currentIndex: 0
    signal sectionSelected(int index)

    implicitWidth: Theme.sidebarWidth
    color: Theme.altSurface
    topLeftRadius: Theme.windowRadius
    bottomLeftRadius: Theme.windowRadius
    topRightRadius: 0
    bottomRightRadius: 0

    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: Theme.cardBorderWidth
        color: Theme.border
        opacity: Theme.pillControls ? 0.4 : 0.55
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.cardPadding - 2
        spacing: Theme.pillControls ? 8 : 6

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
                    text: Theme.brandMark
                    color: Theme.accentText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(18)
                    font.weight: Font.Bold
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: Theme.brandName
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(15)
                    font.weight: Font.DemiBold
                }

                Text {
                    text: "Control Center"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                }
            }
        }

        Item { Layout.preferredHeight: Theme.pillControls ? 8 : 6 }

        Text {
            text: "SETTINGS"
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(9)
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
            implicitHeight: Math.max(1, Theme.cardBorderWidth)
            color: Theme.border
            opacity: Theme.pillControls ? 0.4 : 0.55
        }

        Text {
            text: "niri + Quickshell"
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(10)
            Layout.leftMargin: 6
        }

        Text {
            text: "dotfiles"
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(10)
            Layout.leftMargin: 6
        }
    }
}
