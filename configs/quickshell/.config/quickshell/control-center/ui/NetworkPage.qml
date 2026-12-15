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

    property var passwordNetwork: null

    function requestNetwork(network) {
        if (!network)
            return;
        NetworkService.clearError();
        if (network.connected) {
            NetworkService.disconnectNetwork(network);
            return;
        }
        if (network.stateChanging || !NetworkService.supportsManualConnect(network))
            return;
        if (!network.known && NetworkService.supportsPassword(network)) {
            root.promptFor(network);
            return;
        }
        NetworkService.connectNetwork(network);
    }

    function promptFor(network) {
        if (network)
            root.passwordNetwork = network;
    }

    function submitPassword(password) {
        const network = root.passwordNetwork;
        root.passwordNetwork = null;
        if (network)
            NetworkService.connectWithPassword(network, password);
    }

    function wiredEmptyText() {
        if (!NetworkService.available)
            return "NetworkManager недоступен";
        if (!NetworkService.ready)
            return "Загрузка…";
        return "Проводные устройства не найдены";
    }

    function wifiEmptyText() {
        if (!NetworkService.available)
            return "NetworkManager недоступен";
        if (!NetworkService.ready)
            return "Загрузка…";
        if (!NetworkService.hasWifiAdapter)
            return "Wi-Fi-адаптер не найден";
        if (!NetworkService.wifiEnabled)
            return "Wi-Fi выключен";
        return "Поиск сетей…";
    }

    Component.onCompleted: {
        NetworkService.clearError();
        NetworkService.scanRequested = true;
    }

    Component.onDestruction: {
        NetworkService.scanRequested = false;
        root.passwordNetwork = null;
    }

    Connections {
        target: NetworkService

        function onSecretsRequired(network) {
            root.promptFor(network);
        }
    }

    ColumnLayout {
        id: content

        x: Theme.pagePadding
        y: Theme.pagePadding
        width: root.width - Theme.pagePadding * 2
        spacing: 18

        PageHeader {
            title: "Сеть"
            subtitle: "Wi-Fi, Ethernet и состояние подключения"
        }

        SettingsCard {
            title: "Состояние сети"
            description: "Общее подключение и беспроводной адаптер"

            ActionRow {
                label: "Подключение"
                value: NetworkService.checking ? "Проверка…" : NetworkService.connectivityText
                actionText: NetworkService.checking || !NetworkService.canCheckConnectivity
                    ? "" : "Проверить"
                onActionClicked: NetworkService.checkConnectivity()
            }
            Divider {}
            InfoRow {
                label: "Интерфейс"
                value: NetworkService.primaryDeviceText
            }
            Divider {}
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                spacing: 16

                Text {
                    text: "Wi-Fi"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: NetworkService.wifiStateText
                    color: NetworkService.wifiActive ? Theme.accent : Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    Layout.alignment: Qt.AlignVCenter
                }

                ToggleSwitch {
                    checked: NetworkService.wifiActive
                    enabled: NetworkService.wifiSwitchEnabled
                    Layout.alignment: Qt.AlignVCenter
                    onToggled: NetworkService.setWifiEnabled(!NetworkService.wifiEnabled)
                }
            }
        }

        SettingsCard {
            title: "Проводная сеть"
            description: "Ethernet-подключения"

            Repeater {
                model: NetworkService.wiredDevices

                delegate: ColumnLayout {
                    id: wiredDevice

                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    spacing: 0

                    Divider {
                        visible: wiredDevice.index > 0
                        Layout.topMargin: 8
                        Layout.bottomMargin: 8
                    }

                    ActionRow {
                        label: "Интерфейс"
                        value: wiredDevice.modelData.name
                        actionText: NetworkService.deviceActionText(wiredDevice.modelData)
                        onActionClicked: NetworkService.toggleDevice(wiredDevice.modelData)
                    }
                    Divider {}
                    InfoRow {
                        label: "Состояние"
                        value: NetworkService.deviceStateText(wiredDevice.modelData)
                    }
                    Divider {}
                    InfoRow {
                        label: "Профиль"
                        value: NetworkService.wiredProfile(wiredDevice.modelData)
                    }
                    Divider {}
                    InfoRow {
                        label: "Скорость"
                        value: NetworkService.wiredSpeed(wiredDevice.modelData)
                    }
                    Divider {}
                    InfoRow {
                        label: "MAC-адрес"
                        value: wiredDevice.modelData.address
                    }
                }
            }

            Text {
                text: root.wiredEmptyText()
                visible: NetworkService.wiredDevices.length === 0
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                verticalAlignment: Text.AlignVCenter
            }
        }

        SettingsCard {
            title: "Wi-Fi-сети"
            description: "Нажмите на сеть, чтобы подключиться"

            Text {
                text: NetworkService.lastError
                visible: text !== ""
                color: Theme.error
                font.family: Theme.fontFamily
                font.pixelSize: 11
                Layout.fillWidth: true
                Layout.bottomMargin: 8
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: NetworkService.wifiNetworks

                delegate: ColumnLayout {
                    id: wifiNetwork

                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    spacing: 0

                    Divider { visible: wifiNetwork.index > 0 }

                    NetworkRow {
                        network: wifiNetwork.modelData
                        onActivated: root.requestNetwork(wifiNetwork.modelData)
                    }

                    PasswordPrompt {
                        visible: root.passwordNetwork === wifiNetwork.modelData
                        networkName: wifiNetwork.modelData.name
                        Layout.topMargin: 8
                        Layout.bottomMargin: 8
                        onSubmitted: function(password) { root.submitPassword(password) }
                        onCancelled: root.passwordNetwork = null
                    }
                }
            }

            Text {
                text: root.wifiEmptyText()
                visible: NetworkService.wifiNetworks.length === 0
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: 12
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                verticalAlignment: Text.AlignVCenter
            }
        }

        Item {
            Layout.fillHeight: true
            implicitHeight: 1
        }
    }
}
