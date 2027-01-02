# Project context

Updated: 2027-01-01
Repository: `~/dotfiles` (`git@github.com:ashleyrossmitz/dotfiles.git`), branch `main`.
Memory: `.ai/` is versioned in git and available after cloning.

## What this is

Personal dotfiles for Arch Linux with the niri window manager (Wayland). The
repository serves both as a working config and as a foundation for a future
distribution: configs are split into layers, dependencies into profiles,
colors into a machine-readable palette. `install.sh` installs packages per
profile, deploys configs via stow and builds local modules; the manual procedure
remains in the README.

## Stack

- OS: Arch Linux, kernel 7.3.7-arch1-1; the current machine is a VirtualBox
  guest (`systemd-detect-virt` = `oracle`).
- WM: niri 26.04; Wayland, no display manager.
- Panel: waybar-git 0.16.0 (AUR), config in `configs/waybar`.
- Terminal: alacritty 0.17.0; shell: fish 4.9.3 (login shell).
- Launcher: fuzzel 1.15.0; notifications: mako 1.11.0; wallpaper: swaybg.
- Lock screen: gtklock 5.0.1 (the binary reports 5.0.0) + local module.
- Browser: Firefox; power menu: nwg-bar; editor: VSCodium 1.143.17232 with the
  `Ash` theme.
- Control Center: Quickshell 0.3.2 + Qt 6.12.1, QML; opens with `Mod+S`.
- Fonts: two roles. Interface `font` defaults to Departure Mono; Mac uses
  Inter 4.1 (Regular/Medium/SemiBold/Bold in `assets`, SF Pro-style
  substitute) for UI surfaces and `JetBrainsMono Nerd Font Mono` (from
  `ttf-jetbrains-mono-nerd`) for monospace/terminal/editor text. Fontconfig
  routes `Mono`/`monospace` requests to `mono_font` and other requests to
  `font` when the roles differ; otherwise one family applies globally.
  Switchable in Personalization (a manual font choice applies to both roles).
- Utilities: Python 3.14.10 (`tomllib`), GNU Stow 2.4.1, git, make, gcc,
  `fc-list`, `gsettings`.

## Structure

```text
.github/         GitHub Actions
configs/<app>/   stow packages, mirroring ~/.config and ~/.gitconfig
configs/quickshell/ Control Center on Quickshell + QML (stow)
assets/          stow package: fonts, OFL licenses, wallpapers
modules/         sources of local extensions (not stow)
  gtklock/       C module for the lock screen
  waybar/        C calendar on GTK 3 / gtk-layer-shell and CFFI workspace pager
  ash-theme/     VSCodium theme and VSIX builder
scripts/         utilities (not stow)
  check          unified repository check
  palette-check  palette and config check
  calendar-popup launch/build the calendar
  waybar-workspaces build/cache the Waybar workspace pager module
  control-center launch/focus the Control Center
  personalization Personalization CLI
  personalization_lib.py, personalization_palette.py, personalization_style.py,
  personalization_cursor.py
palettes/        built-in palette presets (ash.toml, mac.toml)
themes/          built-in theme manifests (ash, mac)
packages/
  packages.txt, aur-packages.txt  pacman snapshots for auditing
  optional-packages.txt           optional packages for manual installation
  profiles/                       install.sh profiles
install.sh       install packages, configs, shell and modules
palette.toml     machine-readable source of colors
PALETTE.md       palette documentation
README.md        installation, contents, checks
```

Runtime personalization state lives outside the repository:
`~/.config/ash/personalization.json` (active look),
`~/.config/ash/{palettes,themes}/` (user presets),
`~/.config/ash/cursor.kdl` (generated niri include),
`~/.local/share/ash/wallpapers/` (imported wallpapers) and
`~/.cache/ash/cursors/` (rendered cursor previews).

More about layers and rules in `.ai/ARCHITECTURE.md`.

## How it starts

1. Login on TTY1: fish as the login shell.
2. `configs/fish/.config/fish/config.fish`, when `status is-login`,
   `WAYLAND_DISPLAY` is empty, `XDG_VTNR=1` and `NIRI_AUTOSTART` is empty,
   executes `exec niri-session`.
3. `niri-session` starts the niri systemd user service and D-Bus.
4. niri from `configs/niri/.config/niri/config.kdl` starts `waybar`,
   `$HOME/dotfiles/scripts/personalization wallpaper-start` (starts `swaybg`
   with the saved wallpaper and fit mode) and `mako`. It also includes
   `~/.config/ash/cursor.kdl` optionally for the cursor theme and size.
5. When the clock is clicked, Waybar runs `scripts/calendar-popup`; when the
   source changes, the script builds the binary into
   `$XDG_CACHE_HOME/waybar-calendar/`. In the unified Mac layout,
   `cffi/workspaces#mac` loads
   `$XDG_CACHE_HOME/waybar-workspaces/waybar-workspaces.so` (built by
   `install.sh`/personalization) and talks to niri to show at most four
   numbered workspaces, sliding the window as the focused workspace moves;
   click focuses a workspace and scroll moves up/down.
6. The power button in either bar opens nwg-bar; Lock runs gtklock,
   Logout runs `niri msg action quit`, Reboot/Shutdown use `systemctl`. Mac's
   nwg-bar style marker renders the rounded translucent card and button
   tokens; the unified bar reuses the same `custom/power` module and actions.
