import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property var colors: ({})
    property string fontFamily: ""
    property bool active: false

    readonly property color paletteBg: root.colors["bg"] || Theme.bg
    readonly property color paletteBgAlt: root.colors["bg-alt"] || Theme.bgAlt
    readonly property color paletteBgCard: root.colors["bg-card"] || Theme.bgCard
    readonly property color paletteFg: root.colors["fg"] || Theme.fg
    readonly property color paletteFgMuted: root.colors["fg-muted"] || Theme.fgMuted
    readonly property color paletteFgSubtle: root.colors["fg-subtle"] || Theme.fgSubtle
    readonly property color paletteAccent: root.colors["accent"] || Theme.accent
    readonly property color paletteBorder: root.colors["border"] || Theme.border
    readonly property string previewFont: root.fontFamily !== ""
        ? root.fontFamily : Theme.fontFamily

    implicitWidth: 216
    implicitHeight: 124
    radius: Theme.radiusSmall
    color: root.paletteBg
    border.width: 1
    border.color: root.active ? Theme.accent : root.paletteBorder
    clip: true

    Rectangle {
        id: topBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 18
        color: root.paletteBgAlt

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 1
            color: root.paletteBorder
            opacity: 0.7
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: 3

                Rectangle {
                    required property int index

                    width: 5
                    height: 5
                    color: index === 0 ? root.paletteAccent : root.paletteFgSubtle
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: "Ash"
            color: root.paletteFgMuted
            font.family: root.previewFont
            font.pixelSize: 8
        }
    }

    Rectangle {
        id: sidebar

        anchors.left: parent.left
        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        width: 48
        color: root.paletteBgAlt

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 1
            color: root.paletteBorder
            opacity: 0.6
        }

        Column {
            x: 8
            y: 10
            spacing: 6

            Repeater {
                model: 4

                Rectangle {
                    required property int index

                    width: 28
                    height: 4
                    color: index === 0 ? root.paletteAccent : root.paletteBorder
                    opacity: index === 0 ? 1 : 0.75
                }
            }
        }
    }

    Column {
        anchors.left: sidebar.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.top: topBar.bottom
        anchors.topMargin: 9
        spacing: 5

        Text {
            text: "Personalization"
            color: root.paletteFg
            font.family: root.previewFont
            font.pixelSize: 9
            font.weight: Font.DemiBold
        }

        Rectangle {
            width: parent.width
            height: 3
            color: root.paletteFgMuted
            opacity: 0.7
        }

        Rectangle {
            width: parent.width * 0.72
            height: 3
            color: root.paletteFgSubtle
        }

        Row {
            spacing: 5

            Rectangle {
                width: 54
                height: 15
                color: root.paletteAccent
            }

            Rectangle {
                width: 54
                height: 15
                color: "transparent"
                border.width: 1
                border.color: root.paletteBorder
            }
        }

        Rectangle {
            width: parent.width
            height: 23
            color: root.paletteBgCard
            border.width: 1
            border.color: root.paletteBorder

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Rectangle {
                    width: 12
                    height: 12
                    color: root.paletteBg
                    border.width: 1
                    border.color: root.paletteBorder
                }
                Rectangle {
                    width: 12
                    height: 12
                    color: root.paletteBgAlt
                    border.width: 1
                    border.color: root.paletteBorder
                }
                Rectangle {
                    width: 12
                    height: 12
                    color: root.paletteFg
                }
                Rectangle {
                    width: 12
                    height: 12
                    color: root.paletteAccent
                }
                Rectangle {
                    width: 12
                    height: 12
                    color: root.paletteBorder
                }
            }
        }
    }
}
