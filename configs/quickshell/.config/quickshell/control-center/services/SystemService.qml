pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string osPrettyName: ""
    property string osName: ""
    property string osVersion: ""
    property string kernel: ""
    property string hostname: ""
    property string cpuModel: ""
    property int memoryTotalKiB: 0
    property double bootTime: 0
    property double uptimeSeconds: 0
    property string niriVersion: ""
    property string sessionType: envOr("XDG_SESSION_TYPE", "unknown")
    property string desktopName: envOr("XDG_CURRENT_DESKTOP", "niri")
    property string waylandDisplay: envOr("WAYLAND_DISPLAY", "-")

    readonly property string memoryTotalText: formatSize(memoryTotalKiB * 1024)
    readonly property string uptimeText: formatUptime(uptimeSeconds)
    readonly property bool ready: osPrettyName !== "" && kernel !== ""

    function envOr(name, fallback) {
        const value = Quickshell.env(name);
        return value !== undefined && value !== null && value !== "" ? String(value) : fallback;
    }

    function parseKeyValue(text) {
        const values = {};
        for (const line of text.split("\n")) {
            const separator = line.indexOf("=");
            if (separator <= 0 || line.startsWith("#"))
                continue;
            const key = line.slice(0, separator).trim();
            let value = line.slice(separator + 1).trim();
            if (value.length >= 2 && value.startsWith("\"") && value.endsWith("\""))
                value = value.slice(1, -1);
            values[key] = value;
        }
        return values;
    }

    function parseCpuModel(text) {
        for (const line of text.split("\n")) {
            if (line.startsWith("model name")) {
                const separator = line.indexOf(":");
                if (separator >= 0)
                    return line.slice(separator + 1).trim();
            }
        }
        return "";
    }

    function parseMemTotal(text) {
        const match = text.match(/^MemTotal:\s+(\d+)\s+kB/m);
        return match ? parseInt(match[1], 10) : 0;
    }

    function parseBootTime(text) {
        const match = text.match(/^btime\s+(\d+)$/m);
        return match ? parseInt(match[1], 10) : 0;
    }

    function formatSize(bytes) {
        if (!bytes || bytes <= 0)
            return "-";
        return (bytes / (1024 * 1024 * 1024)).toFixed(1) + " GiB";
    }

    function formatUptime(seconds) {
        const total = Math.max(0, Math.floor(seconds || 0));
        const days = Math.floor(total / 86400);
        const hours = Math.floor((total % 86400) / 3600);
        const minutes = Math.floor((total % 3600) / 60);
        if (days > 0)
            return days + " d " + hours + " h " + minutes + " min";
        if (hours > 0)
            return hours + " h " + minutes + " min";
        return minutes + " min";
    }

    function refreshUptime() {
        if (bootTime > 0)
            uptimeSeconds = Math.max(0, Date.now() / 1000 - bootTime);
    }

    onBootTimeChanged: refreshUptime()

    FileView {
        id: osReleaseView
        path: "/etc/os-release"
        preload: true
        onLoaded: {
            const values = root.parseKeyValue(osReleaseView.text());
            root.osPrettyName = values.PRETTY_NAME || values.NAME || "Linux";
            root.osName = values.NAME || "";
            root.osVersion = values.VERSION || values.VERSION_ID || values.BUILD_ID || "";
        }
    }

    FileView {
        id: kernelView
        path: "/proc/sys/kernel/osrelease"
        preload: true
        onLoaded: root.kernel = kernelView.text().trim()
    }

    FileView {
        id: hostnameView
        path: "/proc/sys/kernel/hostname"
        preload: true
        onLoaded: root.hostname = hostnameView.text().trim()
    }

    FileView {
        id: cpuInfoView
        path: "/proc/cpuinfo"
        preload: true
        onLoaded: root.cpuModel = root.parseCpuModel(cpuInfoView.text())
    }

    FileView {
        id: memInfoView
        path: "/proc/meminfo"
        preload: true
        onLoaded: root.memoryTotalKiB = root.parseMemTotal(memInfoView.text())
    }

    FileView {
        id: statView
        path: "/proc/stat"
        preload: true
        onLoaded: root.bootTime = root.parseBootTime(statView.text())
    }

    Process {
        id: niriVersionProcess
        command: ["niri", "--version"]
        running: true
        stdout: StdioCollector {
            id: niriStdout
            onStreamFinished: {
                const lines = niriStdout.text.trim().split("\n");
                root.niriVersion = lines.length > 0 ? lines[0] : "";
            }
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.refreshUptime()
    }
}