7. `Mod+S` or the Control Center button on the unified Mac bar runs
   `scripts/control-center`: a per-user runtime `flock` serializes lookup and
   launch (the inherited fd stays open for the `qs` lifetime), the script
   looks for the `Ash Control Center` window via `niri msg --json windows` and
   focuses it, or launches `qs -c control-center`. Closing the window through
   the compositor (`onClosed`) or pressing `Esc` calls `Qt.quit()`.

## Deployment

Automatically:

```bash
cd ~/dotfiles
./install.sh --dry-run
./install.sh
```

`install.sh` reads profiles from `packages/profiles/`, installs official and AUR
packages, deploys `configs/*` and `assets` via `stow --no-folding --restow`,
changes the login shell to fish, updates the font cache, builds the Waybar
workspaces module into `~/.cache/waybar-workspaces/`, builds and installs the
gtklock module and installs the `Ash` theme if `codium` is found. Profiles
compose: `desktop` = `core` + `desktop`, `vm`/`laptop` = `desktop` + the
corresponding profile; `auto` selects `vm` in VirtualBox
(`systemd-detect-virt` = `oracle`), otherwise `desktop`. `--with optional` adds
`optional`/`optional-aur`.

Stow conflicts stop the installation by default; `--backup-conflicts` moves
obstructing files to `~/.local/state/dotfiles/backups/`. `--uninstall` removes
links, the module and the theme, but not packages or the login shell.
`--verify-only` runs checks without changes. Logs and the lock file live in
`~/.local/state/dotfiles/`.

Manually (if the installer does not fit):

```bash
cd ~/dotfiles
stow -d configs --no-folding -v -t ~ alacritty fish fontconfig fuzzel git \
  gtklock mako mimeapps niri nwg-bar quickshell vscodium waybar xdg
stow --no-folding -v -t ~ assets
chsh -s /usr/bin/fish
fc-cache -f
```

`--no-folding` is required: otherwise stow may replace `~/.local` or
`~/Pictures` with symlinks into the repository. `modules/` and `scripts/` are
not installed via stow.

## Checks

Unified check before committing:

```bash
./scripts/check
```

The script checks the palette and `PALETTE.md` (including WCAG contrast
thresholds), built-in palettes and theme manifests
(`scripts/personalization validate`), TOML/JSON, sh/bash/fish/Python
syntax (including `install.sh` and the personalization modules), builds both
modules and removes artifacts. The same checks run in GitHub Actions
(`.github/workflows/check.yml`) on an Arch container. Running them requires
Python 3.11+, fish, gcc, make, pkg-config, gtk3 and gtk-layer-shell. QML files
are not checked automatically yet: `quickshell` is absent from the CI
container; preview validation must not require installed fonts or cursors.

Additionally, manually: `./install.sh --dry-run`, `./install.sh --verify-only`,
stow dry-run and `git diff --check`. `scripts/palette-check` can be run
separately for a quick color check.

## Current state

`.ai/ROADMAP.md` is the single source of truth for the current state, active tasks, next step and work order (`Current Snapshot`, `Active plan order`). Known problems and limitations are tracked in `.ai/KNOWN_ISSUES.md`; architecture and flows are described in `.ai/ARCHITECTURE.md`; task requirements and acceptance criteria live in `.ai/MAC_THEME_PLAN.md` and `.ai/ASHOS_PLAN.md`.

## Conventions and technical notes

- The repository is English-only: UI strings, documentation, config comments and package lists; `scripts/check` enforces ASCII in `install.sh`, `scripts/check` and `modules/ash-theme/install-theme` (the TTY console font has no Cyrillic).
- Control Center has a sidebar with 12 sections; *System*, *Sound*, *Display*, *Network* and *Personalization* are implemented, the rest are placeholders. Its services use native APIs rather than shelling out to `nmcli`, `pactl`, `wpctl` or `niri msg`: `SystemService` reads `/etc/os-release`, `/proc` and niri version, `AudioService` uses Pipewire, `NetworkService` uses NetworkManager, `DisplayService` uses niri JSON IPC and `PersonalizationService` calls `scripts/personalization`.
- Palette, font and style writes are transactional with validation and rollback. Style tokens and palette colors are rendered into marker blocks in configs, `Theme.qml` and generated Waybar `layout.jsonc`; the machine-specific Waybar `module_path` lives in the per-user `~/.config/ash/waybar-workspaces.jsonc` include so `layout.jsonc` remains portable. Ash defaults reproduce the original square opaque look byte-identically; Mac opts into rounded, translucent style tokens.
- Optional packages, including VSCodium, are installed only with `--with optional`; the `Ash` theme is installed only when `codium` is available.

## Where to find details

- `.ai/ARCHITECTURE.md` — layers, modules, flows, placement rules.
- `.ai/DECISIONS.md` — decision log and rejected options.
- `.ai/ROADMAP.md` — Current Snapshot, done, active plan order, next step,
  path to the distribution.
- `.ai/MAC_THEME_PLAN.md` — Mac Theme requirements, acceptance criteria,
  technical constraints and local dependencies.
- `.ai/ASHOS_PLAN.md` — remaining cross-theme AshOS tasks (A1/A2):
  requirements and acceptance criteria, technical constraints and local
  dependencies.
- `.ai/SESSION_LOG.md` — session log.
- `.ai/KNOWN_ISSUES.md` — bugs, tech debt, intentional oddities.
- `README.md` — user documentation; `PALETTE.md` — palette.
