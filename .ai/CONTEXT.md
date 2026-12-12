# Контекст проекта

Обновлено: 2026-12-12
Репозиторий: `~/dotfiles` (`git@github.com:ashleyrossmitz/dotfiles.git`), ветка `main`.
Память: `.ai/` версионируется в git и доступна после клонирования.

## Что это

Личные dotfiles для Arch Linux с оконным менеджером niri (Wayland). Репозиторий
служит и рабочим конфигом, и заготовкой будущего дистрибутива: конфиги
разложены по слоям, зависимости вынесены в списки, цвета — в машиночитаемую
палитру. Установщика `install.sh` пока нет.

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
- Шрифт: Departure Mono 1.500, глобально через Fontconfig.
- Утилиты: Python 3.14.10 (`tomllib`), GNU Stow 2.4.1, git, make, gcc.

## Структура

```text
.github/         GitHub Actions
configs/<app>/   stow-пакеты, повторяют ~/.config и ~/.gitconfig
assets/          stow-пакет: шрифт, лицензия OFL, обои
modules/         исходники локальных расширений (не stow)
  gtklock/       C-модуль для экрана блокировки
  waybar/        C-календарь на GTK 3 / gtk-layer-shell
  ash-theme/     тема VSCodium и сборщик VSIX
scripts/         утилиты (не stow)
  check          единая проверка репозитория
  palette-check  проверка палитры и конфигов
  calendar-popup запуск/сборка календаря
packages/        packages.txt, aur-packages.txt, optional-packages.txt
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

## Развёртывание

```bash
cd ~/dotfiles
stow -d configs --no-folding -v -t ~ alacritty fish fontconfig fuzzel git \
  gtklock mako mimeapps niri nwg-bar vscodium waybar xdg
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
sh/bash/fish/Python, собирает оба модуля и удаляет артефакты. Те же проверки
запускаются в GitHub Actions (`.github/workflows/check.yml`) на
Arch-контейнере. Для запуска нужны Python 3.11+, fish, gcc, make, pkg-config,
gtk3 и gtk-layer-shell.

Дополнительно вручную: `./modules/ash-theme/install-theme` после правок темы,
stow dry-run и `git diff --check`. `scripts/palette-check` можно запускать
отдельно для быстрой проверки цветов.

## Текущее состояние (2026-12-12)

- `main` синхронизирован с `origin/main`; рабочее дерево чистое.
- Niri, waybar, mako, swaybg запущены; 21 stow-ссылка, битых нет.
- `./scripts/check` проходит: палитра (14 цветов, 16 ANSI-слотов), TOML/JSON,
  синтаксис и сборка модулей.
- GitHub Actions (`check.yml`) запускает те же проверки в Arch-контейнере.
- Установленный `/usr/lib/gtklock/gtklock-info.so` совпадает с текущей
  сборкой; тема `local.ash-theme@1.0.0` установлена.
- Пакеты в `packages/packages.txt` и `packages/aur-packages.txt` совпадают с
  `pacman -Qqen` / `pacman -Qqem`.
- Зависимости приведены в соответствие с окружением: браузер — Firefox,
  Fuzzel использует Adwaita, бинды яркости и модуль профиля питания удалены
  (на текущей VM нет backlight). `install.sh` пока нет; см.
  `.ai/KNOWN_ISSUES.md`.

## Где искать детали

- `.ai/ARCHITECTURE.md` — слои, модули, потоки, правила размещения.
- `.ai/DECISIONS.md` — журнал решений и отвергнутые варианты.
- `.ai/ROADMAP.md` — сделано, дальше, путь к дистрибутиву.
- `.ai/SESSION_LOG.md` — журнал сессий и следующий шаг.
- `.ai/KNOWN_ISSUES.md` — баги, техдолг, намеренные странности.
- `README.md` — пользовательская документация; `PALETTE.md` — палитра.
