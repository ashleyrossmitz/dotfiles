import QtQuick
import QtQuick.Layouts
import "../theme"

ListView {
    id: root

    property var options: []
    property string currentValue: ""

    signal selected(string value)

    Layout.fillWidth: true
    Layout.preferredHeight: implicitHeight
    implicitHeight: Math.min(contentHeight, 260)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    model: root.options
    spacing: 2

    delegate: Rectangle {
        id: option

        required property var modelData

        readonly property bool current: String(option.modelData.value) === root.currentValue

        width: ListView.view.width
        height: 34
        radius: Theme.radiusSmall
        color: optionMouse.containsMouse ? Theme.hover
            : option.current ? Theme.accentSoft : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 12

            Text {
                text: option.modelData.label
                color: option.current ? Theme.accent : Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
            }

            Text {
                text: option.modelData.hint || ""
                visible: text !== ""
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 10
                Layout.alignment: Qt.AlignVCenter
            }
        }

        MouseArea {
            id: optionMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.selected(String(option.modelData.value))
        }
    }
}
