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
        spacing: 18

        PageHeader {
            title: "Система"
            subtitle: "Сведения об устройстве, операционной системе и текущем сеансе"
        }

        SettingsCard {
            title: "Устройство"
            description: "Основные сведения о машине"

            InfoRow { label: "Имя хоста"; value: SystemService.hostname || "—" }
            Divider {}
            InfoRow { label: "Процессор"; value: SystemService.cpuModel || "—" }
            Divider {}
            InfoRow { label: "Память"; value: SystemService.memoryTotalText }
            Divider {}
            InfoRow { label: "Время работы"; value: SystemService.uptimeText }
        }

        SettingsCard {
            title: "Операционная система"
            description: "Дистрибутив и ядро"

            InfoRow { label: "Дистрибутив"; value: SystemService.osPrettyName || "—" }
            Divider {}
            InfoRow { label: "Ядро"; value: SystemService.kernel || "—" }
            Divider {}
            InfoRow { label: "Версия ОС"; value: SystemService.osVersion || "—" }
        }

        SettingsCard {
            title: "Сеанс"
            description: "Композитор и Wayland-окружение"

            InfoRow { label: "Композитор"; value: SystemService.niriVersion || "niri" }
            Divider {}
            InfoRow { label: "Тип сеанса"; value: SystemService.sessionType }
            Divider {}
            InfoRow { label: "Рабочий стол"; value: SystemService.desktopName }
            Divider {}
            InfoRow { label: "Wayland-дисплей"; value: SystemService.waylandDisplay }
        }

        Item {
            Layout.fillHeight: true
            implicitHeight: 1
        }
    }
}
