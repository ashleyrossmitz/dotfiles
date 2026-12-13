import QtQuick
import QtQuick.Layouts
import "../theme"

ColumnLayout {
    id: root

    property string title: ""
    property string description: ""
    default property alias content: body.data

    spacing: 8
    Layout.fillWidth: true

    Text {
        text: root.title
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 15
        font.weight: Font.DemiBold
        Layout.fillWidth: true
        visible: text !== ""
    }

    Text {
        text: root.description
        color: Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: 12
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: text !== ""
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: body.implicitHeight + Theme.cardPadding * 2
        color: Theme.bgCard
        radius: Theme.radius
        border.width: 1
        border.color: Theme.border

        ColumnLayout {
            id: body
            anchors.fill: parent
            anchors.margins: Theme.cardPadding
            spacing: 0
        }
    }
}
