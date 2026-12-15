import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme"

Rectangle {
    id: root

    property string networkName: ""
    signal submitted(string password)
    signal cancelled()

    implicitHeight: body.implicitHeight + 24
    Layout.fillWidth: true
    color: Theme.bgRaised
    radius: Theme.radiusSmall
    border.width: 1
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
        anchors.margins: 12
        spacing: 10

        Text {
            text: "Пароль для «" + root.networkName + "»"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 12
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        TextField {
            id: field

            placeholderText: "Пароль"
            echoMode: TextInput.Password
            color: Theme.fg
            placeholderTextColor: Theme.fgSubtle
            selectionColor: Theme.accent
            selectedTextColor: Theme.bg
            font.family: Theme.fontFamily
            font.pixelSize: 12
            leftPadding: 10
            rightPadding: 10
            topPadding: 6
            bottomPadding: 6
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            onAccepted: root.submit()

            background: Rectangle {
                color: Theme.bg
                radius: Theme.radiusSmall
                border.width: 1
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
                text: "Отмена"
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.cancelled()
            }

            TextButton {
                text: "Подключиться"
                enabled: field.text.length > 0
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.submit()
            }
        }
    }
}
