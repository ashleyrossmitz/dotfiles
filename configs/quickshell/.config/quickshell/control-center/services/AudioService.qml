pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property bool ready: Pipewire.ready
    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property var defaultSource: Pipewire.defaultAudioSource

    readonly property string outputName: root.describe(root.defaultSink, "Нет устройства вывода")
    readonly property string inputName: root.describe(root.defaultSource, "Нет устройства ввода")

    readonly property int outputVolume: root.defaultSink && root.defaultSink.audio
        ? Math.round(root.defaultSink.audio.volume * 100) : 0
    readonly property int inputVolume: root.defaultSource && root.defaultSource.audio
        ? Math.round(root.defaultSource.audio.volume * 100) : 0
    readonly property bool outputMuted: root.defaultSink && root.defaultSink.audio
        ? root.defaultSink.audio.muted : false
    readonly property bool inputMuted: root.defaultSource && root.defaultSource.audio
        ? root.defaultSource.audio.muted : false

    readonly property var outputDevices: root.collectDevices(true)
    readonly property var inputDevices: root.collectDevices(false)

    // Volumes and mute states only exist on bound nodes.
    PwObjectTracker {
        objects: [root.defaultSink, root.defaultSource]
    }

    function describe(node, fallback) {
        if (!node)
            return fallback;
        if (node.description)
            return node.description;
        if (node.nickname)
            return node.nickname;
        if (node.name)
            return node.name;
        return fallback;
    }

    function collectDevices(sink) {
        const devices = [];
        const selected = sink ? root.defaultSink : root.defaultSource;
        for (const node of Pipewire.nodes.values) {
            if (!node.audio || node.isStream || node.isSink !== sink)
                continue;
            devices.push({
                id: node.id,
                title: root.describe(node, "Устройство"),
                active: node === selected
            });
        }
        return devices;
    }

    function nodeById(id) {
        for (const node of Pipewire.nodes.values) {
            if (node.id === id)
                return node;
        }
        return null;
    }

    function setDefaultOutput(id) {
        const node = root.nodeById(id);
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultInput(id) {
        const node = root.nodeById(id);
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }

    function setOutputVolume(percent) {
        root.setVolume(root.defaultSink, percent);
    }

    function setInputVolume(percent) {
        root.setVolume(root.defaultSource, percent);
    }

    function setVolume(node, percent) {
        if (!node || !node.audio)
            return;
        node.audio.volume = Math.max(0, Math.min(100, Math.round(percent))) / 100;
    }

    function toggleOutputMute() {
        if (root.defaultSink && root.defaultSink.audio)
            root.defaultSink.audio.muted = !root.defaultSink.audio.muted;
    }

    function toggleInputMute() {
        if (root.defaultSource && root.defaultSource.audio)
            root.defaultSource.audio.muted = !root.defaultSource.audio.muted;
    }
}
