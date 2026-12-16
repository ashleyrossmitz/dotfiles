# Журнал сессий

Новые записи сверху. В каждой: цель, сделано, что не закончено, следующий шаг.

## 2026-12-16 — Control Center: square controls

**Goal:** make the Control Center match the system theme, where windows,
menus and bars have sharp corners.

**Done:**
- Set `Theme.radius` and `Theme.radiusSmall` to 0 and removed every
  hard-coded non-zero radius from toggle switches, radio buttons, volume
  sliders, monitor tiles, network badges, the sidebar and the password
  prompt.
- Kept sizes, colors, spacing and behavior unchanged; only the corner
  geometry changed.
- Verified System, Display, Sound, Network and a placeholder page at
  1120×760.

**Remaining:**
- Multi-monitor dragging and the identify overlay cannot be re-tested on
  this VM because it exposes only `Virtual-1`.

**Next step:**
- Continue with Personalization or Bluetooth (after installing BlueZ).

## 2026-12-16 — Control Center: English-only UI

**Goal:** remove every Russian string from the Control Center and switch all
new project work to English.

**Done:**
- Translated all user-facing text in the sidebar, pages, shared components
  and services, including placeholder pages, network states, error messages,
  uptime units, refresh-rate units and display transform names.
- Replaced Russian section names, button labels, hints and overlay text with
  English equivalents; layout, theme and behavior are unchanged.
- Verified System, Display, Sound, Network and a placeholder page in a
  1120×760 harness, plus the identify overlay on the physical monitor.
- `grep` finds no Cyrillic under `configs/quickshell`.
- From this entry on, UI strings, code comments, commit messages and project
  documentation are written in English.

**Remaining:**
- Older `.ai` entries and unrelated dotfiles configs may still contain
  Russian; the Control Center itself is clean.

**Next step:**
- Continue with Personalization or Bluetooth (after installing BlueZ).

## 2026-12-16 — Control Center: номера дисплеев на физических мониторах

**Цель:** довести «Идентифицировать» до поведения Windows: крупные номера
на самих мониторах, а не только на схеме.

**Сделано:**
- `DisplayService` хранит состояние `identifying` и сбрасывает его через
  2,2 секунды; кнопка на странице и подсветка схемы используют его.
- Новый `ui/DisplayIdentifyOverlay.qml` создаёт на каждом физическом
  мониторе полноэкранный `PanelWindow` с крупным номером и именем выхода.
- Оверлей не забирает фокус, игнорирует исключения раскладки и исчезает
  вместе с флагом сервиса.
- Проверено на реальном `Virtual-1`: номер и подпись отрисовались по центру
  монитора, конфигурация загружается без ошибок.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md` и `KNOWN_ISSUES.md` обновлены.

**Не закончено / ограничения:**
- Одновременный оверлей на нескольких мониторах не проверен на реальном
  железе: на VM один выход.

**Следующий шаг:**
- Проверить оверлей на машине с несколькими мониторами, затем перейти к
  «Персонализации» или Bluetooth после установки BlueZ.

## 2026-12-15 — Control Center: интерактивное расположение экранов

**Цель:** добавить на страницу «Дисплей» схему мониторов как в Windows:
перетаскивание, выбор, номера, идентификация и явное применение позиций.

**Сделано:**
- `DisplayService` теперь отдаёт логические `x`, `y`, `width`, `height`
  каждого выхода и применяет позиции через `niri msg output <OUTPUT>
  position set <X> <Y>`.
- Позиции применяются пакетно: сервис держит очередь команд, отправляет их
  последовательно и перечитывает выходы только после последней. Ошибка niri
  останавливает очередь, сохраняется после обновления и показывается на
  странице.
- Новый `ui/DisplayLayoutCard.qml`: схема всегда видна сверху. Мониторы
  рисуются в едином масштабе, перетаскиваются зажатой кнопкой, прилипают к
  краям других выходов. Кнопки «Идентифицировать» и «Применить»; вторая
  активируется только при изменениях.
- Выбор монитора кликом: акцентная рамка на схеме, подсветка при наведении,
  номер и настройки выбранного монитора ниже. Раньше все карточки выводились
  подряд.
- Новый `ui/PushButton.qml` для обычных и основных кнопок.
- Проверено вживую: `applyPositions` меняет позицию `Virtual-1` (`0,0` →
  `160,120` → `0,0`), очередь не ломает смену масштаба, ошибка niri остаётся
  видимой после refresh. Схема из двух мониторов, выбор, перетаскивание через
  `setDraft` и идентификация проверены на макете; `setDraft` + `apply`
  применены к реальному выходу и восстановлены.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md`, `DECISIONS.md`,
  `KNOWN_ISSUES.md` и `ROADMAP.md` обновлены.
