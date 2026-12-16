import QtQuick
import QtQuick.Layouts
import "../theme"
import "../services"

Rectangle {
    id: root

    color: Theme.bg
    property int currentIndex: 0

    Component.onCompleted: {
        NetworkService.warmUp();
        DisplayService.refresh();
    }

    readonly property var sections: [
        {
            key: "system",
            title: "Система",
            subtitle: "Сведения об устройстве, ОС и сеансе",
            icon: "preferences-system",
            service: "SystemService",
            features: ["Сводка устройства", "Версия ОС и ядра", "Параметры сеанса"]
        },
        {
            key: "display",
            title: "Дисплей",
            subtitle: "Расположение, режимы, масштаб и ориентация",
            icon: "video-display",
            service: "DisplayService",
            features: ["Расположение экранов", "Разрешение и частота", "Масштаб и ориентация"]
        },
        {
            key: "sound",
            title: "Звук",
            subtitle: "Устройства вывода, микрофоны и громкость",
            icon: "audio-volume-high",
            service: "AudioService",
            features: ["Выбор устройства вывода", "Громкость", "Микрофон"]
        },
        {
            key: "bluetooth",
            title: "Bluetooth",
            subtitle: "Сопряжение и подключение устройств",
            icon: "bluetooth",
            service: "BluetoothService",
            features: ["Включение адаптера", "Поиск устройств", "Сопряжение"]
        },
        {
            key: "network",
            title: "Сеть",
            subtitle: "Wi-Fi, Ethernet и состояние подключения",
            icon: "network-wireless",
            service: "NetworkService",
            features: ["Wi-Fi сети", "Ethernet", "Состояние подключения"]
        },
        {
            key: "personalization",
            title: "Персонализация",
            subtitle: "Темы, цвета, обои и шрифты",
            icon: "preferences-desktop-theme",
            service: "ThemeService",
            features: ["Тема Ash", "Цветовые схемы", "Обои и шрифты"]
        },
        {
            key: "desktop",
            title: "Рабочий стол",
            subtitle: "Niri, Waybar, панели и горячие клавиши",
            icon: "preferences-desktop",
            service: "DesktopService",
            features: ["Параметры Niri", "Модули Waybar", "Горячие клавиши"]
        },
        {
            key: "input",
            title: "Устройства ввода",
            subtitle: "Клавиатура, мышь и раскладки",
            icon: "input-keyboard",
            service: "InputService",
            features: ["Раскладки клавиатуры", "Повтор клавиш", "Скорость мыши"]
        },
        {
            key: "notifications",
            title: "Уведомления",
            subtitle: "Mako и правила уведомлений",
            icon: "notifications",
            service: "NotificationService",
            features: ["Позиция уведомлений", "Тайм-ауты", "Правила"]
        },
        {
            key: "applications",
            title: "Приложения",
            subtitle: "Установленные приложения и автозапуск",
            icon: "applications-system",
            service: "ApplicationService",
            features: ["Список приложений", "Автозапуск", "Приложения по умолчанию"]
        },
        {
            key: "updates",
            title: "Обновления",
            subtitle: "Система и компоненты",
            icon: "system-software-update",
            service: "UpdateService",
            features: ["Проверка обновлений", "Обновление системы", "Журнал"]
        },
        {
            key: "about",
            title: "О системе",
            subtitle: "Версия проекта, железо и диагностика",
            icon: "help-about",
            service: "SystemService",
            features: ["Версия dotfiles", "Железо", "Диагностика"]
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
                id: placeholderPage
                PlaceholderPage {
                    section: root.sections[root.currentIndex]
                }
            }
        }
    }
}
