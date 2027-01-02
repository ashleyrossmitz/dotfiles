import QtQuick
import QtQuick.Layouts
import "../theme"

Rectangle {
    Layout.fillWidth: true
    implicitHeight: Math.max(1, Theme.refined ? 1 : Theme.cardBorderWidth)
    color: Theme.border
    opacity: Theme.refined ? 0.5 : (Theme.pillControls ? 0.35 : 0.55)
}
