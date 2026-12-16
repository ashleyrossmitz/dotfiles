# Архитектура

Обновлено: 2026-12-14

## Слои

Репозиторий разделён на пять слоёв. Верхние слои используют нижние, но не
наоборот: конфиги не содержат исходников, а модули не разворачиваются через
stow.

| Слой | Где | Назначение |
| --- | --- | --- |
| 1. Зависимости | `packages/profiles/`, `packages/*.txt` | профили установщика и снимки пакетов |
| 2. Конфиги | `configs/<app>/` | dotfiles, повторяющие структуру `~` для stow |
| 3. Внешний вид | `palette.toml`, `PALETTE.md`, `assets/`, `configs/fontconfig`, `modules/ash-theme` | цвета, шрифт, обои, тема VSCodium |
| 4. Локальный код | `modules/gtklock`, `modules/waybar`, `scripts/` | расширения и утилиты, собираемые отдельно |
| 5. Развёртывание | `install.sh`, `README.md`, `.github/workflows/check.yml` | установка, проверки, восстановление окружения |

## Потоки

### Запуск сессии

```text
TTY1 -> fish (login)
     -> niri-session
     -> systemd user niri.service + D-Bus
     -> niri
        -> waybar
        -> swaybg ($HOME/Pictures/Wallpapers/lain-wallpaper.png)
        -> mako
```

Дисплейного менеджера нет. Условия автозапуска: `status is-login`, пустой
`WAYLAND_DISPLAY`, `XDG_VTNR=1`, пустой `NIRI_AUTOSTART`. На других TTY и
внутри уже запущенной сессии niri не стартует.

### Установка

```text
install.sh
  -> разбор аргументов; auto: VirtualBox -> vm, иначе desktop
  -> preflight: Arch Linux, не root, нужные команды
  -> профили: core + desktop + (vm|laptop); optional при --with
  -> проверка AUR-помощника (yay/paru)
  -> план и подтверждение (--yes для неинтерактивного запуска)
  -> sudo pacman -S --needed; AUR-помощник -S --needed
  -> stow -n -> конфликты: остановка или backup
  -> stow --no-folding --restow для configs/* и assets
  -> chsh -s /usr/bin/fish; fc-cache -f
  -> make/install gtklock; тема Ash, если найден codium
  -> scripts/check, niri validate, проверка stow
```

`install.sh` идемпотентен: повторный запуск переприменяет stow и пропускает уже
установленный модуль/тему. `--dry-run` печатает команды и не меняет систему;
при отсутствии `stow` или AUR-помощника dry-run продолжает план с
предупреждением, реальный запуск завершается ошибкой. `--skip` отключает
отдельные этапы, `--uninstall` удаляет stow-ссылки, модуль и тему, но не
пакеты и не login shell, `--verify-only` запускает только проверки. Логи,
lock-файл и резервные копии конфликтов лежат в `~/.local/state/dotfiles/`.

### Палитра

```text
palette.toml  --(ручное использование)-->  configs/*, modules/ash-theme
      |                                            |
      |                                            v
      +-----> scripts/palette-check <---- PALETTE.md (документация)
```

`palette.toml` — единственный источник значений. Конфиги содержат обычные
hex-значения, а `palette-check` проверяет, что каждый цвет в проверяемых
файлах есть в палитре, а ключевые роли совпадают с токенами. `PALETTE.md`
разбирается только для проверки синхронности таблиц; программы не обязаны
читать Markdown.

Проверяются: Alacritty, Niri, Waybar, календарь Waybar, Fuzzel, nwg-bar,
gtklock, Mako и тема `Ash` для VSCodium. Fish не проверяется: он использует
имена ANSI-цветов терминала. Генерации конфигов из палитры пока нет.

### Control Center

```text
Mod+Shift+S -> scripts/control-center
            -> niri msg --json windows (focus existing)
            -> qs -c control-center
               -> shell.qml: FloatingWindow + Esc
               -> ui/: Sidebar, 12 sections, pages
               -> services/: QML singletons
                  SystemService  -> /etc/os-release, /proc, niri --version
                  AudioService   -> Quickshell.Services.Pipewire
                  NetworkService -> Quickshell.Networking
                  DisplayService -> niri msg --json outputs / niri msg output
```

