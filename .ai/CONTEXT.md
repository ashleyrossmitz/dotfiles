# Контекст проекта

Обновлено: 2026-12-14
Репозиторий: `~/dotfiles` (`git@github.com:ashleyrossmitz/dotfiles.git`), ветка `main`.
Память: `.ai/` версионируется в git и доступна после клонирования.

## Что это

Личные dotfiles для Arch Linux с оконным менеджером niri (Wayland). Репозиторий
служит и рабочим конфигом, и заготовкой будущего дистрибутива: конфиги
разложены по слоям, зависимости вынесены в профили, цвета — в машиночитаемую
палитру. `install.sh` ставит пакеты по профилю, разворачивает конфиги через
stow и собирает локальные модули; ручной порядок остаётся в README.

## Стек

- ОС: Arch Linux, ядро 7.3.7-arch1-1; текущая машина — VirtualBox guest
  (`systemd-detect-virt` = `oracle`).
- WM: niri 26.04; Wayland, без дисплейного менеджера.
- Панель: waybar-git 0.16.0 (AUR), конфиг в `configs/waybar`.
- Терминал: alacritty 0.17.0; shell: fish 4.9.3 (login shell).
- Лаунчер: fuzzel 1.15.0; уведомления: mako 1.11.0; обои: swaybg.
- Блокировка: gtklock 5.0.1 (бинарник сообщает 5.0.0) + локальный модуль.
- Браузер: Firefox; меню питания: nwg-bar; редактор: VSCodium 1.143.17232
  с темой `Ash`.
- Control Center: Quickshell 0.3.2 + Qt 6.12.1, QML; открывается по `Mod+Shift+S`.
- Шрифт: Departure Mono 1.500, глобально через Fontconfig.
- Утилиты: Python 3.14.10 (`tomllib`), GNU Stow 2.4.1, git, make, gcc.

## Структура

```text
.github/         GitHub Actions
configs/<app>/   stow-пакеты, повторяют ~/.config и ~/.gitconfig
configs/quickshell/ Control Center на Quickshell + QML (stow)
assets/          stow-пакет: шрифт, лицензия OFL, обои
modules/         исходники локальных расширений (не stow)
  gtklock/       C-модуль для экрана блокировки
  waybar/        C-календарь на GTK 3 / gtk-layer-shell
  ash-theme/     тема VSCodium и сборщик VSIX
scripts/         утилиты (не stow)
  check          единая проверка репозитория
  palette-check  проверка палитры и конфигов
  calendar-popup запуск/сборка календаря
  control-center запуск/фокус Control Center
packages/
  packages.txt, aur-packages.txt  снимки pacman для аудита
  optional-packages.txt           необязательные для ручной установки
  profiles/                       профили install.sh
install.sh       установка пакетов, конфигов, shell и модулей
palette.toml     машиночитаемый источник цветов
PALETTE.md       документация палитры
README.md        установка, состав, проверки
```

Подробнее о слоях и правилах — `.ai/ARCHITECTURE.md`.

## Как запускается

1. Вход на TTY1: fish как login shell.
2. `configs/fish/.config/fish/config.fish` при `status is-login`, пустом
   `WAYLAND_DISPLAY`, `XDG_VTNR=1` и пустом `NIRI_AUTOSTART` выполняет
   `exec niri-session`.
3. `niri-session` поднимает systemd user-сервис niri и D-Bus.
4. niri из `configs/niri/.config/niri/config.kdl` запускает `waybar`, `swaybg`
   с `$HOME/Pictures/Wallpapers/lain-wallpaper.png` и `mako`.
5. Waybar по клику на часы вызывает `scripts/calendar-popup`; при изменении
   исходника скрипт собирает бинарник в `$XDG_CACHE_HOME/waybar-calendar/`.
6. nwg-bar по кнопке питания; Lock запускает gtklock, Logout — `niri msg
   action quit`, Reboot/Shutdown — `systemctl`.
7. `Mod+Shift+S` вызывает `scripts/control-center`: скрипт ищет окно
   `Ash Control Center` через `niri msg --json windows`, фокусирует его или
   запускает `qs -c control-center`; `Esc` закрывает окно.

