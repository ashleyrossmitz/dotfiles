import QtQuick
import QtQuick.Layouts
import "../theme"
import "../services"

Flickable {
    id: root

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
            title: "System"
            subtitle: "Device, operating system and current session details"
        }

        SettingsCard {
            title: "Device"
            description: "Basic information about this machine"

            InfoRow { label: "Hostname"; value: SystemService.hostname || "—" }
            Divider {}
            InfoRow { label: "Processor"; value: SystemService.cpuModel || "—" }
            Divider {}
            InfoRow { label: "Memory"; value: SystemService.memoryTotalText }
            Divider {}
            InfoRow { label: "Uptime"; value: SystemService.uptimeText }
        }

        SettingsCard {
            title: "Operating system"
            description: "Distribution and kernel"

            InfoRow { label: "Distribution"; value: SystemService.osPrettyName || "—" }
            Divider {}
            InfoRow { label: "Kernel"; value: SystemService.kernel || "—" }
            Divider {}
            InfoRow { label: "OS version"; value: SystemService.osVersion || "—" }
        }

        SettingsCard {
            title: "Session"
            description: "Compositor and Wayland environment"

            InfoRow { label: "Compositor"; value: SystemService.niriVersion || "niri" }
            Divider {}
            InfoRow { label: "Session type"; value: SystemService.sessionType }
            Divider {}
            InfoRow { label: "Desktop"; value: SystemService.desktopName }
            Divider {}
            InfoRow { label: "Wayland display"; value: SystemService.waylandDisplay }
        }

        Item {
            Layout.fillHeight: true
            implicitHeight: 1
        }
    }
}
