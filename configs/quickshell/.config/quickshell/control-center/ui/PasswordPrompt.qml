import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property string networkName: ""
    signal submitted(string password)
    signal cancelled()

    implicitHeight: body.implicitHeight + (Theme.pillControls ? 28 : 24)
    Layout.fillWidth: true
    color: Theme.raisedSurface
    radius: Theme.radiusSmall
    border.width: Theme.cardBorderWidth
    border.color: Theme.border

    function submit() {
        if (field.text.length > 0)
            root.submitted(field.text);
    }

    onVisibleChanged: {
        if (visible) {
            field.text = "";
            field.forceActiveFocus();
        }
    }

    ColumnLayout {
        id: body

        anchors.fill: parent
        anchors.margins: Theme.pillControls ? 14 : 12
        spacing: 10

        Text {
            text: "Password for " + root.networkName
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        TextField {
            id: field

            placeholderText: "Password"
            echoMode: TextInput.Password
            color: Theme.fg
            placeholderTextColor: Theme.fgSubtle
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
            leftPadding: 10
            rightPadding: 10
            topPadding: 6
            bottomPadding: 6
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.rowHeight - 10
            onAccepted: root.submit()

            background: Rectangle {
                color: Theme.insetSurface
                radius: Theme.radiusSmall
                border.width: Theme.controlBorderWidth
                border.color: field.activeFocus ? Theme.accent : Theme.border
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 18

            Item {
                Layout.fillWidth: true
            }

            TextButton {
                text: "Cancel"
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.cancelled()
            }

            TextButton {
                text: "Connect"
                enabled: field.text.length > 0
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.submit()
            }
        }
    }
}
