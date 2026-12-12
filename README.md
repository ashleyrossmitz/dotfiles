# dotfiles

Личные конфигурационные файлы для Arch Linux с оконным менеджером
[niri](https://github.com/YaLTeR/niri) (Wayland).

Репозиторий организован по схеме [GNU Stow](https://www.gnu.org/software/stow/):
каждый каталог верхнего уровня — отдельный пакет, внутри которого повторяется
структура домашнего каталога (`~`). Файлы подключаются в систему символическими
ссылками, поэтому изменения, сделанные в `~`, сразу попадают в репозиторий.

## Состав

| Пакет        | Что настраивает                     | Пути в системе                                                     |
| ------------ | ----------------------------------- | ------------------------------------------------------------------ |
| `alacritty`  | терминал                            | `~/.config/alacritty/`                                             |
| `fish`       | fish (login shell)                  | `~/.config/fish/`                                                  |
| `fontconfig` | шрифт для всех приложений           | `~/.config/fontconfig/`, `~/.local/share/fonts/`, `~/.local/share/licenses/` |
| `fuzzel`     | лаунчер приложений                  | `~/.config/fuzzel/`                                                |
| `git`        | настройки git                       | `~/.gitconfig`                                                     |
| `gtklock`    | экран блокировки                    | `~/.config/gtklock/`                                               |
| `mako`       | уведомления (цвета, шрифт)          | `~/.config/mako/`                                                  |
| `mimeapps`   | приложения по умолчанию             | `~/.config/mimeapps.list`                                          |
| `niri`       | оконный менеджер                    | `~/.config/niri/`                                                  |
| `nwg-bar`    | меню блокировки/выхода/питания      | `~/.config/nwg-bar/`                                               |
| `vscodium`   | настройки VSCodium и тема Ash       | `~/.config/VSCodium/User/settings.json`, `~/.vscode-oss/extensions/` |
| `wallpapers` | обои для niri                       | `~/Pictures/Wallpapers/`                                           |
| `waybar`     | панель состояния                    | `~/.config/waybar/`                                                |
| `xdg`        | пользовательские каталоги XDG       | `~/.config/user-dirs.dirs`, `~/.config/user-dirs.locale`           |

## Установка

Понадобится `stow`:

```bash
sudo pacman -S stow
```

Клонировать репозиторий и развернуть конфиги. Для чистой системы удобнее
HTTPS — SSH-ключи можно настроить позже:

```bash
# HTTPS, не требует SSH-ключей
git clone https://github.com/ashleyrossmitz/dotfiles.git ~/dotfiles

# или по SSH, если ключи уже настроены
# git clone git@github.com:ashleyrossmitz/dotfiles.git ~/dotfiles

cd ~/dotfiles
stow --no-folding -v -t ~ alacritty fish fontconfig fuzzel git gtklock mako mimeapps niri nwg-bar vscodium wallpapers waybar xdg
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
stow -D --no-folding -v -t ~ alacritty fish fontconfig fuzzel git gtklock mako mimeapps niri nwg-bar vscodium wallpapers waybar xdg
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

## Модуль gtklock

В пакете `gtklock` есть небольшой локальный модуль: он показывает на экране
блокировки имя пользователя и текущую раскладку niri. Модуль собирается из
исходников и устанавливается в системный каталог gtklock. Сборка выполняется
от пользователя, установка — от root.

### Сборка

```bash
cd ~/dotfiles/gtklock/src
make
```

Для сборки нужны `gcc`, `make`, `pkg-config` и заголовки GTK 3.

### Установка

```bash
cd ~/dotfiles/gtklock/src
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
cd ~/dotfiles/gtklock/src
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
cd ~/dotfiles/gtklock/src
sudo make uninstall
```

Удаляется только установленный `gtklock-info.so`. Конфигурация в
`~/.config/gtklock/` при этом не меняется.

## Календарь Waybar

Клик по часам открывает календарь на GTK 3 поверх окон. Исходник лежит в
`waybar/src/`, а бинарник при первом запуске собирается в
`$XDG_CACHE_HOME/waybar-calendar/` (по умолчанию `~/.cache/waybar-calendar/`)
и в репозиторий не попадает. Для сборки нужны `gcc`, `make`, `pkg-config`,
`gtk3` и `gtk-layer-shell`.

## Зависимости

### Списки пакетов

В корне репозитория лежат списки для восстановления окружения:

- `packages.txt` — явно установленные официальные пакеты (`pacman -Qqen`);
- `aur-packages.txt` — явно установленные AUR-пакеты (`pacman -Qqem`);
- `optional-packages.txt` — необязательные пакеты.

Установка официальных пакетов:

```bash
sudo pacman -S --needed - < packages.txt
```

Для AUR сначала понадобится `yay`, затем:

```bash
yay -S --needed - < aur-packages.txt
```

`optional-packages.txt` не входит в базовую установку. `vscodium-bin` уже
присутствует в `aur-packages.txt`, поэтому при восстановлении отдельно его
ставить не нужно. `packages.txt` и `aur-packages.txt` обновляются командами:

```bash
pacman -Qqen > packages.txt
pacman -Qqem > aur-packages.txt
```

`optional-packages.txt` ведётся вручную.

Списки отражают текущую машину. На другом компьютере проверьте
аппаратно-зависимые пакеты (`linux`, `linux-firmware`, `grub`, `efibootmgr`,
`btrfs-progs`, `virtualbox-guest-utils`) перед установкой.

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
| `playerctl` | медиа-клавиши в Niri |
| `brightnessctl` | регулировка яркости (клавиши в Niri) |
| `power-profiles-daemon` | профиль питания в Waybar |
| `networkmanager` | модуль `network` в Waybar |
| `pipewire`, `pipewire-pulse`, `wireplumber` | звук, громкость через `wpctl` и слайдер в Waybar |
| `xdg-user-dirs` | пользовательские каталоги XDG (пакет `xdg`) |
| `papirus-icon-theme` | иконки в Fuzzel (`Papirus-Dark`) |
| `ttf-jetbrains-mono-nerd` | fallback для иконок Nerd Font в Fuzzel и Waybar |
| `zen-browser` | браузер по умолчанию в `mimeapps.list` |

### Необязательные

Устанавливаются по желанию.

| Программа | Где используется |
| --- | --- |
| VSCodium (AUR, `vscodium-bin`) | редактор, настройки которого хранит пакет `vscodium` |
| `orca` | экранный чтец по `Super+Alt+S` |

Сборочные зависимости модуля gtklock и календаря Waybar перечислены в
соответствующих разделах выше.

## Шрифт

Основной шрифт — Departure Mono 1.500. Файл `DepartureMono-Regular.otf` и
лицензия OFL лежат в пакете `fontconfig` и подключаются через stow, поэтому
отдельно скачивать шрифт не нужно. Он явно задан в alacritty, waybar, fuzzel,
nwg-bar, gtklock, mako и VSCodium, а пакет `fontconfig` добавляет его первым
семейством для всех приложений, включая GTK, Electron и браузеры. Отдельных
настроек шрифта для GTK нет: семейство приходит из Fontconfig, а размер — из
системных настроек GTK. Правило применяется ко всем шаблонам fontconfig,
поэтому Departure Mono получает приоритет даже перед шрифтом, который
приложение запросило явно; это сделано намеренно для единого оформления.
Исходные шрифты при этом не удаляются из списка и остаются fallback для
недостающих глифов (иконки Nerd Font, эмодзи).

## Тема VSCodium

Тема `Ash` лежит в `vscodium/theme` и собирается в локальное расширение
скриптом:

```bash
./vscodium/install-theme
```

Скрипт собирает VSIX и устанавливает его через `codium`; после изменения темы
команду нужно повторить. Тема выбирается в `settings.json` через
`workbench.colorTheme`. Удалить её можно командой
`codium --uninstall-extension local.ash-theme`.

## Палитра

Основные цвета, ANSI-слоты и соответствие токенов описаны в `PALETTE.md`.
Проверка синхронизации (нужен `python3`):

```bash
./palette-check
```

Скрипт завершается с ошибкой, если в конфиге появился цвет, которого нет в
палитре, или ключевой слот перестал совпадать с `PALETTE.md`. Проверяются в
том числе Mako и тема `Ash`. `PALETTE.md` и `palette-check` лежат в корне
репозитория и через stow не устанавливаются.

## Лицензия

Код и конфигурации в этом репозитории распространяются по лицензии MIT
(см. `LICENSE`). Сторонние материалы в неё не входят:

- Departure Mono — SIL OFL 1.1; текст лицензии лежит в
  `fontconfig/.local/share/licenses/DepartureMono/LICENSE`;
- обои `wallpapers/Pictures/Wallpapers/lain-wallpaper.png` — на условиях их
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

## Что не хранится в репозитории

- SSH-ключи и другие секреты (`~/.ssh`, `~/.config/opencode/service.json`);
- профили и кэши браузеров (`~/.config/zen`, `~/.cache`);
- история shell, логи и прочее состояние (`~/.local/share/fish/fish_history`, `~/.local/state`);
- `fish_variables` — генерируется fish автоматически (см. `.gitignore`).
