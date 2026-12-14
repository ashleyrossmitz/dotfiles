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
        spacing: 18

        PageHeader {
            title: "Звук"
            subtitle: "Устройства вывода и ввода, громкость и микрофон"
        }

        SettingsCard {
            title: "Вывод звука"
            description: "Основное устройство и громкость"

            InfoRow { label: "Устройство"; value: AudioService.outputName }
            Divider {}
            VolumeControl {
                label: "Громкость"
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
                    text: "Выключить звук"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: AudioService.outputMuted ? "звук выключен" : "звук включён"
                    color: AudioService.outputMuted ? Theme.accent : Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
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
            title: "Устройства вывода"
            description: "Нажмите на устройство, чтобы сделать его основным"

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
                    text: "Устройства вывода не найдены"
                    color: Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.rowHeight
                    verticalAlignment: Text.AlignVCenter
                    visible: AudioService.outputDevices.length === 0
                }
            }
        }

        SettingsCard {
            title: "Ввод звука"
            description: "Основной микрофон и его громкость"

            InfoRow { label: "Микрофон"; value: AudioService.inputName }
            Divider {}
            VolumeControl {
                label: "Громкость микрофона"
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
                    text: "Выключить микрофон"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: AudioService.inputMuted ? "микрофон выключен" : "микрофон включён"
                    color: AudioService.inputMuted ? Theme.accent : Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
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
            title: "Устройства ввода"
            description: "Нажмите на микрофон, чтобы сделать его основным"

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
                    text: "Устройства ввода не найдены"
                    color: Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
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