- `./scripts/check`, `niri validate` и `git diff --check` проходят.

**Не закончено / ограничения:**
- На VM один реальный выход: перетаскивание мышью и мультимониторный сценарий
  проверены только программно/на макете.
- Изменения положения, как и режима, временные и не сохраняются в `config.kdl`.
- QML по-прежнему не проверяется в CI.
- Bluetooth остаётся заглушкой: BlueZ не установлен.

**Следующий шаг:**
- Проверить схему на машине с несколькими мониторами, затем перейти к
  «Персонализации» или Bluetooth после установки BlueZ.

## 2026-12-15 — Control Center: страница «Дисплей»

**Цель:** сделать четвёртый рабочий раздел Control Center поверх JSON IPC
niri, не вызывая `niri msg` из UI.

**Сделано:**
- `services/DisplayService.qml` (singleton): получает выходы через
  `niri msg --json outputs`, разбирает режимы, текущий режим, логический
  размер, масштаб, ориентацию и VRR; применяет изменения через
  `niri msg output`.
- Разрешения сгруппированы по `width × height`; частота выбирается из
  режимов текущего разрешения, при смене разрешения сохраняется текущая
  частота, если она доступна.
- `ui/DisplayPage.qml`, `ui/DisplayOutputCard.qml` и `ui/ChoiceList.qml`:
  карточка на каждый монитор, раскрывающиеся списки разрешения, частоты,
  масштаба и ориентации, переключатель VRR и сведения о мониторе. Список
  разрешений прокручивается внутри карточки.
- `DisplayService.refresh()` вызывается при старте окна и после каждого
  применения настройки; ошибки niri показываются на странице.
- Подключена страница для индекса 1; подзаголовок и возможности раздела
  обновлены.
- Проверено вживую: смена масштаба `1 → 1.25 → 1`, ориентации
  `normal → 90 → normal` и разрешения `1920x955 → 1920x1080 → 1920x955`,
  исходное состояние восстановлено. Проверены сообщение об ошибке niri и
  загрузка страницы в реальном окне.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md`, `DECISIONS.md`,
  `KNOWN_ISSUES.md` и `ROADMAP.md` обновлены.
- `./scripts/check`, `niri validate` и `git diff --check` проходят.

**Не закончено / ограничения:**
- На VM один выход `Virtual-1` без VRR и физического размера; несколько
  мониторов и VRR не проверены.
- Изменения дисплея временные: niri не сохраняет их в `config.kdl`.
- QML по-прежнему не проверяется в CI.
- Bluetooth остаётся заглушкой: BlueZ не установлен.

**Следующий шаг:**
- Персонализация или Bluetooth после установки BlueZ с разрешения
  пользователя.

## 2026-12-14 — Control Center: страница «Сеть»

**Цель:** сделать третий рабочий раздел Control Center на нативном
NetworkManager API Quickshell, не вызывая `nmcli` из UI.

**Сделано:**
- `services/NetworkService.qml` (singleton): состояние подключения и проверка
  связи, Ethernet-устройства, профиль, скорость и MAC, включение Wi-Fi, список
  сетей с сортировкой, подключение/отключение и ввод PSK.
- `NetworkService.warmUp()` вызывается из `ControlCenterContent`: бэкенд
  NetworkManager создаётся лениво, без прогрева страница первые секунды пуста.
- Wi-Fi сканируется только при открытой странице (`scanRequested`).
- `ui/NetworkPage.qml`: карточки «Состояние сети», «Проводная сеть» и
  «Wi-Fi-сети»; новые компоненты `NetworkRow`, `ActionRow`, `TextButton` и
  `PasswordPrompt`.
- Пароль для новых WPA-PSK/WPA2-PSK/SAE сетей запрашивается сразу, для
  сохранённых — после `NoSecrets` или `WifiClientDisconnected` (так
  NetworkManager сообщает о неверном PSK); форма появляется под выбранной
  строкой. Открытые сети подключаются без пароля, WEP и Enterprise требуют
  готового профиля.
- Кнопка «Проверить» показывает «Проверка…» на время запроса: результат может
  не измениться, и без индикатора клик выглядел как no-op.
- Исправлена ошибка делегата: `required property var modelData` внутри
  `NetworkRow` не инициализировался; теперь используется `modelData` делегата.
- Подключена страница для индекса 4; подзаголовок и возможности раздела
  обновлены (VPN убран — `Quickshell.Networking` его не предоставляет).
- Проверено вживую: статус, Ethernet-профиль, скорость, MAC, отключение и
  подключение `enp0s3`, «Проверить», заблокированный Wi-Fi при отсутствии
  адаптера. Wi-Fi-строки и форма пароля проверены на тестовых данных:
  сортировка, подписи безопасности, уровень сигнала, «сохранено»,
  «нужен профиль» и inline-пароль.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md`, `DECISIONS.md`,
  `KNOWN_ISSUES.md` и `ROADMAP.md` обновлены.
