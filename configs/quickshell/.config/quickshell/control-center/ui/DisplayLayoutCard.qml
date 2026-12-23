import QtQuick
import QtQuick.Layouts
import "../theme"
import "../services"

ColumnLayout {
    id: root

    property var outputs: []
    property string selectedName: ""
    property var drafts: ({})
    property bool hasChanges: false

    signal outputSelected(string name)

    Layout.fillWidth: true
    spacing: Theme.sectionSpacing

    readonly property var bounds: {
        const list = root.outputs || [];
        if (list.length === 0)
            return { minX: 0, minY: 0, width: 1, height: 1 };

        let minX = Infinity;
        let minY = Infinity;
        let maxX = -Infinity;
        let maxY = -Infinity;
        for (const output of list) {
            minX = Math.min(minX, output.x);
            minY = Math.min(minY, output.y);
            maxX = Math.max(maxX, output.x + output.width);
            maxY = Math.max(maxY, output.y + output.height);
        }
        return {
            minX: minX,
            minY: minY,
            width: Math.max(1, maxX - minX),
            height: Math.max(1, maxY - minY)
        };
    }

    readonly property real pixelScale: {
        const inset = 22;
        const availableWidth = Math.max(1, canvas.width - inset * 2);
        const availableHeight = Math.max(1, canvas.height - inset * 2);
        return Math.max(0.01, Math.min(availableWidth / root.bounds.width,
            availableHeight / root.bounds.height));
    }

    readonly property real originX: (canvas.width - root.bounds.width * root.pixelScale) / 2
        - root.bounds.minX * root.pixelScale
    readonly property real originY: (canvas.height - root.bounds.height * root.pixelScale) / 2
        - root.bounds.minY * root.pixelScale

    onOutputsChanged: root.resetDrafts()
    Component.onCompleted: root.resetDrafts()

    function outputByName(name) {
        for (const output of (root.outputs || [])) {
            if (output.name === name)
                return output;
        }
        return null;
    }

    function draftFor(name) {
        const draft = root.drafts[name];
        if (draft)
            return draft;
        const output = root.outputByName(name);
        return output ? { x: output.x, y: output.y } : { x: 0, y: 0 };
    }

    function canvasX(name) {
        const draft = root.draftFor(name);
        return root.originX + draft.x * root.pixelScale;
    }

    function canvasY(name) {
        const draft = root.draftFor(name);
        return root.originY + draft.y * root.pixelScale;
    }

    function resetDrafts() {
        const next = ({});
        for (const output of (root.outputs || []))
            next[output.name] = { x: output.x, y: output.y };
        root.drafts = next;
        root.hasChanges = false;
    }

    function updateDirty() {
        let dirty = false;
        for (const output of (root.outputs || [])) {
            const draft = root.drafts[output.name];
            if (draft && (draft.x !== output.x || draft.y !== output.y)) {
                dirty = true;
                break;
            }
        }
        root.hasChanges = dirty;
    }

    function clampPosition(name, x, y) {
        const output = root.outputByName(name);
        if (!output || root.pixelScale <= 0)
            return { x: x, y: y };

        const margin = 3;
        const minX = Math.ceil((margin - root.originX) / root.pixelScale);
        const maxX = Math.floor((canvas.width - margin - output.width * root.pixelScale
            - root.originX) / root.pixelScale);
        const minY = Math.ceil((margin - root.originY) / root.pixelScale);
        const maxY = Math.floor((canvas.height - margin - output.height * root.pixelScale
            - root.originY) / root.pixelScale);

        return {
            x: Math.min(Math.max(x, minX), Math.max(minX, maxX)),
            y: Math.min(Math.max(y, minY), Math.max(minY, maxY))
        };
    }

    function snapPosition(name, x, y) {
        const output = root.outputByName(name);
        if (!output)
            return { x: x, y: y };

        const distance = Math.max(1, 12 / root.pixelScale);
        let snappedX = x;
        let snappedY = y;
        let bestX = distance + 1;
        let bestY = distance + 1;

        for (const other of root.outputs) {
            if (other.name === name)
                continue;

            const xCandidates = [
                other.x,
                other.x + other.width - output.width,
                other.x + other.width,
                other.x - output.width
            ];
            for (const candidate of xCandidates) {
                const delta = Math.abs(x - candidate);
                if (delta <= distance && delta < bestX) {
                    bestX = delta;
                    snappedX = candidate;
                }
            }

            const yCandidates = [
                other.y,
                other.y + other.height - output.height,
                other.y + other.height,
                other.y - output.height
            ];
            for (const candidate of yCandidates) {
                const delta = Math.abs(y - candidate);
                if (delta <= distance && delta < bestY) {
                    bestY = delta;
                    snappedY = candidate;
                }
            }
        }

        return { x: snappedX, y: snappedY };
    }

    function setDraft(name, x, y) {
        if (!root.outputByName(name))
            return;

        let position = root.clampPosition(name, Math.round(x), Math.round(y));
        position = root.snapPosition(name, position.x, position.y);
        position = root.clampPosition(name, position.x, position.y);

        const draft = root.draftFor(name);
        if (draft.x === position.x && draft.y === position.y)
            return;

        const next = Object.assign({}, root.drafts);
        next[name] = { x: position.x, y: position.y };
        root.drafts = next;
        root.updateDirty();
    }

    function apply() {
        if (!root.hasChanges || DisplayService.applying)
            return;

        const entries = [];
        for (const output of root.outputs) {
            const draft = root.drafts[output.name];
            if (draft && (draft.x !== output.x || draft.y !== output.y))
                entries.push({ name: output.name, x: draft.x, y: draft.y });
        }
        DisplayService.applyPositions(entries);
    }

    SettingsCard {
        title: "Screen layout"
        description: "Drag monitors to change their relative position"

        Rectangle {
            id: canvas

            Layout.fillWidth: true
            Layout.preferredHeight: 260
            implicitHeight: 260
            radius: Theme.radiusSmall
            color: Theme.altSurface
            border.width: Theme.cardBorderWidth
            border.color: Theme.border
            clip: true

            Repeater {
                model: root.outputs

                delegate: Rectangle {
                    id: monitor

                    required property var modelData
                    required property int index

                    readonly property bool selected: monitor.modelData.name === root.selectedName
                    readonly property bool hovered: monitorMouse.containsMouse

                    x: root.canvasX(monitor.modelData.name)
                    y: root.canvasY(monitor.modelData.name)
                    width: Math.max(40, monitor.modelData.width * root.pixelScale)
                    height: Math.max(30, monitor.modelData.height * root.pixelScale)
                    radius: Theme.radiusSmall
                    color: Theme.raisedSurface
                    border.width: monitor.selected
                        ? Math.max(Theme.borderWidth, Theme.cardBorderWidth)
                        : Theme.cardBorderWidth
                    border.color: monitor.selected ? Theme.accent : Theme.border
                    clip: true
                    z: monitorMouse.pressed ? 3 : monitor.selected ? 2 : 1

                    Rectangle {
                        anchors.fill: parent
                        radius: monitor.radius
                        color: Theme.hover
                        opacity: monitor.hovered ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation { duration: Theme.animationDuration }
                        }
                    }

                    Rectangle {
                        id: numberBadge

                        visible: !DisplayService.identifying
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 8
                        width: 22
                        height: 22
                        radius: Theme.pillControls ? height / 2 : 0
                        color: monitor.selected ? Theme.accent : Theme.insetSurface
                        border.width: Theme.controlBorderWidth
                        border.color: monitor.selected ? Theme.accent : Theme.border

                        Text {
                            anchors.centerIn: parent
                            text: monitor.index + 1
                            color: monitor.selected ? Theme.accentText : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(11)
                            font.weight: Font.DemiBold
                        }
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        anchors.bottomMargin: 7
                        spacing: 1
                        visible: monitor.height >= 46 && !DisplayService.identifying

                        Text {
                            width: parent.width
                            text: monitor.modelData.name
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(11)
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: monitor.modelData.logicalSizeText || ""
                            visible: monitor.height >= 72
                            color: Theme.fgSubtle
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(9)
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: monitor.radius
                        color: Theme.insetSurface
                        opacity: DisplayService.identifying ? 0.9 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Math.round(Theme.animationDuration * 1.25)
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: monitor.index + 1
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(Math.max(22, Math.min(monitor.width, monitor.height) * 0.5))
                        font.weight: Font.Bold
                        opacity: DisplayService.identifying ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Math.round(Theme.animationDuration * 1.25)
                            }
                        }
                    }

                    MouseArea {
                        id: monitorMouse

                        property point pressCanvas: Qt.point(0, 0)
                        property point pressDraft: Qt.point(0, 0)
                        property bool dragging: false

                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                        onPressed: function(mouse) {
                            root.outputSelected(monitor.modelData.name);
                            monitorMouse.pressCanvas = monitorMouse.mapToItem(
                                canvas, mouse.x, mouse.y);
                            const draft = root.draftFor(monitor.modelData.name);
                            monitorMouse.pressDraft = Qt.point(draft.x, draft.y);
                            monitorMouse.dragging = false;
                        }

                        onPositionChanged: function(mouse) {
                            if (!monitorMouse.pressed)
                                return;
                            const point = monitorMouse.mapToItem(canvas, mouse.x, mouse.y);
                            const deltaX = point.x - monitorMouse.pressCanvas.x;
                            const deltaY = point.y - monitorMouse.pressCanvas.y;
                            if (!monitorMouse.dragging
                                && Math.abs(deltaX) < 4 && Math.abs(deltaY) < 4)
                                return;
                            monitorMouse.dragging = true;
                            const x = monitorMouse.pressDraft.x
                                + deltaX / root.pixelScale;
                            const y = monitorMouse.pressDraft.y
                                + deltaY / root.pixelScale;
                            root.setDraft(monitor.modelData.name, x, y);
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 12
            spacing: 10

            Text {
                Layout.fillWidth: true
                text: DisplayService.identifying ? "Numbers are shown on the monitors"
                    : root.hasChanges ? "Layout changed — press Apply"
                    : "Drag a monitor with the mouse button held"
                color: root.hasChanges ? Theme.warning : Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)
                wrapMode: Text.WordWrap
            }

            PushButton {
                text: "Identify"
                onClicked: DisplayService.identify()
            }

            PushButton {
                text: DisplayService.applying ? "Applying…" : "Apply"
                primary: true
                enabled: root.hasChanges && !DisplayService.applying
                onClicked: root.apply()
            }
        }
    }
}
