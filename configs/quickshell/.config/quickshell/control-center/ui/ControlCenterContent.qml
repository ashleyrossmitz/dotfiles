import QtQuick
import QtQuick.Layouts
import Quickshell
import "../theme"
import "../services"

Rectangle {
    id: root

    color: "transparent"

    PersistentProperties {
        id: navigationState
        reloadableId: "controlCenterNavigation"
        property int currentIndex: 0
    }

    property alias currentIndex: navigationState.currentIndex

    Component.onCompleted: {
        NetworkService.warmUp();
        DisplayService.refresh();
        PersonalizationService.refresh();
    }

    readonly property var sections: [
        {
            key: "system",
            title: "System",
            subtitle: "Device, OS and session details",
            icon: "preferences-system",
            service: "SystemService",
            features: ["Device summary", "OS and kernel version", "Session details"]
        },
        {
            key: "display",
            title: "Display",
            subtitle: "Layout, modes, scale and orientation",
            icon: "video-display",
            service: "DisplayService",
            features: ["Screen layout", "Resolution and refresh rate", "Scale and orientation"]
        },
        {
            key: "sound",
            title: "Sound",
            subtitle: "Output devices, microphones and volume",
            icon: "audio-volume-high",
            service: "AudioService",
            features: ["Output device selection", "Volume", "Microphone"]
        },
        {
            key: "bluetooth",
            title: "Bluetooth",
            subtitle: "Pairing and connecting devices",
            icon: "bluetooth",
            service: "BluetoothService",
            features: ["Adapter toggle", "Device discovery", "Pairing"]
        },
        {
            key: "network",
            title: "Network",
            subtitle: "Wi-Fi, Ethernet and connection status",
            icon: "network-wireless",
            service: "NetworkService",
            features: ["Wi-Fi networks", "Ethernet", "Connection status"]
        },
        {
            key: "personalization",
            title: "Personalization",
            subtitle: "Themes, colors, wallpapers and fonts",
            icon: "preferences-desktop-theme",
            service: "PersonalizationService",
            features: ["Themes and palettes", "Fonts and wallpapers", "Cursors and reset"]
        },
        {
            key: "desktop",
            title: "Desktop",
            subtitle: "Niri, Waybar, panels and keybinds",
            icon: "preferences-desktop",
            service: "DesktopService",
            features: ["Niri settings", "Waybar modules", "Keybinds"]
        },
        {
            key: "input",
            title: "Input Devices",
            subtitle: "Keyboard, mouse and layouts",
            icon: "input-keyboard",
            service: "InputService",
            features: ["Keyboard layouts", "Key repeat", "Mouse speed"]
        },
        {
            key: "notifications",
            title: "Notifications",
            subtitle: "Mako and notification rules",
            icon: "notifications",
            service: "NotificationService",
            features: ["Notification position", "Timeouts", "Rules"]
        },
        {
            key: "applications",
            title: "Applications",
            subtitle: "Installed applications and autostart",
            icon: "applications-system",
            service: "ApplicationService",
            features: ["Application list", "Autostart", "Default applications"]
        },
        {
            key: "updates",
            title: "Updates",
            subtitle: "System and components",
            icon: "system-software-update",
            service: "UpdateService",
            features: ["Check for updates", "System update", "History"]
        },
        {
            key: "about",
            title: "About",
            subtitle: "Project version, hardware and diagnostics",
            icon: "help-about",
            service: "SystemService",
            features: ["Dotfiles version", "Hardware", "Diagnostics"]
        }
    ]

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Sidebar {
            Layout.fillHeight: true
            sections: root.sections
            currentIndex: root.currentIndex
            onSectionSelected: function(index) {
                root.currentIndex = index;
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Loader {
                anchors.fill: parent
                sourceComponent: root.currentIndex === 0 ? systemPage
                    : root.currentIndex === 1 ? displayPage
                    : root.currentIndex === 2 ? soundPage
                    : root.currentIndex === 4 ? networkPage
                    : root.currentIndex === 5 ? personalizationPage
                    : placeholderPage
            }

            Component {
                id: systemPage
                SystemPage {}
            }

            Component {
                id: soundPage
                SoundPage {}
            }

            Component {
                id: displayPage
                DisplayPage {}
            }

            Component {
                id: networkPage
                NetworkPage {}
            }

            Component {
                id: personalizationPage
                PersonalizationPage {}
            }

            Component {
                id: placeholderPage
                PlaceholderPage {
                    section: root.sections[root.currentIndex]
                }
            }
        }
    }
}
