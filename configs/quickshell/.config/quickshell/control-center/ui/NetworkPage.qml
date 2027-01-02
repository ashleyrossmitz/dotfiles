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
            return "NetworkManager unavailable";
        if (!NetworkService.ready)
            return "Loading…";
        return "No wired devices found";
    }

    function wifiEmptyText() {
        if (!NetworkService.available)
            return "NetworkManager unavailable";
        if (!NetworkService.ready)
            return "Loading…";
        if (!NetworkService.hasWifiAdapter)
            return "No Wi-Fi adapter found";
        if (!NetworkService.wifiEnabled)
            return "Wi-Fi is off";
        return "Scanning for networks…";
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
        spacing: Theme.sectionSpacing

        PageHeader {
            title: "Network"
            subtitle: "Wi-Fi, Ethernet and connection status"
        }

        SettingsCard {
            title: "Network status"
            description: "Overall connectivity and wireless adapter"

            ActionRow {
                label: "Connection"
                value: NetworkService.checking ? "Checking…" : NetworkService.connectivityText
                actionText: NetworkService.checking || !NetworkService.canCheckConnectivity
                    ? "" : "Check"
                onActionClicked: NetworkService.checkConnectivity()
            }
            Divider {}
            InfoRow {
                label: "Interface"
                value: NetworkService.primaryDeviceText
            }
            Divider {}
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                spacing: 16

                Text {
                    text: "Wi-Fi"
                    color: Theme.refined ? Theme.fg : Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(Theme.refined ? 13 : 12)
                    font.weight: Theme.refined ? Font.Medium : Font.Normal
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: NetworkService.wifiStateText
                    color: NetworkService.wifiActive ? Theme.accent : Theme.fgSubtle
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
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
            title: "Wired network"
            description: "Ethernet connections"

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
                        label: "Interface"
                        value: wiredDevice.modelData.name
                        actionText: NetworkService.deviceActionText(wiredDevice.modelData)
                        onActionClicked: NetworkService.toggleDevice(wiredDevice.modelData)
                    }
                    Divider {}
                    InfoRow {
                        label: "State"
                        value: NetworkService.deviceStateText(wiredDevice.modelData)
                    }
                    Divider {}
                    InfoRow {
                        label: "Profile"
                        value: NetworkService.wiredProfile(wiredDevice.modelData)
                    }
                    Divider {}
                    InfoRow {
                        label: "Speed"
                        value: NetworkService.wiredSpeed(wiredDevice.modelData)
                    }
                    Divider {}
                    InfoRow {
                        label: "MAC address"
                        value: wiredDevice.modelData.address
                    }
                }
            }

            Text {
                text: root.wiredEmptyText()
                visible: NetworkService.wiredDevices.length === 0
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.rowHeight
                verticalAlignment: Text.AlignVCenter
            }
        }

        SettingsCard {
            title: "Wi-Fi networks"
            description: "Click a network to connect"

            Text {
                text: NetworkService.lastError
                visible: text !== ""
                color: Theme.error
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(11)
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
                font.pixelSize: Theme.fontSize(12)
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
