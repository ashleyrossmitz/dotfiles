import QtQuick
import QtQuick.Layouts
import "../theme"

RowLayout {
    id: root

    property string label: ""
    property string value: ""
    property string actionText: ""

    signal actionClicked()

    spacing: 16
    Layout.fillWidth: true
    Layout.preferredHeight: Theme.rowHeight
    implicitHeight: Theme.rowHeight

    Text {
        text: root.label
        color: Theme.refined ? Theme.fg : Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(Theme.refined ? 13 : 12)
        font.weight: Theme.refined ? Font.Medium : Font.Normal
        Layout.preferredWidth: 170
        Layout.alignment: Qt.AlignVCenter
        elide: Text.ElideRight
    }

    Text {
        text: root.value
        color: Theme.refined ? Theme.fgMuted : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(12)
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
    }

    TextButton {
        text: root.actionText
        visible: text !== ""
        Layout.alignment: Qt.AlignVCenter
        onClicked: root.actionClicked()
    }
}
