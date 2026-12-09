# dotfiles

Личные конфигурационные файлы для Arch Linux с оконным менеджером
[niri](https://github.com/YaLTeR/niri) (Wayland).

Репозиторий организован по схеме [GNU Stow](https://www.gnu.org/software/stow/):
каждый каталог верхнего уровня — отдельный пакет, внутри которого повторяется
структура домашнего каталога (`~`). Файлы подключаются в систему символическими
ссылками, поэтому изменения, сделанные в `~`, сразу попадают в репозиторий.

## Состав

| Пакет       | Что настраивает                  | Пути в системе                               |
| ----------- | -------------------------------- | -------------------------------------------- |
| `alacritty` | терминал                         | `~/.config/alacritty/`                       |
| `bash`      | bash (login shell)               | `~/.bashrc`, `~/.bash_profile`               |
| `fish`      | fish shell                       | `~/.config/fish/`                            |
| `fuzzel`    | лаунчер приложений               | `~/.config/fuzzel/`                          |
| `git`       | имя и почта для git              | `~/.gitconfig`                               |
| `mimeapps`  | приложения по умолчанию          | `~/.config/mimeapps.list`                    |
| `niri`      | оконный менеджер                 | `~/.config/niri/`                            |
| `nwg-bar`   | меню блокировки/выхода/питания   | `~/.config/nwg-bar/`                         |
| `vscodium`  | настройки редактора VSCodium     | `~/.config/VSCodium/User/settings.json`      |
| `waybar`    | панель состояния                 | `~/.config/waybar/`                          |
| `xdg`       | пользовательские каталоги XDG    | `~/.config/user-dirs.dirs`, `user-dirs.locale` |

## Установка

Понадобится `stow`:

```bash
sudo pacman -S stow
```

Клонировать репозиторий и развернуть конфиги:

```bash
git clone git@github.com:ashleyrossmitz/dotfiles.git ~/dotfiles
cd ~/dotfiles
stow -v -t ~ alacritty bash fish fuzzel git mimeapps niri nwg-bar vscodium xdg
```

Если какие-то файлы уже существуют, `stow` сообщит о конфликте. Удалите или
переместите их в резервную копию и повторите команду.

Удалить конфиги из домашнего каталога (сами файлы в репозитории останутся):

```bash
cd ~/dotfiles
stow -D -v -t ~ alacritty bash fish fuzzel git mimeapps niri nwg-bar vscodium xdg
```

## Зависимости

- `niri` — оконный менеджер
- `waybar` — панель
- `alacritty` — терминал
- `fish` — shell
- `fuzzel` — лаунчер
- `nwg-bar` — меню питания
- `mako` — уведомления
- `swaylock` — блокировка экрана (кнопка Lock в `nwg-bar`)
- `ttf-jetbrains-mono-nerd` — шрифт fuzzel (иконки Nerd Font)
- [Departure Mono](https://departuremono.com) — шрифт alacritty и waybar.
  В репозитории не хранится: положите `DepartureMono-Regular.otf`
  в `~/.local/share/fonts` и выполните `fc-cache -f`
- `zen-browser` — браузер по умолчанию в `mimeapps.list`

## Обновление

Так как конфиги подключены симлинками, достаточно отредактировать файл в `~`,
а затем закоммитить изменения:

```bash
cd ~/dotfiles
git add -A
git commit -m "feat: ..."
git push
```

## Что не хранится в репозитории

- SSH-ключи и другие секреты (`~/.ssh`, `~/.config/opencode/service.json`);
- профили и кэши браузеров (`~/.config/zen`, `~/.cache`);
- история shell, логи и прочее состояние (`~/.bash_history`, `~/.local/state`);
- `fish_variables` — генерируется fish автоматически (см. `.gitignore`).
