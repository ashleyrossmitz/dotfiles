import QtQuick
import "../theme"

Rectangle {
    id: root

    property real cornerRadius: 0

    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: 1
    anchors.leftMargin: Math.max(1, root.cornerRadius)
    anchors.rightMargin: Math.max(1, root.cornerRadius)
    height: 1
    color: Theme.highlight
    visible: Theme.highlightOpacity > 0
}
