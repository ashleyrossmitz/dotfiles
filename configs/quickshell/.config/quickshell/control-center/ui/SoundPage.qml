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

    ColumnLayout {
        id: content

        x: Theme.pagePadding
        y: Theme.pagePadding
        width: root.width - Theme.pagePadding * 2
        spacing: Theme.sectionSpacing

        PageHeader {
            title: "Sound"
            subtitle: "Output and input devices, volume and microphone"
        }

        SettingsCard {
            title: "Audio output"
            description: "Primary device and volume"

            InfoRow { label: "Device"; value: AudioService.outputName }
            Divider {}
            VolumeControl {
                label: "Volume"
                value: AudioService.outputVolume
                muted: AudioService.outputMuted
                onMoved: function(percent) { AudioService.setOutputVolume(percent) }
            }
            Divider {}
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                spacing: 16

                Text {
                    text: "Mute audio"
                    color: Theme.refined ? Theme.fg : Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(Theme.refined ? 13 : 12)
                    font.weight: Theme.refined ? Font.Medium : Font.Normal
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: AudioService.outputMuted ? "audio muted" : "audio on"
                    color: AudioService.outputMuted ? Theme.accent : Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                    Layout.alignment: Qt.AlignVCenter
                }

                ToggleSwitch {
                    checked: AudioService.outputMuted
                    Layout.alignment: Qt.AlignVCenter
                    onToggled: AudioService.toggleOutputMute()
                }
            }
        }

        SettingsCard {
            title: "Output devices"
            description: "Click a device to make it the default"

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: AudioService.outputDevices

                    delegate: DeviceRow {
                        required property var modelData

                        title: modelData.title
                        active: modelData.active
                        onClicked: AudioService.setDefaultOutput(modelData.id)
                    }
                }

                Text {
                    text: "No output devices found"
                    color: Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(12)
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.rowHeight
                    verticalAlignment: Text.AlignVCenter
                    visible: AudioService.outputDevices.length === 0
                }
            }
        }

        SettingsCard {
            title: "Audio input"
            description: "Primary microphone and volume"

            InfoRow { label: "Microphone"; value: AudioService.inputName }
            Divider {}
            VolumeControl {
                label: "Microphone volume"
                value: AudioService.inputVolume
                muted: AudioService.inputMuted
                onMoved: function(percent) { AudioService.setInputVolume(percent) }
            }
            Divider {}
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                spacing: 16

                Text {
                    text: "Mute microphone"
                    color: Theme.refined ? Theme.fg : Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(Theme.refined ? 13 : 12)
                    font.weight: Theme.refined ? Font.Medium : Font.Normal
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: AudioService.inputMuted ? "microphone muted" : "microphone on"
                    color: AudioService.inputMuted ? Theme.accent : Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                    Layout.alignment: Qt.AlignVCenter
                }

                ToggleSwitch {
                    checked: AudioService.inputMuted
                    Layout.alignment: Qt.AlignVCenter
                    onToggled: AudioService.toggleInputMute()
                }
            }
        }

        SettingsCard {
            title: "Input devices"
            description: "Click a microphone to make it the default"

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: AudioService.inputDevices

                    delegate: DeviceRow {
                        required property var modelData

                        title: modelData.title
                        active: modelData.active
                        onClicked: AudioService.setDefaultInput(modelData.id)
                    }
                }

                Text {
                    text: "No input devices found"
                    color: Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(12)
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.rowHeight
                    verticalAlignment: Text.AlignVCenter
                    visible: AudioService.inputDevices.length === 0
                }
            }
        }

        Item {
            Layout.fillHeight: true
            implicitHeight: 1
        }
    }
}