## Развёртывание

Автоматически:

```bash
cd ~/dotfiles
./install.sh --dry-run
./install.sh
```

`install.sh` читает профили `packages/profiles/`, ставит официальные и AUR-пакеты,
разворачивает `configs/*` и `assets` через `stow --no-folding --restow`, меняет
login shell на fish, обновляет кэш шрифтов, собирает и устанавливает модуль
gtklock и ставит тему `Ash`, если найден `codium`. Профили складываются:
`desktop` = `core` + `desktop`, `vm`/`laptop` = `desktop` + соответствующий
профиль; `auto` выбирает `vm` в VirtualBox (`systemd-detect-virt` = `oracle`),
иначе `desktop`. `--with optional` добавляет `optional`/`optional-aur`.

Конфликты stow по умолчанию останавливают установку; `--backup-conflicts`
переносит мешающие файлы в `~/.local/state/dotfiles/backups/`. `--uninstall`
удаляет ссылки, модуль и тему, но не пакеты и не login shell. `--verify-only`
запускает проверки без изменений. Логи и lock-файл лежат в
`~/.local/state/dotfiles/`.

Вручную (если установщик не подходит):

```bash
cd ~/dotfiles
stow -d configs --no-folding -v -t ~ alacritty fish fontconfig fuzzel git \
  gtklock mako mimeapps niri nwg-bar quickshell vscodium waybar xdg
stow --no-folding -v -t ~ assets
chsh -s /usr/bin/fish
fc-cache -f
```

`--no-folding` обязателен: иначе stow может заменить `~/.local` или
`~/Pictures` симлинками на репозиторий. `modules/` и `scripts/` через stow не
устанавливаются.

## Проверки

Единая проверка перед коммитом:

```bash
./scripts/check
```

Скрипт проверяет палитру и `PALETTE.md`, TOML/JSON, синтаксис
sh/bash/fish/Python (включая `install.sh`), собирает оба модуля и удаляет
артефакты. Те же проверки запускаются в GitHub Actions
(`.github/workflows/check.yml`) на Arch-контейнере. Для запуска нужны Python
3.11+, fish, gcc, make, pkg-config, gtk3 и gtk-layer-shell. QML-файлы пока не
проверяются автоматически: `quickshell` отсутствует в CI-контейнере.

Дополнительно вручную: `./install.sh --dry-run`, `./install.sh --verify-only`,
stow dry-run и `git diff --check`. `scripts/palette-check` можно запускать
отдельно для быстрой проверки цветов.

## Текущее состояние (2026-12-15)

- `install.sh` реализован: профили `core`/`desktop`/`vm`/`laptop`,
  `optional`/`optional-aur`, `auto`, `--dry-run`, `--skip`, `--with optional`,
  `--backup-conflicts`, `--uninstall`, `--verify-only`, логи и lock.
- Все пользовательские сообщения установщика и проверок — на английском:
  консольный шрифт по умолчанию не содержит кириллицы, и русский вывод в TTY
  ломался.
  `scripts/check` запрещает non-ASCII в `install.sh`, `scripts/check` и
  `modules/ash-theme/install-theme`.
- README обновлён: структура, быстрый старт, профили, состав пакетов,
  проверки; `packages/optional-packages.txt` синхронизирован с профилями.
- `scripts/check` проверяет синтаксис `install.sh`; CI запускает те же
  проверки в Arch-контейнере.
- `fish_variables` исключён из stow через `configs/fish/.stow-local-ignore`;
  локальная ссылка заменена обычным файлом с сохранением содержимого.
- Установщик прошёл реальную установку на Arch VM с профилем `vm`: пакеты,
  AUR, stow, `chsh`, модуль gtklock и проверки выполнены успешно.
- Необязательные пакеты, включая VSCodium, по умолчанию не ставятся:
  для них нужен `--with optional`; тема `Ash` ставится только при наличии
  `codium`.
