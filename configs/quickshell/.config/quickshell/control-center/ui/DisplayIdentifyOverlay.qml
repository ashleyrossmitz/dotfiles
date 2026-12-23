import QtQuick
import Quickshell
import "../theme"
import "../services"

Variants {
    id: root

    model: DisplayService.identifying ? DisplayService.outputs : []

    delegate: Component {
        PanelWindow {
            id: overlay

            required property var modelData

            readonly property var overlayScreen: {
                for (const screen of Quickshell.screens) {
                    if (screen.name === modelData.name)
                        return screen;
                }
                return null;
            }

            readonly property int number: {
                for (let index = 0; index < DisplayService.outputs.length; index++) {
                    if (DisplayService.outputs[index].name === modelData.name)
                        return index + 1;
                }
                return 0;
            }

            screen: overlayScreen
            visible: overlayScreen !== null && number > 0
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: Theme.windowSurface
            exclusionMode: ExclusionMode.Ignore
            aboveWindows: true
            focusable: false

            Column {
                anchors.centerIn: parent
                spacing: 16

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: overlay.number
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(Math.max(120,
                        Math.min(420, Math.min(overlay.width, overlay.height) * 0.35)))
                    font.weight: Font.Bold
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Monitor " + overlay.number + " · " + overlay.modelData.name
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(18)
                }
            }
        }
    }
}
