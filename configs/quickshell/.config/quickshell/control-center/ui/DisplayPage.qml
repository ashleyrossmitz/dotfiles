import QtQuick
import QtQuick.Layouts
import "../theme"
import "../services"

Flickable {
    id: root

    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + Theme.pagePadding * 2
    boundsBehavior: Flickable.StopAtBounds

    function emptyText() {
        if (DisplayService.loading)
            return "Загрузка…";
        if (!DisplayService.ready)
            return "Мониторы не найдены";
        return "";
    }

    Component.onCompleted: DisplayService.refresh()

    ColumnLayout {
        id: content

        x: Theme.pagePadding
        y: Theme.pagePadding
        width: root.width - Theme.pagePadding * 2
        spacing: 18

        PageHeader {
            title: "Дисплей"
            subtitle: "Мониторы, режимы, масштаб и ориентация"
        }

        Text {
            text: DisplayService.lastError
            visible: text !== ""
            color: Theme.error
            font.family: Theme.fontFamily
            font.pixelSize: 11
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: DisplayService.outputs

            delegate: DisplayOutputCard {
                required property var modelData

                Layout.fillWidth: true
                output: modelData
            }
        }

        Text {
            text: root.emptyText()
            visible: DisplayService.outputs.length === 0
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: 12
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.rowHeight
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            text: "Изменения применяются сразу и действуют до перезапуска niri или перезагрузки конфигурации."
            visible: DisplayService.ready
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: 10
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }

        Item {
            Layout.fillHeight: true
            implicitHeight: 1
        }
    }
}
