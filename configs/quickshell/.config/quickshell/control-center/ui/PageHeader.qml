import QtQuick
import QtQuick.Layouts
import "../theme"

ColumnLayout {
    id: root

    property string title: ""
    property string subtitle: ""

    spacing: Theme.pillControls ? 6 : 4
    Layout.fillWidth: true

    Text {
        text: root.title
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.titleSize
        font.weight: Font.DemiBold
        Layout.fillWidth: true
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }

    Text {
        text: root.subtitle
        color: Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(13)
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: text !== ""
    }
}
