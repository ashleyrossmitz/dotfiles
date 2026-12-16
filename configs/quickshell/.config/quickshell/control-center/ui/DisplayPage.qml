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

    property string selectedName: ""

    readonly property string effectiveSelectedName: {
        for (const output of DisplayService.outputs) {
            if (output.name === root.selectedName)
                return output.name;
        }
        return DisplayService.outputs.length > 0 ? DisplayService.outputs[0].name : "";
    }

    readonly property var selectedOutput: {
        for (const output of DisplayService.outputs) {
            if (output.name === root.effectiveSelectedName)
                return output;
        }
        return null;
    }

    readonly property int selectedNumber: {
        for (let index = 0; index < DisplayService.outputs.length; index++) {
            if (DisplayService.outputs[index].name === root.effectiveSelectedName)
                return index + 1;
        }
        return 0;
    }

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
            subtitle: "Расположение, режимы, масштаб и ориентация"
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

        DisplayLayoutCard {
            visible: DisplayService.outputs.length > 0
            outputs: DisplayService.outputs
            selectedName: root.effectiveSelectedName
            onOutputSelected: function(name) {
                root.selectedName = name;
            }
        }

        Repeater {
            model: root.selectedOutput ? [root.selectedOutput] : []

            delegate: DisplayOutputCard {
                required property var modelData

                Layout.fillWidth: true
                output: modelData
                number: root.selectedNumber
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
            text: "Параметры монитора применяются сразу, положение — по кнопке «Применить». Настройки действуют до перезапуска niri или перезагрузки конфигурации."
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
