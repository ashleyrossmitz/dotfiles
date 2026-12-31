<div align="center">

# AshOS

**Ash and nothing else.** · *A hand-built Arch Linux + niri desktop.*

A monochrome, keyboard-driven Wayland desktop in one repository.

[![License: MIT](https://img.shields.io/badge/license-MIT-0d0d0d?style=for-the-badge)](LICENSE)
[![Check](https://github.com/ashleyrossmitz/dotfiles/actions/workflows/check.yml/badge.svg)](https://github.com/ashleyrossmitz/dotfiles/actions/workflows/check.yml)
[![Arch Linux](https://img.shields.io/badge/Arch_Linux-0d0d0d?style=for-the-badge&logo=archlinux&logoColor=white)](#install)
[![niri](https://img.shields.io/badge/niri-0d0d0d?style=for-the-badge&logo=niri&logoColor=white)](https://github.com/YaLTeR/niri)

<kbd>[Install](#install)</kbd> &middot; <kbd>[Updates](#updates)</kbd> &middot; <kbd>[License](#license)</kbd>

</div>

<img src="Screenshots/home-page.png" alt="AshOS desktop" width="100%" />

<table>
  <tr>
    <td width="33%"><img src="Screenshots/fuzzel.png" alt="Home page with the fuzzel launcher" width="100%" /><br /><sub><b>Launcher.</b> Fuzzel on <code>Mod+D</code>.</sub></td>
    <td width="33%"><img src="Screenshots/fast-fetch-with-cc.png" alt="Fastfetch next to the Control Center" width="100%" /><br /><sub><b>Control Center.</b> Quickshell + QML on <code>Mod+S</code>.</sub></td>
    <td width="33%"><img src="Screenshots/codium-theme.png" alt="VSCodium with the Ash theme" width="100%" /><br /><sub><b>Ash theme.</b> The same palette, down to the editor.</sub></td>
  </tr>
</table>

## What it is

AshOS is my personal Arch Linux desktop on [niri](https://github.com/YaLTeR/niri),
a scrollable-tiling Wayland compositor. Configs are plain files managed with
[GNU Stow](https://www.gnu.org/software/stow/) and symlinked into `~`, so edits
in your home directory land straight in the repository. There is no display
manager: `fish` starts `niri-session` on the first TTY.

Everything shares one palette ([`palette.toml`](palette.toml)) and one font
setup. Two looks ship built in:

- **Ash** — warm monochrome palette, square corners, opaque surfaces, Departure Mono.
- **Mac** — Apple's dark-mode palette, frosted translucent layers, rounded corners, translucent macOS-style notifications, a themed calendar popup, Inter and JetBrainsMono Nerd Font Mono.

The Control Center (`Mod+S`) handles sound, network, display layout, wallpapers,
fonts, themes and palettes. Small custom pieces include the Waybar calendar and
workspace pager, the gtklock info module and the VSCodium theme.

## Install

Requirements: Arch Linux and a regular user with `sudo`. For the `desktop`,
`vm` and `laptop` profiles, install an AUR helper (`yay` or `paru`) first. Do
not run as root.

```bash
git clone https://github.com/ashleyrossmitz/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run    # show what will change
./install.sh
```

The installer adds packages for the selected profile, stows `configs/*` and
`assets`, sets `fish` as the login shell, refreshes fonts, builds the Waybar and
gtklock modules, installs the VSCodium theme when `codium` is available, and
runs `./scripts/check`.

Profiles: `auto` (default: `vm` inside VirtualBox, otherwise `desktop`),
`desktop`, `vm`, `laptop` and `core`.

```bash
./install.sh --profile vm          # choose a profile
./install.sh --with optional       # add optional apps (VSCodium, fastfetch, cava, ...)
./install.sh --backup-conflicts    # back up conflicting files before stowing
./install.sh --skip packages,aur   # skip package installation
./install.sh --verify-only         # verify checks and installation
./install.sh --uninstall           # remove symlinks, modules and VSCodium theme
```

Existing files stop stow by default; `--backup-conflicts` moves them to
`~/.local/state/dotfiles/backups/`. Uninstalling leaves packages and the login
shell alone.

## Updates

```bash
cd ~/dotfiles
git pull
./install.sh --dry-run
./install.sh
```

`./install.sh` restows the configs and rebuilds modules when needed. Because
configs are symlinks, changes made in `~` appear in the repository. Before
committing, run:

```bash
./scripts/check
```

It checks the palette and presets, TOML/JSON, shell and Python syntax, and
module builds — the same checks as GitHub Actions.

Themes can be switched in the Control Center or from the CLI:

```bash
./scripts/personalization theme mac
./scripts/personalization theme ash
./scripts/personalization reset
```

## License

Code and configuration are released under the MIT licence (see
[`LICENSE`](LICENSE)). Bundled fonts, Departure Mono and Inter, are under the
SIL OFL 1.1 (licences in `assets/.local/share/licenses/`); wallpapers keep
their own terms.
