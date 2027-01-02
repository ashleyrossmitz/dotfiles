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
    implicitHeight: Math.min(contentHeight, Theme.pillControls ? 280 : 260)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    model: root.options
    spacing: Theme.refined ? 2 : (Theme.pillControls ? 4 : 2)

    delegate: Rectangle {
        id: option

        required property var modelData

        readonly property bool current: String(option.modelData.value) === root.currentValue

        width: ListView.view.width
        height: Math.max(32, Theme.rowHeight - (Theme.refined ? 12 : 10))
        radius: Theme.radiusSmall
        color: optionMouse.containsMouse ? Theme.hover
            : option.current ? Theme.accentSoft : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animationDuration }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 12

            Text {
                text: option.modelData.label
                color: option.current ? Theme.accent : Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
                font.weight: option.current && Theme.refined ? Font.Medium : Font.Normal
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
            }

            Text {
                text: option.modelData.hint || ""
                visible: text !== ""
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(Theme.refined ? 11 : 10)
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