UI-слой только показывает состояние и вызывает методы сервисов. Страницы не
запускают `nmcli`, `pactl`, `wpctl` или `niri msg` и не разбирают их вывод.
`SystemService` читает файлы и версию niri; `AudioService` фильтрует
`Pipewire.nodes` по аудиоузлам, держит текущие default sink/source в
`PwObjectTracker` (иначе `volume`, `muted` и `ready` пусты), меняет громкость
и mute через `audio` узла, а основной вывод/ввод — через
`preferredDefaultAudioSink/Source`. `NetworkService` получает устройства и
сети из `Networking`, включает и выключает Wi-Fi, подключает Ethernet через
`Network.connect()/disconnect()` и запрашивает пароль Wi-Fi для новых
WPA-PSK/WPA2-PSK/SAE сетей сразу, а для сохранённых — после
`connectionFailed` с `NoSecrets` или `WifiClientDisconnected`. Бэкенд
NetworkManager создаётся при первом
обращении к `Networking`, поэтому `ControlCenterContent` вызывает
`NetworkService.warmUp()` при старте окна. Сканирование Wi-Fi включается
только пока открыта страница. `DisplayService` запускает
`niri msg --json outputs`, разбирает мониторы, режимы и логические позиции,
а изменения разрешения, частоты, масштаба, ориентации и положения применяет
через `niri msg output ...`; настройки niri при этом временные. Положение
меняется в интерактивной схеме: перетаскивание обновляет только черновик,
кнопка «Применить» отправляет позиции одним последовательным пакетом, после
чего сервис перечитывает выходы. Страница «Дисплей» показывает настройки
только выбранного монитора; выбор, номер и подсветка синхронизированы со
схемой, а кнопка «Идентифицировать» на 2,2 секунды показывает полноэкранные
номера на каждом мониторе через `DisplayIdentifyOverlay`. Страницы «Система», «Звук», «Дисплей» и «Сеть» рабочие; остальные
разделы показывают `PlaceholderPage`.

### Календарь Waybar

```text
клик по #clock
  -> scripts/calendar-popup
     -> при необходимости make -C modules/waybar
     -> $XDG_CACHE_HOME/waybar-calendar/waybar-calendar
        -> GTK 3 / gtk-layer-shell popup
```

Бинарник собирается по требованию, если исходник, Makefile или скрипт новее
кэша; в репозиторий он не попадает. `TOP_MARGIN 4` задаёт зазор сверху,
`CLOCK_OFFSET 8` компенсирует `margin-left: 8px` у `#clock` в Waybar, чтобы
центр календаря совпадал с центром часов.

### gtklock

```text
configs/gtklock/config.ini -> modules=gtklock-info.so
modules/gtklock/info-module.c
  -> make -> gtklock-info.so
  -> sudo make install -> /usr/lib/gtklock/gtklock-info.so
```

Модуль показывает имя пользователя и активную раскладку niri. Он собирается
от пользователя, устанавливается отдельной целью `make install` от root.
Версия API модуля — 5.0; совместимость с другими версиями gtklock не
заявлена. Конфиг загружает модуль по имени, без абсолютного пути.

### Тема VSCodium

```text
modules/ash-theme/theme/package.json
modules/ash-theme/theme/themes/ash-color-theme.json
  -> install-theme -> временный VSIX
  -> codium --install-extension --force
  -> local.ash-theme
```

Тема называется `Ash`, publisher — `local`. Цвета темы проверяются
`palette-check`. После изменения темы установку нужно повторить вручную.

### Шрифт

```text
assets/.local/share/fonts/DepartureMono-Regular.otf
  -> stow -> ~/.local/share/fonts/
  -> fc-cache -f
  -> configs/fontconfig/fonts.conf
     (prepend + strong для Departure Mono)
```

Fontconfig добавляет Departure Mono в начало списка для всех шаблонов, даже
если приложение запросило другое семейство. Исходные семейства остаются в
fallback для глифов, которых нет в Departure Mono. Отдельных настроек шрифта
GTK нет: семейство приходит из Fontconfig, размер — из системных настроек.

### Проверки

```text
scripts/check
  -> scripts/palette-check
  -> TOML/JSON
  -> sh/bash/fish + Python AST
  -> make modules/gtklock
  -> make modules/waybar
  -> make clean (trap EXIT)
```

`.github/workflows/check.yml` запускает тот же скрипт в контейнере
`archlinux:latest` на push в `main` и pull request. CI ставит только
сборочные зависимости и не использует секреты. Runtime-проверки
(`niri validate`, `fuzzel --check`, `gio mime`) остаются ручными.

## Границы и правила

### `configs/`

- Один подкаталог — один stow-пакет; путь внутри повторяет путь в `~`.
- Только конфиги приложений. Исходники, бинарники и скрипты здесь не лежат.
- Новый пакет добавляется в обе stow-команды README (установка и удаление).
- Приложение, у которого нет пакета, не добавляется «на будущее».

### `configs/quickshell`

- `control-center/ui/` — только представление: страницы, карточки, навигация.
  Страница не вызывает системные команды и не разбирает их вывод.