- `./scripts/check`, `niri validate` и `git diff --check` проходят.
- Коммит `4f459db feat(control-center): add network page with NetworkManager
  service`.

**Не закончено / ограничения:**
- Wi-Fi не проверен на реальном адаптере: на VM его нет.
- `Quickshell.Networking` не отдаёт IP, DNS и VPN; страница показывает только
  доступные API поля.
- QML по-прежнему не проверяется в CI.
- Bluetooth остаётся заглушкой: BlueZ не установлен.

**Следующий шаг:**
- Bluetooth после установки BlueZ с разрешения пользователя, затем Display
  поверх niri IPC.

## 2026-12-14 — Control Center: страница «Звук»

**Цель:** сделать второй рабочий раздел Control Center на нативном PipeWire
API Quickshell, не вызывая `wpctl`/`pactl` из UI.

**Сделано:**
- `services/AudioService.qml` (singleton): default sink/source, списки
  устройств вывода/ввода, громкость, mute и выбор основного устройства через
  `Pipewire.preferredDefaultAudioSink/Source`.
- Текущие default-узлы удерживаются в `PwObjectTracker`: без привязки
  `PwNode` остаётся `ready=false`, а `audio.volume/muted/volumes` пустыми.
- `ui/SoundPage.qml`: карточки «Вывод звука», «Устройства вывода»,
  «Ввод звука» и «Устройства ввода»; `ControlCenterContent` загружает её для
  индекса 2.
- Новые компоненты `VolumeControl`, `ToggleSwitch`, `DeviceRow`;
  `services/qmldir` регистрирует `AudioService`.
- Первая версия слайдера на `QtQuick.Controls.Slider` не перетаскивалась
  внутри `Flickable`: клик менял громкость, а drag перехватывался прокруткой.
  `VolumeControl` заменён на собственный слайдер с
  `MouseArea.preventStealing: true`.
- Проверено вживую на VM: оба ползунка плавно перетаскиваются после фикса,
  mute, списки устройств и отметка «выбрано» работают; значения совпадают с
  `wpctl` (вывод 60–61 %, микрофон 100 %).
