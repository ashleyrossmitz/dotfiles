import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property var colors: ({})
    property var style: ({})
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

    readonly property real previewWindowOpacity: root.style.windowOpacity !== undefined
        ? root.style.windowOpacity : Theme.windowOpacity
    readonly property real previewSurfaceOpacity: root.style.surfaceOpacity !== undefined
        ? root.style.surfaceOpacity : Theme.surfaceOpacity
    readonly property int previewWindowRadius: root.style.windowRadius !== undefined
        ? root.style.windowRadius : Theme.windowRadius
    readonly property int previewRadius: root.style.radiusSmall !== undefined
        ? root.style.radiusSmall : Theme.radiusSmall
    readonly property int previewCardRadius: root.style.radius !== undefined
        ? root.style.radius : Theme.radius
    readonly property int previewCardBorder: root.style.cardBorderWidth !== undefined
        ? root.style.cardBorderWidth : Theme.cardBorderWidth
    readonly property int previewControlBorder: root.style.controlBorderWidth !== undefined
        ? root.style.controlBorderWidth : Theme.controlBorderWidth
    readonly property bool previewPill: root.style.pillControls !== undefined
        ? root.style.pillControls : Theme.pillControls
    readonly property int previewFontSizeDelta: root.style.fontSizeDelta !== undefined
        ? root.style.fontSizeDelta : Theme.fontSizeDelta
    readonly property real previewHighlightOpacity: root.style.highlightOpacity !== undefined
        ? root.style.highlightOpacity : Theme.highlightOpacity
    readonly property string previewBrandName: root.style.brandName !== undefined
        ? root.style.brandName : Theme.brandName

    function withAlpha(color, alpha) {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }

    implicitWidth: 216
    implicitHeight: 124
    radius: root.previewWindowRadius
    color: root.withAlpha(root.paletteBg, root.previewWindowOpacity)
    border.width: Math.max(1, root.previewCardBorder)
    border.color: root.active ? root.paletteAccent : root.paletteBorder
    clip: true

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 1
        anchors.leftMargin: Math.max(1, root.previewWindowRadius)
        anchors.rightMargin: Math.max(1, root.previewWindowRadius)
        height: 1
        color: Qt.rgba(1, 1, 1, root.previewHighlightOpacity)
        visible: root.previewHighlightOpacity > 0
        z: 2
    }

    Rectangle {
        id: topBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.previewPill ? 20 : 18
        color: root.withAlpha(root.paletteBgAlt, root.previewSurfaceOpacity)

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.previewCardBorder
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
                    radius: root.previewPill ? width / 2 : 0
                    color: index === 0 ? root.paletteAccent : root.paletteFgSubtle
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.previewBrandName
            color: root.paletteFgMuted
            font.family: root.previewFont
            font.pixelSize: 8 + root.previewFontSizeDelta
        }
    }

    Rectangle {
        id: sidebar

        anchors.left: parent.left
        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        width: root.previewPill ? 52 : 48
        color: root.withAlpha(root.paletteBgAlt, root.previewSurfaceOpacity)

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: root.previewCardBorder
            color: root.paletteBorder
            opacity: 0.6
        }

        Column {
            x: root.previewPill ? 10 : 8
            y: root.previewPill ? 11 : 10
            spacing: root.previewPill ? 7 : 6

            Repeater {
                model: 4

                Rectangle {
                    required property int index

                    width: root.previewPill ? 32 : 28
                    height: root.previewPill ? 5 : 4
                    radius: root.previewPill ? height / 2 : 0
                    color: index === 0 ? root.paletteAccent : root.paletteBorder
                    opacity: index === 0 ? 1 : 0.75
                }
            }
        }
    }

    Column {
        anchors.left: sidebar.right
        anchors.leftMargin: root.previewPill ? 12 : 10
        anchors.right: parent.right
        anchors.rightMargin: root.previewPill ? 12 : 10
        anchors.top: topBar.bottom
        anchors.topMargin: root.previewPill ? 11 : 9
        spacing: root.previewPill ? 6 : 5

        Text {
            text: "Personalization"
            color: root.paletteFg
            font.family: root.previewFont
            font.pixelSize: (root.previewPill ? 10 : 9) + root.previewFontSizeDelta
            font.weight: Font.DemiBold
        }

        Rectangle {
            width: parent.width
            height: root.previewPill ? 4 : 3
            radius: root.previewPill ? height / 2 : 0
            color: root.paletteFgMuted
            opacity: 0.7
        }

        Rectangle {
            width: parent.width * 0.72
            height: root.previewPill ? 4 : 3
            radius: root.previewPill ? height / 2 : 0
            color: root.paletteFgSubtle
        }

        Row {
            spacing: 5

            Rectangle {
                width: 54
                height: root.previewPill ? 17 : 15
                radius: root.previewPill ? height / 2 : 0
                color: root.paletteAccent
            }

            Rectangle {
                width: 54
                height: root.previewPill ? 17 : 15
                radius: root.previewPill ? height / 2 : 0
                color: "transparent"
                border.width: root.previewControlBorder
                border.color: root.paletteBorder
            }
        }

        Rectangle {
            width: parent.width
            height: root.previewPill ? 26 : 23
            radius: root.previewCardRadius
            color: root.withAlpha(root.paletteBgCard, root.previewSurfaceOpacity)
            border.width: root.previewCardBorder
            border.color: root.paletteBorder

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 1
                anchors.leftMargin: Math.max(1, root.previewCardRadius)
                anchors.rightMargin: Math.max(1, root.previewCardRadius)
                height: 1
                color: Qt.rgba(1, 1, 1, root.previewHighlightOpacity)
                visible: root.previewHighlightOpacity > 0
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: root.previewPill ? 8 : 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.previewPill ? 5 : 4

                Rectangle {
                    width: root.previewPill ? 13 : 12
                    height: root.previewPill ? 13 : 12
                    radius: root.previewPill ? 3 : 0
                    color: root.paletteBg
                    border.width: root.previewControlBorder
                    border.color: root.paletteBorder
                }
                Rectangle {
                    width: root.previewPill ? 13 : 12
                    height: root.previewPill ? 13 : 12
                    radius: root.previewPill ? 3 : 0
                    color: root.paletteBgAlt
                    border.width: root.previewControlBorder
                    border.color: root.paletteBorder
                }
                Rectangle {
                    width: root.previewPill ? 13 : 12
                    height: root.previewPill ? 13 : 12
                    radius: root.previewPill ? 3 : 0
                    color: root.paletteFg
                }
                Rectangle {
                    width: root.previewPill ? 13 : 12
                    height: root.previewPill ? 13 : 12
                    radius: root.previewPill ? 3 : 0
                    color: root.paletteAccent
                }
                Rectangle {
                    width: root.previewPill ? 13 : 12
                    height: root.previewPill ? 13 : 12
                    radius: root.previewPill ? 3 : 0
                    color: root.paletteBorder
                }
            }
        }
    }
}