- `control-center/services/` — QML-синглтоны, которые знают о системе; новый
  раздел получает сервис с публичными свойствами и методами.
- `control-center/theme/` — colors from `palette.toml` and shared sizes; hex
  values are not duplicated in pages. `radius` and `radiusSmall` are 0
  because the Ash theme is square.
- Новый файл внутри `control-center` требует `stow --restow quickshell`:
  stow создаёт ссылки на существующие файлы, а не на каталог целиком.
- UI labels are English; technical names, commands and comments are also
  English.

### `assets/`

- Отдельный stow-пакет для шрифта, лицензии и обоев.
- Сторонние материалы сохраняют свои лицензии; MIT репозитория их не покрывает.
- Пути к обоям не должны быть абсолютными: используется `$HOME`.

### `modules/`

- Один модуль — одна папка с исходниками, `Makefile` и `.gitignore` для
  артефактов.
- Сборка не требует root; установка — отдельная цель/скрипт.
- Никаких `/home/<user>` и имени хоста: только `$HOME`, `$XDG_*` или
  системные пути.
- Модули не разворачиваются через stow и не попадают в `configs/`.

### `scripts/`

- Shebang, комментарий о назначении, `set -eu` (для POSIX sh) или
  `set -euo pipefail` (для bash).
- Скрипты идемпотентны, не ставят пакеты и не вызывают `sudo` без явной
  необходимости.
- Через stow не устанавливаются; вызываются из репозитория или по пути
  `$HOME/dotfiles/...`.
- `scripts/check` — единая точка входа для проверок; новые проверки
  добавляются в него, а не дублируются в CI.
- Новые утилиты сначала появляются здесь, а не в `configs/`.

### `packages/`

- Источник для установщика — `packages/profiles/*.txt`:
  `core`, `desktop`, `vm`, `laptop`, `optional`, `optional-aur`, `aur`.
- `desktop` = `core` + `desktop`; `vm` и `laptop` = `desktop` + свой профиль.
  `optional` подключается только через `--with optional`.
- `packages.txt` — снимок `pacman -Qqen`, `aur-packages.txt` — `pacman -Qqem`;
  установщик их не читает. `optional-packages.txt` синхронизируется с
  `profiles/optional*.txt` для ручной установки.
- Новый пакет добавляется в профиль, README и, если он установлен, в снимок.
- Ядро, загрузчик, firmware и systemd-сервисы не управляются установщиком:
  предполагается рабочая установка Arch.
- `yay` или `paru` — предпосылка для AUR; установщик не собирает помощник.
- `auto` выбирает `vm` только для VirtualBox: профиль `vm` содержит
  `virtualbox-guest-utils`, а другим гипервизорам нужны свои пакеты.

### `palette.toml` и `PALETTE.md`

- Новый цвет сначала добавляется в `palette.toml`, затем в таблицы
  `PALETTE.md`, затем используется в конфиге.
- Hex — в нижнем регистре, `#rrggbb`. Альфа-суффиксы допустимы только там,
  где этого требует формат (например, Fuzzel), но базовый цвет должен быть
  из палитры.
- Для ключевых мест `palette-check` проверяет не только наличие цвета, но и
  соответствие токену; при добавлении нового конфига проверка дополняется.
- Палитра — данные, а не шаблон: конфиги остаются нативными и читаемыми без
  генератора.

## Что не делать

- Не запускать `install.sh` от root: `sudo` вызывается только для отдельных
  команд, пакеты и модуль ставятся от имени пользователя.
- Не использовать `stow --adopt`: конфликты решаются вручную или через
  `--backup-conflicts`.
- Не добавлять в `install.sh` управление ядром, загрузчиком, firmware и
  systemd-сервисами.
- Не читать `packages.txt`/`aur-packages.txt` в установщике: это снимки, а не
  профили.
- Не складывать исходники и бинарники в `configs/`.
- Не добавлять зависимости, не обновив профили, снимки и README.
- Не коммитить секреты, ключи, токены и машинное состояние, включая
  `fish_variables`.
- Не хардкодить имя пользователя, хост и абсолютные домашние пути.

## Задел на дистрибутив

Установщик и профили уже есть; следующие шаги не переписывают конфиги:

- проверка установки с нуля на чистой Arch VM, включая AUR, `chsh` и модуль;
- менеджер тем, читающий `palette.toml`;
- отдельные файлы для аппаратной специфики (драйверы, питание, яркость);
- расширение проверок (runtime, stow, установка) и CI smoke-тест;
- первичная настройка пользователя и документация для дистрибутива.

Это идеи на будущее; реализовывать их без отдельной задачи не нужно.
