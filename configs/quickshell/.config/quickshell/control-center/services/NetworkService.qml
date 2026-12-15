pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property bool available: Networking.backend === NetworkBackendType.NetworkManager
    readonly property bool ready: root.available
        && (Networking.connectivity !== NetworkConnectivity.Unknown
            || Networking.devices.values.length > 0)

    readonly property int connectivity: Networking.connectivity
    readonly property bool canCheckConnectivity: Networking.canCheckConnectivity
        && Networking.connectivityCheckEnabled
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled

    property bool checking: false

    Timer {
        id: connectivityTimer
        interval: 2000
        onTriggered: root.checking = false
    }

    onConnectivityChanged: root.checking = false

    readonly property var devices: Networking.devices.values
    readonly property var wiredDevices: root.collectDevices(DeviceType.Wired)
    readonly property var wifiDevice: root.findDevice(DeviceType.Wifi)
    readonly property bool hasWifiAdapter: root.wifiDevice !== null
    readonly property var wifiNetworks: root.collectWifiNetworks()

    readonly property bool wifiSwitchEnabled: root.ready && root.hasWifiAdapter
        && root.wifiHardwareEnabled
    readonly property bool wifiActive: root.hasWifiAdapter && root.wifiEnabled

    readonly property string connectivityText: {
        if (!root.available)
            return "NetworkManager недоступен";
        if (!root.ready)
            return "Загрузка…";
        switch (root.connectivity) {
        case NetworkConnectivity.Full:
            return "Интернет доступен";
        case NetworkConnectivity.Limited:
            return "Ограниченный доступ";
        case NetworkConnectivity.Portal:
            return "Требуется авторизация";
        case NetworkConnectivity.None:
            return "Нет подключения";
        default:
            return "Проверка подключения…";
        }
    }

    readonly property string primaryDeviceText: {
        if (!root.ready)
            return "-";
        const device = root.connectedDevice();
        if (!device)
            return "нет подключения";
        if (device.type === DeviceType.Wifi) {
            const network = root.connectedNetwork(device);
            return (network && network.name !== "" ? network.name : device.name) + " · Wi-Fi";
        }
        return device.name + " · Ethernet";
    }

    readonly property string wifiStateText: {
        if (!root.available)
            return "NetworkManager недоступен";
        if (!root.ready)
            return "Загрузка…";
        if (!root.hasWifiAdapter)
            return "нет адаптера";
        if (!root.wifiHardwareEnabled)
            return "аппаратно отключён";
        return root.wifiEnabled ? "включён" : "выключен";
    }

    property bool scanRequested: false
    property var watchedNetwork: null
    property string lastError: ""

    signal secretsRequired(var network)

    // The NetworkManager backend is created on first access to Networking.
    // Call this once when the shell starts so the Network page opens ready.
    function warmUp() {
        return root.devices.length >= 0;
    }

    Connections {
        target: root.watchedNetwork

        function onConnectionFailed(reason) {
            const network = root.watchedNetwork;
            if (!network)
                return;
            root.lastError = root.failureText(reason, network);
            if (root.shouldPromptForSecrets(reason, network))
                root.secretsRequired(network);
        }

        function onConnectedChanged() {
            if (root.watchedNetwork && root.watchedNetwork.connected)
                root.clearError();
        }
    }

    onWifiDeviceChanged: root.applyScanner()
    onScanRequestedChanged: root.applyScanner()

    function findDevice(type) {
        for (const device of root.devices) {
            if (device.type === type)
                return device;
        }
        return null;
    }

    function collectDevices(type) {
        const result = [];
        for (const device of root.devices) {
            if (device.type === type)
                result.push(device);
        }
        return result;
    }

    function connectedDevice() {
        let wifiDevice = null;
        for (const device of root.devices) {
            if (!device.connected)
                continue;
            if (device.type === DeviceType.Wired)
                return device;
            if (device.type === DeviceType.Wifi && !wifiDevice)
                wifiDevice = device;
        }
        return wifiDevice;
    }

    function connectedNetwork(device) {
        if (!device)
            return null;
        for (const network of device.networks.values) {
            if (network.connected)
                return network;
        }
        return null;
    }

    function collectWifiNetworks() {
        const device = root.wifiDevice;
        if (!device)
            return [];
        const networks = [];
        for (const network of device.networks.values)
            networks.push(network);
        networks.sort(function(a, b) {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
        return networks;
    }

    function applyScanner() {
        if (root.wifiDevice)
            root.wifiDevice.scannerEnabled = root.scanRequested;
    }

    function setWifiEnabled(enabled) {
        if (!root.wifiSwitchEnabled)
            return;
        Networking.wifiEnabled = enabled;
    }

    function checkConnectivity() {
        if (!root.canCheckConnectivity || root.checking)
            return;
        root.checking = true;
        Networking.checkConnectivity();
        connectivityTimer.restart();
    }

    function connectNetwork(network) {
        if (!network || network.connected || network.stateChanging)
            return;
        root.clearError();
        root.watchedNetwork = network;
        network.connect();
    }

    function connectWithPassword(network, password) {
        if (!network || password.length === 0)
            return;
        root.clearError();
        root.watchedNetwork = network;
        network.connectWithPsk(password);
    }

    function disconnectNetwork(network) {
        if (network && network.connected)
            network.disconnect();
    }

    function toggleDevice(device) {
        if (!device || !device.network)
            return;
        if (device.network.connected)
            device.network.disconnect();
        else if (device.hasLink !== false)
            device.network.connect();
    }

    function clearError() {
        root.lastError = "";
    }

    function deviceStateText(device) {
        if (!device)
            return "-";
        if (device.hasLink === false)
            return "нет кабеля";
        switch (device.state) {
        case ConnectionState.Connected:
            return "подключено";
        case ConnectionState.Connecting:
            return "подключение…";
        case ConnectionState.Disconnecting:
            return "отключение…";
        case ConnectionState.Disconnected:
            return "отключено";
        default:
            return "неизвестно";
        }
    }

    function deviceActionText(device) {
        if (!device || !device.network)
            return "";
        if (device.connected)
            return "Отключиться";
        if (device.hasLink === false)
            return "";
        return "Подключиться";
    }

    function wiredProfile(device) {
        const network = device ? device.network : null;
        if (!network || network.nmSettings.length === 0)
            return "-";
        return network.nmSettings[0].id;
    }

    function wiredSpeed(device) {
        if (!device || !device.hasLink || !device.linkSpeed)
            return "-";
        if (device.linkSpeed >= 1000) {
            const gbps = device.linkSpeed / 1000;
            return (Number.isInteger(gbps) ? gbps : gbps.toFixed(1)) + " Гбит/с";
        }
        return device.linkSpeed + " Мбит/с";
    }

    function supportsPassword(network) {
        if (!network)
            return false;
        switch (network.security) {
        case WifiSecurityType.WpaPsk:
        case WifiSecurityType.Wpa2Psk:
        case WifiSecurityType.Sae:
            return true;
        default:
            return false;
        }
    }

    function supportsManualConnect(network) {
        if (!network)
            return false;
        if (network.connected || network.known)
            return true;
        switch (network.security) {
        case WifiSecurityType.Open:
        case WifiSecurityType.Owe:
        case WifiSecurityType.WpaPsk:
        case WifiSecurityType.Wpa2Psk:
        case WifiSecurityType.Sae:
            return true;
        default:
            return false;
        }
    }

    function shouldPromptForSecrets(reason, network) {
        if (!root.supportsPassword(network))
            return false;
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
        case ConnectionFailReason.WifiClientDisconnected:
            return true;
        default:
            return false;
        }
    }

    function wifiSecurityText(network) {
        if (!network)
            return "";
        switch (network.security) {
        case WifiSecurityType.Open:
            return "открытая";
        case WifiSecurityType.Owe:
            return "OWE";
        case WifiSecurityType.WpaPsk:
            return "WPA";
        case WifiSecurityType.Wpa2Psk:
            return "WPA2";
        case WifiSecurityType.Sae:
            return "WPA3";
        case WifiSecurityType.WpaEap:
            return "WPA Enterprise";
        case WifiSecurityType.Wpa2Eap:
            return "WPA2 Enterprise";
        case WifiSecurityType.Wpa3SuiteB192:
            return "WPA3 Enterprise";
        case WifiSecurityType.StaticWep:
        case WifiSecurityType.DynamicWep:
            return "WEP";
        case WifiSecurityType.Leap:
            return "LEAP";
        default:
            return "неизвестно";
        }
    }

    function wifiSubtitle(network) {
        if (!network)
            return "";
        const signal = Math.max(0, Math.min(100, Math.round(network.signalStrength * 100)));
        return root.wifiSecurityText(network) + " · " + signal + " %";
    }

    function wifiStatusText(network) {
        if (!network)
            return "";
        if (network.stateChanging)
            return network.connected ? "отключение…" : "подключение…";
        if (network.connected)
            return "подключено";
        if (network.known)
            return "сохранено";
        if (!root.supportsManualConnect(network))
            return "нужен профиль";
        return "";
    }

    function wifiActionText(network) {
        if (!network || !root.supportsManualConnect(network))
            return "";
        if (network.stateChanging)
            return "…";
        return network.connected ? "Отключиться" : "Подключиться";
    }

    function failureText(reason, network) {
        const name = network && network.name !== "" ? "«" + network.name + "»: " : "";
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
            return name + "требуется пароль или настройка профиля";
        case ConnectionFailReason.WifiAuthTimeout:
            return name + "превышено время ожидания";
        case ConnectionFailReason.WifiNetworkLost:
            return name + "сеть не найдена";
        case ConnectionFailReason.WifiClientDisconnected:
        case ConnectionFailReason.WifiClientFailed:
            return name + "не удалось подключиться";
        default:
            return name + "неизвестная ошибка подключения";
        }
    }
}
