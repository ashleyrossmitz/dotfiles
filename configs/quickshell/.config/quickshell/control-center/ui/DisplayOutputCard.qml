import QtQuick
import QtQuick.Layouts
import "../theme"
import "../services"

ColumnLayout {
    id: root

    required property var output

    property string expanded: ""
    property int number: 0

    Layout.fillWidth: true
    spacing: Theme.sectionSpacing

    function toggle(section) {
        root.expanded = root.expanded === section ? "" : section;
    }

    function collapse() {
        root.expanded = "";
    }

    SettingsCard {
        title: root.number > 0
            ? "Monitor " + root.number + " · " + root.output.name
            : "Monitor " + root.output.name
        description: "Current settings and mode controls"

        ActionRow {
            label: "Resolution"
            value: root.output.currentResolutionLabel
            actionText: root.expanded === "resolution" ? "Hide" : "Change"
            onActionClicked: root.toggle("resolution")
        }
        ChoiceList {
            visible: root.expanded === "resolution"
            options: root.output.resolutionOptions
            currentValue: root.output.currentResolutionKey
            Layout.topMargin: 4
            Layout.bottomMargin: 6
            onSelected: function(value) {
                DisplayService.setResolution(root.output, value);
                root.collapse();
            }
        }

        Divider {}

        ActionRow {
            label: "Refresh rate"
            value: root.output.currentRefreshLabel
            actionText: root.output.refreshOptions.length > 1
                ? (root.expanded === "refresh" ? "Hide" : "Change") : ""
            onActionClicked: root.toggle("refresh")
        }
        ChoiceList {
            visible: root.expanded === "refresh"
            options: root.output.refreshOptions
            currentValue: root.output.currentModeValue
            Layout.topMargin: 4
            Layout.bottomMargin: 6
            onSelected: function(value) {
                DisplayService.setRefreshRate(root.output, value);
                root.collapse();
            }
        }

        Divider {}

        ActionRow {
            label: "Scale"
            value: root.output.scaleText
            actionText: root.expanded === "scale" ? "Hide" : "Change"
            onActionClicked: root.toggle("scale")
        }
        ChoiceList {
            visible: root.expanded === "scale"
            options: root.output.scaleOptions
            currentValue: root.output.scaleKey
            Layout.topMargin: 4
            Layout.bottomMargin: 6
            onSelected: function(value) {
                DisplayService.setScale(root.output, value);
                root.collapse();
            }
        }

        Divider {}

        ActionRow {
            label: "Orientation"
            value: root.output.transformText
            actionText: root.expanded === "transform" ? "Hide" : "Change"
            onActionClicked: root.toggle("transform")
        }
        ChoiceList {
            visible: root.expanded === "transform"
            options: root.output.transformOptions
            currentValue: root.output.transformKey
            Layout.topMargin: 4
            Layout.bottomMargin: 6
            onSelected: function(value) {
                DisplayService.setTransform(root.output, value);
                root.collapse();
            }
        }

        Divider {}

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.rowHeight
            spacing: 16

            Text {
                text: "VRR"
                color: Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
                Layout.preferredWidth: 170
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
            }

            Text {
                text: root.output.vrrSupported
                    ? (root.output.vrrEnabled ? "enabled" : "disabled")
                    : "not supported"
                color: root.output.vrrEnabled ? Theme.accent : Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                horizontalAlignment: Text.AlignRight
            }

            ToggleSwitch {
                checked: root.output.vrrEnabled
                enabled: root.output.vrrSupported
                Layout.alignment: Qt.AlignVCenter
                onToggled: DisplayService.setVrr(root.output, !root.output.vrrEnabled)
            }
        }

        Divider {}

        InfoRow {
            label: "Logical size"
            value: root.output.logicalSizeText
        }
        Divider {}
        InfoRow {
            label: "Position"
            value: root.output.positionText
        }
        Divider {}
        InfoRow {
            label: "Physical size"
            value: root.output.physicalSizeText
        }
        Divider {}
        InfoRow {
            label: "Model"
            value: root.output.modelText
        }
    }
}