- Control Center на Quickshell + QML: окно с боковой навигацией по 12 разделам,
  рабочие страницы «Система», «Звук», «Дисплей» и «Сеть», остальные — заглушки.
  UI не вызывает `nmcli`, `pactl`, `wpctl` или `niri msg`: системные данные
  читает `SystemService` (`/etc/os-release`, `/proc`, `niri --version`), звук —
  `AudioService` (`Quickshell.Services.Pipewire`), сеть — `NetworkService`
  (`Quickshell.Networking`), дисплей — `DisplayService` (JSON IPC niri).
- `AudioService` показывает устройства вывода/ввода, громкость, mute и выбор
  основного устройства. Громкость и mute доступны только у привязанных узлов,
  поэтому сервис держит `PwObjectTracker` для текущих default sink/source;
  без него `ready`, `volume`, `muted` и `volumes` остаются пустыми. Выбор
  устройства выполняется через `Pipewire.preferredDefaultAudioSink/Source`.
- `NetworkService` показывает состояние подключения и интерфейс, выводит
  профиль, скорость и MAC для Ethernet, управляет подключением/отключением,
  включает Wi-Fi и сканирует сети только при открытой странице. Пароль Wi-Fi
  запрашивается сразу для новых WPA-PSK/WPA2-PSK/SAE сетей, а для сохранённых —
  после `connectionFailed` с `NoSecrets` или `WifiClientDisconnected`, и
  передаётся через `WifiNetwork.connectWithPsk()`; открытые и сохранённые сети
  подключаются через `connect()`. Бэкенд NetworkManager инициализируется
  лениво, поэтому `ControlCenterContent` вызывает `NetworkService.warmUp()`
  при старте.
- Wi-Fi на текущей VM не проверен: адаптера нет. Проводная часть страницы
  «Сеть» проверена вживую, включая отключение/подключение Ethernet и кнопку
  «Проверить».
- `DisplayService` получает список мониторов, режимов и логических позиций
  через `niri msg --json outputs`. Страница «Дисплей» показывает текущий режим,
  разрешение, частоту, масштаб, ориентацию, VRR и сведения о мониторе;
  изменения применяются через `niri msg output` и действуют до перезапуска
  niri или перезагрузки конфигурации. Сверху страницы — интерактивная схема
  расположения: мониторы перетаскиваются мышью, выбранный монитор подсвечен и
  его настройки показаны ниже, кнопка «Идентифицировать» показывает крупные
  номера на каждом физическом мониторе, кнопка «Применить» отправляет новые
  позиции. Список разрешений
  прокручивается внутри карточки; частота привязана к выбранному разрешению.
- Тема Control Center берёт цвета из `palette.toml` через `Theme.qml`
  (проверяется `palette-check`); шрифт — Departure Mono.
- `quickshell` добавлен в профиль `desktop` и снимок `packages.txt`; README,
  обе stow-команды и зависимости обновлены.
- Проверено вживую: запуск `qs -c control-center`, окно и навигация, данные
  страницы «Система», громкость, mute и устройства на странице «Звук», Ethernet
  на странице «Сеть», смена разрешения/частоты/масштаба/ориентации и
  положения монитора на странице «Дисплей», hover, закрытие по `Esc`,
  повторный `Mod+Shift+S` без второго окна. Схема из двух мониторов
  проверена на макете. `scripts/check` и `niri validate` проходят.
- Ограничение: `extra/quickshell` собран против Qt 6.12.0, система обновлена
  до 6.12.1, поэтому при запуске печатается предупреждение о возможных
  падениях. Пакет нужно пересобрать после обновления Qt.
- `main` синхронизирован с `origin/main`; изменения установщика влиты и
  запушены.

## Где искать детали

- `.ai/ARCHITECTURE.md` — слои, модули, потоки, правила размещения.
- `.ai/DECISIONS.md` — журнал решений и отвергнутые варианты.
- `.ai/ROADMAP.md` — сделано, дальше, путь к дистрибутиву.
- `.ai/SESSION_LOG.md` — журнал сессий и следующий шаг.
- `.ai/KNOWN_ISSUES.md` — баги, техдолг, намеренные странности.
- `README.md` — пользовательская документация; `PALETTE.md` — палитра.
