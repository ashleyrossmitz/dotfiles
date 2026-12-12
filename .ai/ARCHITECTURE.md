# Архитектура

Обновлено: 2026-12-12

## Слои

Репозиторий разделён на пять слоёв. Верхние слои используют нижние, но не
наоборот: конфиги не содержат исходников, а модули не разворачиваются через
stow.

| Слой | Где | Назначение |
| --- | --- | --- |
| 1. Зависимости | `packages/*.txt` | официальные, AUR и необязательные пакеты |
| 2. Конфиги | `configs/<app>/` | dotfiles, повторяющие структуру `~` для stow |
| 3. Внешний вид | `palette.toml`, `PALETTE.md`, `assets/`, `configs/fontconfig`, `modules/ash-theme` | цвета, шрифт, обои, тема VSCodium |
| 4. Локальный код | `modules/gtklock`, `modules/waybar`, `scripts/` | расширения и утилиты, собираемые отдельно |
| 5. Развёртывание | `README.md`, `.github/workflows/check.yml`, будущий `install.sh` | установка, проверки, восстановление окружения |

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

- `packages.txt` — `pacman -Qqen`; `aur-packages.txt` — `pacman -Qqem`;
  `optional-packages.txt` ведётся вручную.
- После установки/удаления пакетов списки перегенерируются.
- Аппаратно-зависимые пакеты (`linux`, `linux-firmware`, `grub`,
  `efibootmgr`, `btrfs-progs`, `virtualbox-guest-utils`) отмечены в README;
  в будущем их стоит вынести в отдельный профиль.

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

- Не добавлять `install.sh` и автогенерацию конфигов без прямой просьбы.
- Не складывать исходники и бинарники в `configs/`.
- Не добавлять зависимости, не обновив `packages/*.txt` и README.
- Не коммитить секреты, ключи, токены и машинное состояние.
- Не хардкодить имя пользователя, хост и абсолютные домашние пути.

## Задел на дистрибутив

Архитектура должна позволить позже добавить установщик и профили, не
переписывая конфиги:

- профили пакетов (база, рабочий стол, VM, ноутбук);
- идемпотентный `install.sh` поверх `pacman`/AUR и stow;
- менеджер тем, читающий `palette.toml`;
- отдельные файлы для аппаратной специфики;
- расширение проверок (runtime, stow, установка с нуля) и документированные
  обновления.

Это идеи на будущее; реализовывать их без отдельной задачи не нужно.
