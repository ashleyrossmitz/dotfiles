import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../theme"

ColumnLayout {
    id: root

    property string title: ""
    property string description: ""
    readonly property bool grouped: Theme.refined
    readonly property int inset: Theme.refined ? 16 : Theme.cardPadding
    default property alias content: body.data

    spacing: Theme.refined ? 6 : (Theme.pillControls ? 10 : 8)
    Layout.fillWidth: true

    Text {
        text: root.title
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(Theme.refined ? 13 : 15)
        font.weight: Font.DemiBold
        Layout.fillWidth: true
        visible: text !== ""
    }

    Text {
        text: root.description
        color: Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(Theme.refined ? 11 : 12)
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: text !== ""
    }

    Item {
        id: cardWrap

        Layout.fillWidth: true
        Layout.preferredHeight: card.height
        implicitHeight: card.height

        RectangularShadow {
            anchors.fill: card
            visible: Theme.shadowEnabled && !root.grouped
            radius: card.radius
            color: Theme.shadowColor
            blur: Theme.shadowBlur
            spread: 0
            offset.x: 0
            offset.y: Theme.shadowOffset
        }

        Rectangle {
            id: card

            width: parent.width
            height: implicitHeight
            implicitHeight: body.implicitHeight + root.inset * 2
            color: Theme.cardSurface
            radius: Theme.radius
            border.width: root.grouped ? 0 : Theme.cardBorderWidth
            border.color: Theme.border

            GlassHighlight {
                cornerRadius: card.radius
                z: 2
            }

            ColumnLayout {
                id: body

                x: root.inset
                y: root.inset
                width: card.width - root.inset * 2
                spacing: 0
            }
        }
    }
}
