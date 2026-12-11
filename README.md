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
| `fish`       | fish shell                          | `~/.config/fish/`                                                  |
| `fontconfig` | Departure Mono и настройки шрифтов  | `~/.config/fontconfig/`, `~/.local/share/fonts/`, `~/.local/share/licenses/` |
| `fuzzel`     | лаунчер приложений                  | `~/.config/fuzzel/`                                                |
| `git`        | настройки git                       | `~/.gitconfig`                                                     |
| `gtk`        | шрифт GTK 3/4 приложений            | `~/.config/gtk-3.0/`, `~/.config/gtk-4.0/`                         |
| `gtklock`    | экран блокировки                    | `~/.config/gtklock/`                                               |
| `mako`       | уведомления (шрифт)                 | `~/.config/mako/`                                                  |
| `mimeapps`   | приложения по умолчанию             | `~/.config/mimeapps.list`                                          |
| `niri`       | оконный менеджер                    | `~/.config/niri/`                                                  |
| `nwg-bar`    | меню блокировки/выхода/питания      | `~/.config/nwg-bar/`                                               |
| `vscodium`   | настройки редактора VSCodium        | `~/.config/VSCodium/User/settings.json`                            |
| `wallpapers` | обои для niri                       | `~/Pictures/Wallpapers/`                                           |
| `waybar`     | панель состояния                    | `~/.config/waybar/`                                                |
| `xdg`        | пользовательские каталоги XDG       | `~/.config/user-dirs.dirs`, `user-dirs.locale`                     |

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
stow --no-folding -v -t ~ alacritty fish fontconfig fuzzel git gtk gtklock mako mimeapps niri nwg-bar vscodium wallpapers waybar xdg
fc-cache -f
```

`--no-folding` важен для чистой установки: без него stow может заменить
`~/.local` или `~/Pictures` целиком симлинками на репозиторий. `fc-cache -f`
обновляет кэш шрифтов после подключения Departure Mono.

Если какие-то файлы уже существуют, `stow` сообщит о конфликте. Удалите или
переместите их в резервную копию и повторите команду.

Удалить конфиги из домашнего каталога (сами файлы в репозитории останутся):

```bash
cd ~/dotfiles
stow -D --no-folding -v -t ~ alacritty fish fontconfig fuzzel git gtk gtklock mako mimeapps niri nwg-bar vscodium wallpapers waybar xdg
fc-cache -f
```

## Модуль gtklock

В пакете `gtklock` есть небольшой локальный модуль: он показывает на экране
блокировки имя пользователя и текущую раскладку niri. Модуль собирается из
исходников и устанавливается в системный каталог gtklock:

```bash
cd ~/dotfiles/gtklock/src
sudo make install
```

`gtklock-info.so` попадает в `/usr/lib/gtklock/`, а `~/.config/gtklock/config.ini`
подключает его по имени (`modules=gtklock-info.so`), без пути, зависящего от
имени пользователя. Для сборки нужны `gcc`, `make`, `pkg-config` и заголовки
GTK 3. Модуль совместим с gtklock 5.x.

## Календарь Waybar

Клик по часам открывает календарь на GTK 3 поверх окон. Исходник лежит в
`waybar/src/`, а бинарник при первом запуске собирается в
`~/.cache/waybar-calendar/` и в репозиторий не попадает. Для сборки нужны
`gcc`, `make`, `pkg-config`, `gtk3` и `gtk-layer-shell`.

## Зависимости

- `niri` — оконный менеджер
- `waybar` — панель
- `swaybg` — обои (запускается из конфига niri)
- `alacritty` — терминал
- `fish` — shell
- `fuzzel` — лаунчер
- `nwg-bar` — меню питания
- `mako` — уведомления
- `gtklock` — блокировка экрана (кнопка Lock в `nwg-bar`)
- `playerctl` — медиа-клавиши и модуль музыки в waybar
- `wireplumber` — громкость через `wpctl` (клавиши и модуль waybar)
- `brightnessctl` — регулировка яркости (клавиши в niri)
- `power-profiles-daemon` — профиль питания в waybar
- `xdg-user-dirs` — пользовательские каталоги XDG (пакет `xdg`)
- VSCodium (AUR) — редактор, настройки которого хранит пакет `vscodium`
- `papirus-icon-theme` — иконки в fuzzel (`Papirus-Dark`)
- `ttf-jetbrains-mono-nerd` — fallback для иконок Nerd Font в fuzzel и waybar
- `zen-browser` — браузер по умолчанию в `mimeapps.list`

## Шрифт

Основной шрифт — Departure Mono 1.500. Файл `DepartureMono-Regular.otf` и
лицензия OFL лежат в пакете `fontconfig` и подключаются через stow, поэтому
отдельно скачивать шрифт не нужно. Он явно задан в alacritty, waybar, fuzzel,
nwg-bar, gtklock, mako и VSCodium, а пакет `fontconfig` добавляет его первым
семейством для всех остальных приложений, включая GTK, Electron и браузеры.
Исходные шрифты при этом не удаляются из списка, поэтому недостающие глифы
(иконки Nerd Font, эмодзи) по-прежнему отображаются через fallback.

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
