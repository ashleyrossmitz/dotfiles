import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../theme"

ColumnLayout {
    id: root

    property string title: ""
    property string description: ""
    default property alias content: body.data

    spacing: Theme.pillControls ? 10 : 8
    Layout.fillWidth: true

    Text {
        text: root.title
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(15)
        font.weight: Font.DemiBold
        Layout.fillWidth: true
        visible: text !== ""
    }

    Text {
        text: root.description
        color: Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(12)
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
            visible: Theme.shadowEnabled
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
            implicitHeight: body.implicitHeight + Theme.cardPadding * 2
            color: Theme.cardSurface
            radius: Theme.radius
            border.width: Theme.cardBorderWidth
            border.color: Theme.border

            GlassHighlight {
                cornerRadius: card.radius
                z: 2
            }

            ColumnLayout {
                id: body

                x: Theme.cardPadding
                y: Theme.cardPadding
                width: card.width - Theme.cardPadding * 2
                spacing: 0
            }
        }
    }
}
