<div align="center">
# AshOS

Система на базе Arch Linux + Niri для ПК, собранная в ручную.

[![Arch Linux](https://img.shields.io/badge/Arch_Linux-0d0d0d?style=for-the-badge&logo=archlinux&logoColor=white)](#editions)
[![niri](https://img.shields.io/badge/niri-0d0d0d?style=for-the-badge&logo=niri&logoColor=white)](https://github.com/YaLTeR/niri)
</div>

# dotfiles

Личные конфигурационные файлы для Arch Linux с оконным менеджером
[niri](https://github.com/YaLTeR/niri) (Wayland).

## Скриншоты

<img src="Screenshots/home-page.png" alt="AshOS desctop" width="100%" />

<table>
  <tr>
    <td width="33%"><img src="Screenshots/fuzzel.png" alt="Homepage wuth fuzzel app" width="100%" /></td>
    <td width="33%"><img src="Screenshots/fast-fetch-with-cc.png" alt="Fastfetch" width="100%" /></td>
    <td width="33%"><img src="Screenshots/codium-theme.png" alt="Codium with Ash theme" width="100%" /></td>
  </tr>
</table>

## Структура

```text
dotfiles/
├── .github/     # CI-проверки
├── configs/     # конфигурации приложений (stow-пакеты)
├── modules/     # собственные расширения: gtklock, waybar, ash-theme
├── assets/      # шрифты, лицензии и обои (stow-пакет)
├── scripts/     # собственные утилиты
├── packages/    # снимки пакетов и профили установщика
│   └── profiles/
├── install.sh   # установка пакетов и конфигов
├── palette.toml # машиночитаемая палитра
├── PALETTE.md   # документация палитры
└── README.md
```

Конфигурации разворачиваются по схеме
[GNU Stow](https://www.gnu.org/software/stow/): каждый подкаталог `configs/`
повторяет структуру домашнего каталога (`~`), а `assets` — отдельный
stow-пакет для шрифтов, лицензий и обоев. Файлы подключаются символическими
ссылками, поэтому изменения, сделанные в `~`, сразу попадают в репозиторий.
`modules/` и `scripts/` через stow не устанавливаются: модули собираются
отдельно, а утилиты запускаются из репозитория. Установка пакетов, конфигов
и модулей выполняется скриптом `install.sh`.

## Состав

| Пакет        | Что настраивает                     | Пути в системе                                                     |
| ------------ | ----------------------------------- | ------------------------------------------------------------------ |
| `assets`     | шрифт, лицензия OFL и обои          | `~/.local/share/fonts/`, `~/.local/share/licenses/`, `~/Pictures/Wallpapers/` |
| `alacritty`  | терминал                            | `~/.config/alacritty/`                                             |
| `fish`       | fish (login shell)                  | `~/.config/fish/`                                                  |
| `fontconfig` | шрифт для всех приложений           | `~/.config/fontconfig/`                                            |
| `fuzzel`     | лаунчер приложений                  | `~/.config/fuzzel/`                                                |
| `git`        | настройки git                       | `~/.gitconfig`                                                     |
| `gtklock`    | экран блокировки                    | `~/.config/gtklock/`                                               |
| `mako`       | уведомления (цвета, шрифт)          | `~/.config/mako/`                                                  |
| `mimeapps`   | приложения по умолчанию             | `~/.config/mimeapps.list`                                          |
| `niri`       | оконный менеджер                    | `~/.config/niri/`                                                  |
| `nwg-bar`    | меню блокировки/выхода/питания      | `~/.config/nwg-bar/`                                               |
| `quickshell` | Control Center на Quickshell + QML  | `~/.config/quickshell/control-center/`                             |
| `vscodium`   | настройки VSCodium                  | `~/.config/VSCodium/User/settings.json`                            |
| `waybar`     | панель состояния                    | `~/.config/waybar/`                                                |
| `xdg`        | пользовательские каталоги XDG       | `~/.config/user-dirs.dirs`, `~/.config/user-dirs.locale`           |

## Установка

### Автоматически

Нужны Arch Linux, обычный пользователь с `sudo` и для профилей
`desktop`/`vm`/`laptop` — установленный AUR-помощник (`yay` или `paru`).
Запускать от root нельзя.

```bash
# HTTPS, не требует SSH-ключей
git clone https://github.com/ashleyrossmitz/dotfiles.git ~/dotfiles

# или по SSH, если ключи уже настроены
# git clone git@github.com:ashleyrossmitz/dotfiles.git ~/dotfiles

cd ~/dotfiles
./install.sh --dry-run
./install.sh
```

`install.sh` ставит пакеты по профилю, разворачивает `configs/*` и `assets`
через stow, делает fish login shell, обновляет кэш шрифтов, собирает модуль
gtklock, ставит тему `Ash` при наличии `codium` и запускает `scripts/check`.
Сообщения установщика выводятся на английском: консольный шрифт, который TTY
использует по умолчанию, не содержит кириллицы, из-за чего русские заголовки
ломаются.
Профили:

- `core` — git, stow, fish, python, base-devel;
- `desktop` — `core` + niri, Waybar, терминал и остальной рабочий стол;
- `vm` — `desktop` + `virtualbox-guest-utils`;
- `laptop` — `desktop` + будущие аппаратные пакеты (пока пусто);
- `auto` — `vm` в VirtualBox, иначе `desktop`.

Полезные варианты:

```bash
./install.sh --profile vm          # явный профиль
./install.sh --with optional       # cava, fastfetch, VSCodium, obsidian, orca и другие
./install.sh --skip packages,aur   # только конфиги, без установки пакетов
./install.sh --backup-conflicts    # сохранить мешающие файлы перед stow
./install.sh --verify-only         # только проверки и stow
./install.sh --uninstall           # убрать ссылки, модуль и тему
```

Конфликты stow по умолчанию останавливают установку. С
`--backup-conflicts` существующие файлы переносятся в
`~/.local/state/dotfiles/backups/`. Пакеты и login shell при `--uninstall`
не удаляются.

### Вручную

Если установщик не подходит, понадобится `stow`:

```bash
sudo pacman -S stow
```

Клонировать репозиторий и развернуть конфиги:

```bash
git clone https://github.com/ashleyrossmitz/dotfiles.git ~/dotfiles
cd ~/dotfiles
stow -d configs --no-folding -v -t ~ alacritty fish fontconfig fuzzel git gtklock mako mimeapps niri nwg-bar quickshell vscodium waybar xdg
stow --no-folding -v -t ~ assets
chsh -s /usr/bin/fish
fc-cache -f
```

`--no-folding` важен для чистой установки: без него stow может заменить
`~/.local` или `~/Pictures` целиком симлинками на репозиторий. `fc-cache -f`
обновляет кэш шрифтов после подключения Departure Mono. `chsh` делает fish
login shell; изменение вступит в силу после следующего входа. Без этого
автозапуск niri из `config.fish` не сработает.

Если какие-то файлы уже существуют, `stow` сообщит о конфликте. Удалите или
переместите их в резервную копию и повторите команду.

Удалить конфиги из домашнего каталога (сами файлы в репозитории останутся):

```bash
cd ~/dotfiles
stow -d configs -D --no-folding -v -t ~ alacritty fish fontconfig fuzzel git gtklock mako mimeapps niri nwg-bar vscodium waybar xdg
stow -D --no-folding -v -t ~ assets
fc-cache -f
```

## Вход в систему

`fish` — login shell пользователя (`/usr/bin/fish`). При входе на первую TTY
login-сессия fish запускает niri; отдельный дисплейный менеджер не используется.
Логика в `~/.config/fish/config.fish`:

```fish
if status is-login
    if test -z "$WAYLAND_DISPLAY"; and test "$XDG_VTNR" = 1; and test -z "$NIRI_AUTOSTART"
        set -x NIRI_AUTOSTART 1
        exec niri-session
    end
end
```

Условия проверяют, что это login-сессия fish, Wayland ещё не запущен, вход
выполнен на первой TTY (`XDG_VTNR=1`) и автозапуск не выполняется повторно.
После установки `NIRI_AUTOSTART=1` fish заменяет себя на `niri-session`.
`niri-session` импортирует окружение в systemd и D-Bus и запускает
пользовательский `niri.service`; после выхода из niri сессия завершается.
На других TTY и внутри уже запущенного niri автозапуск не срабатывает.

## Control Center

`configs/quickshell` содержит Control Center на Quickshell + QML. Он
открывается по `Mod+Shift+S` или вручную:

```bash
qs -c control-center
```

Архитектура разделена на три слоя:

- **UI Layer** — `ui/`: страницы, навигация, карточки и элементы управления;
  не запускает системные команды.
- **Service Layer** — `services/`: QML-синглтоны. `SystemService` уже читает
  сведения из `/etc/os-release` и `/proc`; `NetworkService`, `AudioService`,
  `BluetoothService` и `DisplayService` будут обёртками над
  `Quickshell.Networking`, `Quickshell.Services.Pipewire`,
  `Quickshell.Bluetooth` и niri IPC.
- **System Layer** — NetworkManager, BlueZ, PipeWire, niri, systemd и D-Bus.

Сейчас работает страница «Система», остальные разделы — заглушки с описанием
планируемых возможностей. UI не вызывает `nmcli`, `pactl` или `niri msg`:
это делают только сервисы. Пакет `quickshell` входит в профиль `desktop`.

Повторное нажатие `Mod+Shift+S` фокусирует уже открытое окно, а не создаёт
второе: `scripts/control-center` ищет окно через JSON IPC niri и запускает
Quickshell только при его отсутствии. `Esc` закрывает Control Center.

## Модуль gtklock

В `configs/gtklock` лежат настройки экрана блокировки, а в `modules/gtklock` —
небольшой локальный модуль: он показывает имя пользователя и текущую
раскладку niri. Модуль собирается из исходников и устанавливается в системный
каталог gtklock. Сборка выполняется от пользователя, установка — от root.

### Сборка

```bash
cd ~/dotfiles/modules/gtklock
make
```

Для сборки нужны `gcc`, `make`, `pkg-config` и заголовки GTK 3.

### Установка

```bash
cd ~/dotfiles/modules/gtklock
sudo make install
```

`gtklock-info.so` попадает в `/usr/lib/gtklock/`, а `~/.config/gtklock/config.ini`
подключает его по имени (`modules=gtklock-info.so`), без пути, зависящего от
имени пользователя. `make install` не собирает модуль: перед ним нужно
выполнить `make`, иначе команда завершится ошибкой. Изменения применяются при
следующем запуске gtklock.

### Обновление

После обновления исходников или gtklock пересоберите и установите модуль:

```bash
cd ~/dotfiles/modules/gtklock
make
sudo make install
```

Модуль протестирован с gtklock 5.0.0 (пакет `gtklock 5.0.1-1`).

Совместимость с другими версиями, включая всю ветку 5.x, не заявлена:
major и minor версии модуля должны совпадать с версией gtklock. При
обновлении проверьте вывод `gtklock --version` и константы
`module_major_version`/`module_minor_version`, сверьте `gtklock-module.h` с
заголовком `gtklock-userinfo-module` для того же API, пересоберите модуль и
проверьте его загрузку.

### Удаление

```bash
cd ~/dotfiles/modules/gtklock
sudo make uninstall
```

Удаляется только установленный `gtklock-info.so`. Конфигурация в
`~/.config/gtklock/` при этом не меняется.

## Календарь Waybar

Клик по часам открывает календарь на GTK 3 поверх окон. Исходник лежит в
`modules/waybar/`, а запускает его `scripts/calendar-popup`. Бинарник при
первом запуске собирается в `$XDG_CACHE_HOME/waybar-calendar/` (по умолчанию
`~/.cache/waybar-calendar/`) и в репозиторий не попадает. Для сборки нужны
`gcc`, `make`, `pkg-config`, `gtk3` и `gtk-layer-shell`.

## Зависимости

### Списки пакетов

`install.sh` читает профили из `packages/profiles/`:

- `core.txt` — git, stow, fish, python, base-devel, fontconfig;
- `desktop.txt` — niri, Waybar, терминал и остальной рабочий стол;
- `vm.txt` — `virtualbox-guest-utils`;
- `laptop.txt` — будущие аппаратные пакеты (пока пусто);
- `optional.txt`, `optional-aur.txt` — необязательные пакеты для
  `--with optional`;
- `aur.txt` — AUR-пакеты рабочего стола (`waybar-git`).

Профили складываются: `desktop` = `core` + `desktop`, `vm` = `desktop` + `vm`,
`laptop` = `desktop` + `laptop`. `packages/packages.txt` и
`packages/aur-packages.txt` — снимки `pacman -Qqen` / `pacman -Qqem` для
аудита; установщик их не использует. `yay` или `paru` должны быть установлены
заранее: `install.sh` не собирает AUR-помощник сам.

Снимки обновляются командами:

```bash
pacman -Qqen > packages/packages.txt
pacman -Qqem > packages/aur-packages.txt
```

`packages/optional-packages.txt` — тот же необязательный набор для ручной
установки; источник для `--with optional` — `profiles/optional.txt` и
`profiles/optional-aur.txt`.

Снимок отражает текущую машину и содержит аппаратно-зависимые пакеты
(`linux`, `linux-firmware`, `grub`, `efibootmgr`, `btrfs-progs`,
`virtualbox-guest-utils`). Установщик их не трогает и предполагает уже
работающую загрузку Arch. Для точного восстановления снимка на другой машине
сначала проверьте эти пакеты, затем выполните:

```bash
sudo pacman -S --needed - < packages/packages.txt
yay -S --needed - < packages/aur-packages.txt
```

### Основные

Компоненты, которые запускаются вместе с сессией и образуют базовое окружение.

| Программа | Где используется |
| --- | --- |
| `niri` | оконный менеджер; `niri-session` запускается из fish |
| `fish` | login shell; автозапуск niri на первой TTY |
| `alacritty` | терминал (`Mod+Return`) |
| `waybar` (или `waybar-git` из AUR) | панель; в текущей конфигурации используется `waybar-git` |
| `swaybg` | обои, запускается из конфига niri |
| `mako` | уведомления, запускается из конфига niri |

### Дополнительные

Требуются отдельным модулям, клавишам или приложениям.

| Программа | Где используется |
| --- | --- |
| `fuzzel` | лаунчер (`Mod+D`) |
| `nwg-bar` | меню питания (кнопка в Waybar) |
| `gtklock` | блокировка экрана (кнопка Lock в `nwg-bar`) |
| `quickshell` | Control Center (`Mod+Shift+S`) |
| `playerctl` | медиа-клавиши в Niri |
| `networkmanager` | модуль `network` в Waybar |
| `pipewire`, `pipewire-pulse`, `wireplumber` | звук, громкость через `wpctl` и слайдер в Waybar |
| `xdg-user-dirs` | пользовательские каталоги XDG (пакет `xdg-user-dirs`) |
| `ttf-jetbrains-mono-nerd` | fallback для иконок Nerd Font в Fuzzel и Waybar |
| `firefox` | браузер по умолчанию в `mimeapps.list` |

### Необязательные

Устанавливаются по желанию, все сразу — через `./install.sh --with optional`.

| Программа | Где используется |
| --- | --- |
| VSCodium (AUR, `vscodium-bin`) | редактор, настройки которого хранит пакет `vscodium` |
| `orca` | экранный чтец по `Super+Alt+S` |
| `cava` | аудиовизуализатор; запускается вручную |
| `fastfetch` | информация о системе; запускается вручную |
| `github-cli` | `gh` для работы с GitHub |
| `nano` | простой текстовый редактор |
| `obsidian` | заметки |
| `opencode` | AI-агент в терминале |

Сборочные зависимости модуля gtklock и календаря Waybar перечислены в
соответствующих разделах выше.

## Шрифт

Основной шрифт — Departure Mono 1.500. Файл `DepartureMono-Regular.otf` и
лицензия OFL лежат в пакете `assets` и подключаются через stow, поэтому
отдельно скачивать шрифт не нужно. Он явно задан в alacritty, waybar, fuzzel,
nwg-bar, gtklock, mako и VSCodium, а `configs/fontconfig` добавляет его первым
семейством для всех приложений, включая GTK, Electron и браузеры. Отдельных
настроек шрифта для GTK нет: семейство приходит из Fontconfig, а размер — из
системных настроек GTK. Правило применяется ко всем шаблонам fontconfig,
поэтому Departure Mono получает приоритет даже перед шрифтом, который
приложение запросило явно; это сделано намеренно для единого оформления.
Исходные шрифты при этом не удаляются из списка и остаются fallback для
недостающих глифов (иконки Nerd Font, эмодзи).

## Тема VSCodium

Тема `Ash` лежит в `modules/ash-theme/theme` и собирается в локальное
расширение скриптом:

```bash
./modules/ash-theme/install-theme
```

Скрипт собирает VSIX и устанавливает его через `codium`; после изменения темы
команду нужно повторить. Тема выбирается в `settings.json` через
`workbench.colorTheme`. Удалить её можно командой
`codium --uninstall-extension local.ash-theme`.

## Палитра

Машиночитаемая палитра хранится в `palette.toml`, а `PALETTE.md` — её
документация: описание токенов, ANSI-слотов и мест использования. Программы
могут читать `palette.toml` напрямую, без разбора Markdown. Проверка
синхронизации (нужен `python3` с `tomllib`):

```bash
./scripts/palette-check
```

Скрипт завершается с ошибкой, если в конфиге появился цвет, которого нет в
`palette.toml`, ключевой слот не совпадает с палитрой или таблицы
`PALETTE.md` расходятся с `palette.toml`. Проверяются в том числе Mako и тема
`Ash`. `palette.toml` и `PALETTE.md` лежат в корне репозитория, а
`scripts/palette-check` — в каталоге утилит; через stow они не
устанавливаются.

## Проверки

Единая проверка перед коммитом:

```bash
./scripts/check
```

Скрипт проверяет палитру и `PALETTE.md`, валидность TOML и JSON, синтаксис
sh/bash/fish/Python (включая `install.sh`) и собирает модули gtklock и
календаря Waybar, после чего удаляет артефакты. Для запуска нужны `python3`
3.11+, `fish`, `gcc`, `make`, `pkg-config`, `gtk3` и `gtk-layer-shell`.

Те же проверки запускаются в GitHub Actions
(`.github/workflows/check.yml`) при push в `main` и pull request. Workflow
использует контейнер Arch Linux и устанавливает зависимости внутри CI.

## Лицензия

Код и конфигурации в этом репозитории распространяются по лицензии MIT
(см. `LICENSE`). Сторонние материалы в неё не входят:

- Departure Mono — SIL OFL 1.1; текст лицензии лежит в
  `assets/.local/share/licenses/DepartureMono/LICENSE`;
- обои `assets/Pictures/Wallpapers/lain-wallpaper.png` — на условиях их
  правообладателя.

## Обновление

Так как конфиги подключены симлинками, достаточно отредактировать файл в `~`,
а затем закоммитить изменения:

```bash
cd ~/dotfiles
git add -A
git commit -m "feat: ..."
git push
```

Если репозиторий клонирован по HTTPS, `git push` попросит токен GitHub.
При настроенных SSH-ключах remote можно переключить:

```bash
git remote set-url origin git@github.com:ashleyrossmitz/dotfiles.git
```

После `git pull` достаточно повторить установку: `install.sh` использует
`stow --restow` и переустановит модуль только при изменении.

```bash
git pull
./install.sh --dry-run
./install.sh
```

## Что не хранится в репозитории

- SSH-ключи и другие секреты (`~/.ssh`, `~/.config/opencode/service.json`);
- профили и кэши браузеров (`~/.mozilla`, `~/.cache`);
- история shell, логи и прочее состояние (`~/.local/share/fish/fish_history`, `~/.local/state`);
- `fish_variables` — генерируется fish автоматически; игнорируется git и
  stow (`configs/fish/.stow-local-ignore`).
