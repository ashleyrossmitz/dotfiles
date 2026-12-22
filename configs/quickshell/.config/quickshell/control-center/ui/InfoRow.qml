import QtQuick
import QtQuick.Layouts
import "../theme"

RowLayout {
    id: root

    property string label: ""
    property string value: ""

    spacing: 20
    Layout.fillWidth: true
    Layout.preferredHeight: Theme.rowHeight
    implicitHeight: Theme.rowHeight

    Text {
        text: root.label
        color: Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(12)
        Layout.preferredWidth: 170
        Layout.alignment: Qt.AlignVCenter
        elide: Text.ElideRight
    }

    Text {
        text: root.value
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(12)
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
    }
}
