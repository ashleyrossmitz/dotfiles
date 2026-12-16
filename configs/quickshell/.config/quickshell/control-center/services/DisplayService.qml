pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var outputs: []
    property bool loading: true
    property bool applying: false
    property bool identifying: false
    property string loadError: ""
    property string actionError: ""
    property bool refreshPending: false
    property var commandQueue: []

    readonly property string lastError: root.actionError !== ""
        ? root.actionError : root.loadError
    readonly property bool ready: root.outputs.length > 0

    Component.onCompleted: root.refresh()

    Timer {
        id: identifyTimer

        interval: 2200
        onTriggered: root.identifying = false
    }

    Process {
        id: outputsProcess
        command: ["niri", "msg", "--json", "outputs"]
        running: false

        stdout: StdioCollector {
            id: outputsStdout
            onStreamFinished: {
                if (outputsStdout.text.trim() !== "")
                    root.parseOutputs(outputsStdout.text);
            }
        }

        stderr: StdioCollector {
            id: outputsStderr
        }

        onExited: function(exitCode) {
            if (exitCode !== 0) {
                const message = root.cleanError(outputsStderr.text);
                root.loading = false;
                root.loadError = message !== ""
                    ? "Не удалось получить данные niri: " + message
                    : "Не удалось получить данные niri";
            }
            if (root.refreshPending) {
                root.refreshPending = false;
                root.refresh();
            }
        }
    }

    Process {
        id: applyProcess
        command: []
        running: false

        stderr: StdioCollector {
            id: applyStderr
        }

        onExited: function(exitCode) {
            if (exitCode !== 0) {
                const message = root.cleanError(applyStderr.text);
                root.actionError = message !== ""
                    ? "niri отклонил настройку: " + message
                    : "Не удалось применить настройку";
                root.commandQueue = [];
                root.applying = false;
                root.refresh();
                return;
            }

            if (root.commandQueue.length > 0) {
                root.runNextCommand();
                return;
            }

            root.applying = false;
            root.refresh();
        }
    }

    function refresh() {
        if (outputsProcess.running) {
            root.refreshPending = true;
            return;
        }
        outputsProcess.running = true;
    }

    function identify() {
        root.identifying = true;
        identifyTimer.restart();
    }

    function parseOutputs(text) {
        let data;
        try {
            data = JSON.parse(text);
        } catch (error) {
            root.loading = false;
            root.loadError = "Не удалось разобрать ответ niri";
            return;
        }

        const parsed = [];
        for (const name in data) {
            const source = data[name];
            const modes = [];
            let current = null;

            for (let index = 0; index < source.modes.length; index++) {
                const rawMode = source.modes[index];
                const mode = {
                    width: rawMode.width,
                    height: rawMode.height,
                    refreshRate: rawMode.refresh_rate,
                    preferred: rawMode.is_preferred === true,
                    value: rawMode.width + "x" + rawMode.height + "@"
                        + (rawMode.refresh_rate / 1000).toFixed(3)
                };
                mode.label = mode.width + " × " + mode.height + " · "
                    + root.formatRefresh(mode.refreshRate);
                modes.push(mode);
                if (index === source.current_mode)
                    current = mode;
            }

            const currentKey = current ? current.width + "x" + current.height : "";
            const logical = source.logical || {};
            const groups = {};
            for (const mode of modes) {
                const key = mode.width + "x" + mode.height;
                if (!groups[key]) {
                    groups[key] = {
                        key: key,
                        width: mode.width,
                        height: mode.height,
                        label: mode.width + " × " + mode.height,
                        modes: [],
                        preferred: false
                    };
                }
                groups[key].modes.push(mode);
                if (mode.preferred)
                    groups[key].preferred = true;
            }

            const resolutions = [];
            for (const key in groups) {
                const group = groups[key];
                group.current = key === currentKey;
                group.modes.sort(function(a, b) {
                    if (a.preferred !== b.preferred)
                        return a.preferred ? -1 : 1;
                    return b.refreshRate - a.refreshRate;
                });
                resolutions.push(group);
            }

            resolutions.sort(function(a, b) {
                if (a.current !== b.current)
                    return a.current ? -1 : 1;
                const area = b.width * b.height - a.width * a.height;
                return area !== 0 ? area : b.width - a.width;
            });

            let currentGroup = null;
            for (const group of resolutions) {
                if (group.current) {
                    currentGroup = group;
                    break;
                }
            }

            const resolutionOptions = [];
            for (const group of resolutions) {
                resolutionOptions.push({
                    label: group.label,
                    value: group.key,
                    hint: group.preferred ? "рекомендуется" : ""
                });
            }

            const refreshOptions = [];
            if (current) {
                refreshOptions.push({
                    label: root.formatRefresh(current.refreshRate),
                    value: current.value,
                    hint: current.preferred ? "рекомендуется" : ""
                });
                for (const mode of currentGroup.modes) {
                    if (mode.value === current.value)
                        continue;
                    refreshOptions.push({
                        label: root.formatRefresh(mode.refreshRate),
                        value: mode.value,
                        hint: mode.preferred ? "рекомендуется" : ""
                    });
                }
            }

            const scale = Number(logical.scale || 1);
            const scales = [1, 1.25, 1.5, 1.75, 2];
            let scaleKnown = false;
            for (const preset of scales) {
                if (Math.abs(preset - scale) < 0.001) {
                    scaleKnown = true;
                    break;
                }
            }
            if (!scaleKnown)
                scales.push(scale);
            scales.sort(function(a, b) {
                return a - b;
            });

            const scaleOptions = [];
            for (const value of scales) {
                scaleOptions.push({
                    label: root.formatScale(value),
                    value: String(value)
                });
            }

            const transformKey = root.normalizeTransform(logical.transform || "normal");
            const physicalSize = source.physical_size;

            parsed.push({
                name: name,
                modelText: root.modelText(source),
                physicalSizeText: physicalSize && physicalSize.length >= 2
                    ? physicalSize[0] + " × " + physicalSize[1] + " мм" : "—",
                x: logical.x !== undefined ? logical.x : 0,
                y: logical.y !== undefined ? logical.y : 0,
                width: logical.width !== undefined ? logical.width : 0,
                height: logical.height !== undefined ? logical.height : 0,
                positionText: logical.x !== undefined ? logical.x + ", " + logical.y : "—",
                logicalSizeText: logical.width !== undefined
                    ? logical.width + " × " + logical.height : "—",
                resolutions: resolutions,
                currentModeValue: current ? current.value : "",
                currentResolutionKey: currentKey,
                currentResolutionLabel: currentGroup ? currentGroup.label : "—",
                currentRefreshLabel: current ? root.formatRefresh(current.refreshRate) : "—",
                resolutionOptions: resolutionOptions,
                refreshOptions: refreshOptions,
                scale: scale,
                scaleKey: String(scale),
                scaleText: root.formatScale(scale),
                scaleOptions: scaleOptions,
                transformKey: transformKey,
                transformText: root.transformLabel(transformKey),
                transformOptions: root.transformOptions(),
                vrrSupported: source.vrr_supported === true,
                vrrEnabled: source.vrr_enabled === true
            });
        }

        parsed.sort(function(a, b) {
            return a.name.localeCompare(b.name);
        });

        root.outputs = parsed;
        root.loading = false;
        root.loadError = "";
    }

    function setResolution(output, key) {
        if (!output)
            return;
        let group = null;
        for (const candidate of output.resolutions || []) {
            if (candidate.key === key) {
                group = candidate;
                break;
            }
        }
        if (!group)
            return;

        let selected = null;
        for (const mode of group.modes) {
            if (mode.value === output.currentModeValue) {
                selected = mode;
                break;
            }
        }
        if (!selected && group.modes.length > 0)
            selected = group.modes[0];
        if (selected)
            root.setMode(output, selected.value);
    }

    function setRefreshRate(output, mode) {
        root.setMode(output, mode);
    }

    function setMode(output, mode) {
        if (!output || mode === "" || mode === output.currentModeValue)
            return;
        root.runOutputAction(output, ["mode", mode]);
    }

    function setScale(output, value) {
        const scale = Number(value);
        if (!output || !isFinite(scale) || scale <= 0 || Math.abs(scale - output.scale) < 0.001)
            return;
        root.runOutputAction(output, ["scale", String(scale)]);
    }

    function setTransform(output, value) {
        if (!output || value === output.transformKey)
            return;
        root.runOutputAction(output, ["transform", value]);
    }

    function setVrr(output, enabled) {
        if (!output || !output.vrrSupported || enabled === output.vrrEnabled)
            return;
        root.runOutputAction(output, ["vrr", enabled ? "on" : "off"]);
    }

    function applyPositions(entries) {
        if (root.applying)
            return;

        const commands = [];
        for (const entry of entries) {
            const output = root.outputByName(entry.name);
            if (!output)
                continue;
            if (output.x === entry.x && output.y === entry.y)
                continue;
            commands.push(["niri", "msg", "output", entry.name,
                "position", "set", String(entry.x), String(entry.y)]);
        }

        if (commands.length === 0)
            return;

        root.actionError = "";
        root.commandQueue = commands;
        root.applying = true;
        root.runNextCommand();
    }

    function runOutputAction(output, args) {
        if (!output || root.applying)
            return;
        root.actionError = "";
        root.commandQueue = [["niri", "msg", "output", output.name].concat(args)];
        root.applying = true;
        root.runNextCommand();
    }

    function runNextCommand() {
        if (root.commandQueue.length === 0) {
            root.applying = false;
            root.refresh();
            return;
        }

        const command = root.commandQueue[0];
        root.commandQueue = root.commandQueue.slice(1);
        applyProcess.command = command;
        applyProcess.running = true;
    }

    function outputByName(name) {
        for (const output of root.outputs) {
            if (output.name === name)
                return output;
        }
        return null;
    }

    function cleanError(text) {
        return text.trim().replace(/^error:\s*/, "");
    }

    function formatRefresh(rate) {
        return (rate / 1000).toFixed(3).replace(/\.?0+$/, "") + " Гц";
    }

    function formatScale(scale) {
        return Math.round(scale * 100) + " %";
    }

    function normalizeTransform(value) {
        switch (value) {
        case "Normal":
            return "normal";
        case "Flipped":
            return "flipped";
        case "Flipped90":
            return "flipped-90";
        case "Flipped180":
            return "flipped-180";
        case "Flipped270":
            return "flipped-270";
        default:
            return String(value).toLowerCase();
        }
    }

    function transformLabel(value) {
        switch (value) {
        case "normal":
            return "Обычная";
        case "90":
            return "Поворот 90°";
        case "180":
            return "Поворот 180°";
        case "270":
            return "Поворот 270°";
        case "flipped":
            return "Отражение";
        case "flipped-90":
            return "Отражение + 90°";
        case "flipped-180":
            return "Отражение + 180°";
        case "flipped-270":
            return "Отражение + 270°";
        default:
            return value;
        }
    }

    function transformOptions() {
        return [
            { label: "Обычная", value: "normal" },
            { label: "Поворот 90°", value: "90" },
            { label: "Поворот 180°", value: "180" },
            { label: "Поворот 270°", value: "270" },
            { label: "Отражение", value: "flipped" },
            { label: "Отражение + 90°", value: "flipped-90" },
            { label: "Отражение + 180°", value: "flipped-180" },
            { label: "Отражение + 270°", value: "flipped-270" }
        ];
    }

    function modelText(source) {
        const make = source.make && source.make !== "Unknown" ? source.make : "";
        const model = source.model && source.model !== "Unknown" ? source.model : "";
        const text = (make + " " + model).trim();
        return text !== "" ? text : "—";
    }
}
