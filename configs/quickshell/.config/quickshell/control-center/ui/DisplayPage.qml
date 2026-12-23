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
            return "Loading…";
        if (!DisplayService.ready)
            return "No monitors found";
        return "";
    }

    Component.onCompleted: DisplayService.refresh()

    ColumnLayout {
        id: content

        x: Theme.pagePadding
        y: Theme.pagePadding
        width: root.width - Theme.pagePadding * 2
        spacing: Theme.sectionSpacing

        PageHeader {
            title: "Display"
            subtitle: "Layout, modes, scale and orientation"
        }

        Text {
            text: DisplayService.lastError
            visible: text !== ""
            color: Theme.error
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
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
            font.pixelSize: Theme.fontSize(12)
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.rowHeight
            verticalAlignment: Text.AlignVCenter
        }

        Text {
            text: "Monitor settings apply immediately; the position applies with Apply. Changes last until niri restarts or the configuration reloads."
            visible: DisplayService.ready
            color: Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(10)
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
        }

        Item {
            Layout.fillHeight: true
            implicitHeight: 1
        }
    }
}
