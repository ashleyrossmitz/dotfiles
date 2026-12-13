import QtQuick
import QtQuick.Layouts
import "../theme"

Flickable {
    id: root

    property var section: ({})

    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + Theme.pagePadding * 2
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: content

        x: Theme.pagePadding
        y: Theme.pagePadding
        width: root.width - Theme.pagePadding * 2
        spacing: 18

        PageHeader {
            title: root.section.title || "Настройки"
            subtitle: root.section.subtitle || ""
        }

        SettingsCard {
            title: "Следующий этап"
            description: "Раздел уже есть в навигации, но его сервис ещё не реализован."

            InfoRow { label: "Планируемый сервис"; value: root.section.service || "TBD" }
        }

        SettingsCard {
            title: "Планируемые возможности"
            description: "Первая рабочая версия раздела появится отдельным шагом."

            Repeater {
                model: root.section.features || []

                delegate: RowLayout {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.rowHeight
                    spacing: 10

                    Text {
                        text: "•"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    Text {
                        text: modelData
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
            implicitHeight: 1
        }
    }
}
