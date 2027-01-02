import QtQuick
import QtQuick.Layouts
import "../theme"
import "../services"

Item {
    id: root

    property var network: null
    signal activated()

    readonly property int level: root.network
        ? (root.network.signalStrength >= 0.75 ? 4
            : root.network.signalStrength >= 0.5 ? 3
            : root.network.signalStrength >= 0.25 ? 2
            : root.network.signalStrength > 0 ? 1 : 0)
        : 0
    readonly property bool connected: root.network ? root.network.connected : false
    readonly property bool interactive: root.network !== null
        && NetworkService.supportsManualConnect(root.network)

    implicitHeight: Theme.rowHeight + (Theme.refined ? 4 : 14)
    Layout.fillWidth: true

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
        color: root.interactive && mouseArea.containsMouse ? Theme.hover : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animationDuration }
        }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.activated()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 2
        anchors.rightMargin: 2
        spacing: 14

        Item {
            implicitWidth: Theme.pillControls ? 26 : 22
            implicitHeight: 20
            Layout.alignment: Qt.AlignVCenter

            Row {
                anchors.bottom: parent.bottom
                spacing: 2

                Repeater {
                    model: 4

                    Rectangle {
                        required property int index

                        width: Theme.pillControls ? 5 : 4
                        height: 6 + index * 4
                        radius: Theme.pillControls ? width / 2 : 0
                        color: index < root.level
                            ? (root.connected ? Theme.accent : Theme.fgMuted)
                            : Theme.raisedSurface
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                text: root.network && root.network.name !== "" ? root.network.name : "Hidden network"
                color: root.connected || Theme.refined ? Theme.fg : Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(Theme.refined ? 13 : 12)
                font.weight: root.connected && Theme.refined ? Font.Medium : Font.Normal
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                text: NetworkService.wifiSubtitle(root.network)
                color: Theme.fgSubtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(Theme.refined ? 11 : 10)
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }

        Text {
            text: NetworkService.wifiStatusText(root.network)
            color: root.connected ? Theme.accent : Theme.fgSubtle
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(Theme.refined ? 11 : 10)
            Layout.alignment: Qt.AlignVCenter
        }

        TextButton {
            text: NetworkService.wifiActionText(root.network)
            enabled: root.network !== null && root.interactive && !root.network.stateChanging
            Layout.alignment: Qt.AlignVCenter
            onClicked: root.activated()
        }
    }
}
