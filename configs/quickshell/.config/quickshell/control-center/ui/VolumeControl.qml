import QtQuick
import QtQuick.Layouts
import "../theme"

RowLayout {
    id: root

    property string label: "Volume"
    property int value: 0
    property bool muted: false
    signal moved(int percent)

    spacing: 16
    Layout.fillWidth: true
    Layout.preferredHeight: Theme.rowHeight

    Text {
        text: root.label
        color: Theme.refined ? Theme.fg : Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(Theme.refined ? 13 : 12)
        font.weight: Theme.refined ? Font.Medium : Font.Normal
        Layout.preferredWidth: 170
        Layout.alignment: Qt.AlignVCenter
        elide: Text.ElideRight
    }

    Item {
        id: track

        readonly property int handleSize: Theme.refined ? 18 : (Theme.pillControls ? 16 : 14)
        readonly property real position: Math.max(0, Math.min(1, root.value / 100))

        Layout.fillWidth: true
        Layout.preferredHeight: 22
        Layout.alignment: Qt.AlignVCenter

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Theme.refined ? 4 : (Theme.pillControls ? 6 : 4)
            radius: Theme.pillControls ? height / 2 : 0
            color: Theme.raisedSurface

            Rectangle {
                width: parent.width * track.position
                height: parent.height
                radius: Theme.pillControls ? height / 2 : 0
                color: root.muted ? Theme.fgSubtle : Theme.accent
            }
        }

        Rectangle {
            width: track.handleSize
            height: track.handleSize
            radius: Theme.pillControls ? width / 2 : 0
            x: track.position * (track.width - width)
            anchors.verticalCenter: parent.verticalCenter
            color: root.muted ? Theme.fgSubtle : Theme.fg
            border.width: Theme.refined ? 0 : Theme.controlBorderWidth
            border.color: mouseArea.pressed || mouseArea.containsMouse ? Theme.accent : Theme.border
        }

        MouseArea {
            id: mouseArea

            anchors.fill: parent
            enabled: !root.muted
            preventStealing: true
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            function apply(x) {
                const usable = Math.max(1, track.width - track.handleSize);
                const position = Math.max(0, Math.min(1, (x - track.handleSize / 2) / usable));
                root.moved(Math.round(position * 100));
            }

            onPressed: function(mouse) { apply(mouse.x); }
            onPositionChanged: function(mouse) { if (pressed) apply(mouse.x); }
        }
    }

    Text {
        text: root.muted ? "off" : root.value + " %"
        color: root.muted ? Theme.fgSubtle : (Theme.refined ? Theme.fgMuted : Theme.fg)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(12)
        Layout.preferredWidth: 56
        horizontalAlignment: Text.AlignRight
        Layout.alignment: Qt.AlignVCenter
    }
}