- `stow --restow quickshell` понадобился для новых файлов: stow создаёт
  ссылки на файлы, а не на каталог целиком.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md`, `DECISIONS.md`,
  `KNOWN_ISSUES.md` и `ROADMAP.md` обновлены.
- `./scripts/check`, `niri validate` и `git diff --check` проходят.
- Коммит `b79d893 feat(control-center): add sound page with PipeWire service`.

**Не закончено / ограничения:**
- На VM по одному sink/source: переключение default между несколькими
  устройствами вживую не проверялось.
- QML по-прежнему не проверяется в CI.
- Bluetooth остаётся заглушкой: BlueZ не установлен.

**Следующий шаг:**
- `NetworkService` и страница «Сеть» на `Quickshell.Networking`, затем
  Bluetooth (после установки BlueZ с разрешения) и Display поверх niri IPC.

## 2026-12-13 — Control Center: каркас и страница «Система»

**Цель:** начать Control Center на Quickshell + QML: окно, навигация по всем
разделам, тема Ash и первый вертикальный срез без рискованных системных
изменений.

**Сделано:**
- `packages/profiles/desktop.txt`: добавлен `quickshell`; пакет также внесён в
  снимок `packages/packages.txt`, README (состав, stow, зависимости).
- `configs/quickshell/.config/quickshell/control-center/`: `shell.qml`,
  `theme/Theme.qml` (цвета из `palette.toml`, Departure Mono), `ui/` (Sidebar,
  NavItem, PageHeader, SettingsCard, InfoRow, Divider, SystemPage,
  PlaceholderPage, ControlCenterContent), `services/SystemService.qml`.
- `SystemService` читает `/etc/os-release`, `/proc` и `niri --version`, считает
  uptime. Страница «Система» показывает устройство, ОС и сеанс; остальные
  11 разделов — заглушки с планируемыми сервисами и возможностями.
- Sidebar: 12 разделов с иконками, активный пункт и hover-подсветка.
- `configs/niri/.../config.kdl`: `Mod+Shift+S` вызывает
  `scripts/control-center`; `Esc` закрывает окно.
- `scripts/control-center`: ищет окно `Ash Control Center` через
  `niri msg --json windows`, фокусирует существующее или запускает
  `qs -c control-center`.
- `scripts/check`: добавлен `sh -n scripts/control-center`;
  `scripts/palette-check`: `Theme.qml` включён в проверяемые файлы.
- README: раздел «Control Center» с архитектурой UI/Service/System, запуском,
  Esc и фокусом существующего окна.
- Проверено вживую на VM: окно, навигация, данные, hover, «Версия ОС» =
  `rolling`, Esc, повторный `Mod+Shift+S` без дублей; `./scripts/check`,
  `niri validate` и `git diff --check` проходят.
- `quickshell` 0.3.2 установлен из `extra` с разрешения пользователя;
  подтянут Qt 6.12.1.
- Коммиты: `7ea1b9a feat(control-center): add Quickshell settings shell with
  system page`; запись в памяти — отдельным коммитом.

**Не закончено / ограничения:**
- `extra/quickshell` собран против Qt 6.12.0, система на Qt 6.12.1: при запуске
  печатается предупреждение о возможных падениях. Нужна пересборка пакета или
  `quickshell-git`.
- QML не проверяется в CI: Quickshell отсутствует в Arch-контейнере.
- BlueZ/`bluez-utils` не установлены, раздел Bluetooth остаётся заглушкой.
- Реализована только страница «Система».

**Следующий шаг:**
- `AudioService` на `Quickshell.Services.Pipewire`: устройства вывода,
  громкость, mute и микрофон. Затем NetworkService, BluetoothService и
  DisplayService поверх niri IPC.

## 2026-12-13 — вывод установщика переведён на английский

**Цель:** убрать битые глифы в TTY: консольный шрифт по умолчанию не содержит
кириллицы, поэтому русские заголовки установщика отображались повреждёнными.

**Сделано:**
- `install.sh`, `scripts/check`, `scripts/palette-check` и
  `modules/ash-theme/install-theme`: все пользовательские сообщения и справка
  переведены на английский; комментарии в установщике тоже.
- `scripts/check`: шаг «Installer output» запрещает non-ASCII в `install.sh`,
  `scripts/check` и `install-theme`, чтобы регрессия не прошла CI.
- `show_plan` явно пишет, что необязательные пакеты (включая VSCodium) не
  включены, и подсказывает `--with optional`.
- При отсутствии `codium` сообщение подсказывает optional; для VirtualBox
  добавлены подсказка про View → Auto-resize Guest Display и предупреждение,
  если `vboxservice` не активен.
- README: отмечено, почему вывод установщика на английском.
- Проверены `bash -n install.sh`, `./scripts/check`, dry-run `vm`, `--help` и
  сообщения об ошибках; `git diff --check` чист.
- Коммит `2faed65 fix(install): output English and clarify VM setup`.

**Не закончено:**
- Реальная установка после перевода не повторялась; логика не менялась,
  кроме новых подсказок.

**Следующий шаг:**
- При следующем запуске на VM убедиться, что в TTY нет битых символов, и
  проверить авторазмер экрана при включённом Auto-resize Guest Display.

## 2026-12-13 — установщик и профили пакетов

**Цель:** автоматизировать установку dotfiles и разложить зависимости по
профилям, не привязывая установщик к снимку текущей машины.

**Сделано:**
- `packages/profiles/`: `core`, `desktop`, `vm`, `laptop`, `optional`,
  `optional-aur`, `aur`; `desktop`/`vm`/`laptop` складываются из `core`;
  `auto` выбирает `vm` только в VirtualBox (`oracle`), иначе `desktop`.
- `install.sh`: идемпотентные этапы `packages`/`aur`/`stow`/`shell`/`fonts`/
  `modules`/`theme`/`verify`, `--dry-run`, `--skip`, `--with optional`,
  `--backup-conflicts`, `--uninstall`, `--verify-only`, `--yes`, логи и lock
  в `~/.local/state/dotfiles/`.
- stow: `--no-folding --restow`, конфликты по умолчанию останавливают
  установку; backup сохраняет файлы в state-каталог. `--adopt` не используется.
- `--uninstall` удаляет ссылки, модуль gtklock и тему `Ash`, но не пакеты и
  не login shell. Модуль ставится только при совместимой версии gtklock;
  тема — только если найден `codium`.
- README: структура, быстрый старт, профили, состав пакетов, проверки,
  обновление; `packages/optional-packages.txt` синхронизирован с профилями.
- `scripts/check` проверяет `bash -n install.sh`.
- `fish_variables` исключён из stow через `configs/fish/.stow-local-ignore`;
  существующая ссылка на текущей машине заменена обычным файлом.
- Проверены `bash -n`, `--help`, dry-run `core`/`vm`/`laptop`/`optional`,
  dry-run без `stow` и без AUR-помощника, повторная установка в temp-HOME,
  `--uninstall`, конфликт без backup и с `--backup-conflicts`, `--verify-only`,
  некорректные аргументы, `scripts/check`, `niri validate`, stow dry-run и
  `git diff --check`. Пакеты, `sudo`, `chsh`, модуль и тема в тестах не
  устанавливались.
- Коммиты `e54a0ed feat: add installer with package profiles` и
  `3018c2b feat(niri): bind Mod+B to Firefox`; документация обновлена
  отдельным коммитом.

**Не закончено:**
- Нет прогона на чистой Arch VM с реальными `pacman`/AUR, `chsh`, установкой
  модуля gtklock и темы `Ash`.
- CI пока проверяет только синтаксис установщика, без smoke-теста dry-run.

**Следующий шаг:**
- Пройти `./install.sh` на чистой VM или отдельном пользователе, записать
  расхождения и поправить README/скрипт.

## 2026-12-12 — единая проверка и CI

**Цель:** автоматизировать проверки и не пускать расхождения в `main`.

**Сделано:**
- `scripts/check`: палитра, TOML/JSON, синтаксис sh/bash/fish/Python,
  сборка `modules/gtklock` и `modules/waybar` с очисткой артефактов.
- `.github/workflows/check.yml`: те же проверки в `archlinux:latest` на push
  в `main`, pull request и ручной запуск; без секретов.
- README: разделы «Структура» и «Проверки», состав зависимостей для скрипта.
- Проверены успешный прогон, повторный запуск и негативные сценарии
  (битые палитра, JSON, shell); артефакты после проверки не остаются.
- Коммит `6af4737 feat: add unified check script and CI` влит в `main` и
  запушен.

**Не закончено:**
- Runtime-проверки (`niri validate`, `fuzzel --check`, MIME) и stow dry-run
  в CI не входят — нужна графическая сессия или отдельный подход.

**Следующий шаг:**
- Спроектировать `install.sh` либо расширить проверки на runtime/stow.

## 2026-12-12 — память перенесена в git

**Цель:** сделать `.ai/` частью репозитория.

**Сделано:**
- `.ai/` убрана из `.gitignore`; файлы памяти добавлены в git.
- Решение зафиксировано в `DECISIONS.md`; `CONTEXT.md`, `ROADMAP.md` и
  `KNOWN_ISSUES.md` обновлены.

**Следующий шаг:**
- Добавить `scripts/check` и GitHub Actions.

## 2026-12-12 — зависимости приведены к окружению

**Цель:** убрать из конфигов ссылки на отсутствующие программы без установки
новых пакетов.

**Сделано:**
- `configs/mimeapps/.config/mimeapps.list`: `zen.desktop` → `firefox.desktop`;
  `gio mime` подтверждает Firefox для `https` и `text/html`.
- `configs/fuzzel/.config/fuzzel/fuzzel.ini`: `Papirus-Dark` → `Adwaita`
  (тема наследует `hicolor`, `fuzzel --check` проходит).
- `configs/niri/.config/niri/config.kdl`: удалены бинды
  `XF86MonBrightnessUp/Down`; на текущей VM нет `/sys/class/backlight` и
  `brightnessctl`.
- `configs/waybar/.config/waybar/config.jsonc` и `style.css`: удалён модуль
  `power-profiles-daemon` и его CSS-селектор.
- `README.md`: обновлены список зависимостей и раздел «Что не хранится».
- Проверены `niri validate`, JSON, `fuzzel --check`, `palette-check` и stow
  dry-run; Waybar перезагружен через `SIGUSR2` и остался запущен.
- Коммит `5ea1b38 fix: align configs with installed dependencies` влит в
  `main` и запушен.

**Не закончено:**
- Нет единого скрипта проверок и CI; проверки по-прежнему запускаются вручную.

**Следующий шаг:**
- Добавить `scripts/check` (палитра, JSON/TOML, shell, сборка модулей) или
  сразу GitHub Actions, затем переходить к проектированию `install.sh`.

## 2026-12-12 — инициализация памяти проекта

**Цель:** восстановить контекст после перерыва и завести `.ai/`.

**Сделано:**
- Проведён аудит репозитория: структура, конфиги, скрипты, модули, списки
  пакетов, git log, запущенные процессы, stow-ссылки, версии программ.
- Созданы `.ai/CONTEXT.md`, `ARCHITECTURE.md`, `DECISIONS.md`, `ROADMAP.md`,
  `SESSION_LOG.md`, `KNOWN_ISSUES.md`.
- `.ai/` добавлена в `.gitignore`; файлы памяти остаются локальными и в git
  не попадают (выбор пользователя). Коммит `f7ff395 chore: ignore local .ai
  memory` влит в `main` и запушен.
- Сверены записи с кодом: `palette-check` проходит, модули собираются,
  установленный модуль gtklock совпадает со сборкой, тема `Ash` установлена.
- Зафиксированы расхождения: отсутствуют `brightnessctl`,
  `power-profiles-daemon`, `papirus-icon-theme`, `zen-browser`; нет CI и
  `install.sh`.

**Не закончено:**
- Не решено, что делать с отсутствующими зависимостями: устанавливать или
  менять конфиги.
- Нет автоматической проверки, объединяющей палитру, JSON/TOML и сборку.

**Следующий шаг:**
- Согласовать с пользователем план из `.ai/ROADMAP.md`; первым делом —
  привести зависимости и конфиги в соответствие (установить недостающее или
  заменить ссылки), затем автоматизировать проверки.

## История до появления памяти (восстановлено по git log)

- **2026-12-07:** первый коммит; niri, waybar, fish, alacritty; единая
  палитра, ANSI-цвета, рамка фокуса.
- **2026-12-08:** переработка Waybar, слайдер громкости, Departure Mono.
- **2026-12-09:** шрифт во всех приложениях; переход с swaylock на gtklock;
  тема gtklock; модуль с пользователем и раскладкой; nwg-bar через niri IPC.
- **2026-12-10:** nwg-bar в палитре; календарь Waybar; обои и шрифт в
  `assets`; `--no-folding`; чистка niri.
- **2026-12-11:** `PALETTE.md` и `palette-check`; тема VSCodium `Ash`;
  удаление bash-конфига; MIT; документация fish/niri; категории зависимостей.
- **2026-12-12:** реструктуризация репозитория; списки пакетов; раздельная
  сборка gtklock; фикс центрирования календаря; `palette.toml` как источник.
