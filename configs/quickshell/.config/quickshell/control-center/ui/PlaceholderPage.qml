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
        spacing: Theme.sectionSpacing

        PageHeader {
            title: root.section.title || "Settings"
            subtitle: root.section.subtitle || ""
        }

        SettingsCard {
            title: "Next step"
            description: "This section is already in the navigation, but its service is not implemented yet."

            InfoRow { label: "Planned service"; value: root.section.service || "TBD" }
        }

        SettingsCard {
            title: "Planned features"
            description: "The first working version of this section will arrive in a later step."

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
                        font.pixelSize: Theme.fontSize(12)
                    }

                    Text {
                        text: modelData
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(12)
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
