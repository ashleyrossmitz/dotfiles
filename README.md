<div align="center">

# AshOS

**Ash and nothing else.** · *A hand-built Arch Linux + niri desktop.*

A monochrome, keyboard-driven Wayland system: one palette, one type system, one repository.

[![License: MIT](https://img.shields.io/badge/license-MIT-0d0d0d?style=for-the-badge)](LICENSE)
[![Check](https://github.com/ashleyrossmitz/dotfiles/actions/workflows/check.yml/badge.svg)](https://github.com/ashleyrossmitz/dotfiles/.github/workflows/check.yml)
[![Arch Linux](https://img.shields.io/badge/Arch_Linux-0d0d0d?style=for-the-badge&logo=archlinux&logoColor=white)](#install)
[![niri](https://img.shields.io/badge/niri-0d0d0d?style=for-the-badge&logo=niri&logoColor=white)](https://github.com/YaLTeR/niri)

<kbd>[Install](#install)</kbd> &middot; <kbd>[What's inside](#whats-inside)</kbd> &middot; <kbd>[Day to day](#day-to-day)</kbd> &middot; <kbd>[Repository map](#repository-map)</kbd>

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
a scrollable-tiling Wayland compositor, assembled by hand and kept in this
repository. Everything shares one machine-readable palette
([`palette.toml`](palette.toml)) and follows the selected font roles
(Departure Mono for both interface and monospace by default), so the terminal,
bar, launcher, lock screen, notifications and editor look like a single
surface. Ash is the default identity: square corners, opaque surfaces and
Departure Mono. The built-in Mac theme uses Apple's dark-mode system palette,
frosted translucent layers, rounded corners, soft shadows, compact accent
controls, Inter interface typography and JetBrainsMono Nerd Font Mono for
terminals, editors and code.

Configs are plain files managed with [GNU Stow](https://www.gnu.org/software/stow/):
they are symlinked into `~`, so any edit you make in your home directory lands
straight in the repository. There is no display manager: `fish` is the login
shell and starts `niri-session` on the first TTY.

## What's inside

| Package      | What it configures                 | Where it lives                                  |
| ------------ | ---------------------------------- | ----------------------------------------------- |
| `niri`       | window manager                     | `~/.config/niri/`                               |
| `waybar`     | status bar                         | `~/.config/waybar/`                             |
| `quickshell` | Control Center (Quickshell + QML)  | `~/.config/quickshell/control-center/`          |
| `alacritty`  | terminal                           | `~/.config/alacritty/`                          |
| `fish`       | login shell, niri autostart        | `~/.config/fish/`                               |
| `fuzzel`     | application launcher               | `~/.config/fuzzel/`                             |
| `gtklock`    | lock screen                        | `~/.config/gtklock/`                            |
| `mako`       | notifications                      | `~/.config/mako/`                               |
| `nwg-bar`    | lock / logout / power menu         | `~/.config/nwg-bar/`                            |
| `vscodium`   | editor settings                    | `~/.config/VSCodium/User/settings.json`         |
| `fontconfig` | system-wide font                   | `~/.config/fontconfig/`                         |
| `mimeapps`   | default applications               | `~/.config/mimeapps.list`                       |
| `xdg`        | XDG user directories               | `~/.config/user-dirs.*`                         |
| `git`        | git settings                       | `~/.gitconfig`                                  |
| `assets`     | fonts, OFL licences, wallpapers    | `~/.local/share/fonts/`, `~/.local/share/licenses/`, `~/Pictures/Wallpapers/` |

Beyond the configs there are a few custom pieces:

- **Control Center** (`Mod+S`, the Control Center button on the Mac bar, or
  `qs -c control-center`): three layers
  — UI, services, system. The UI never runs system commands; only the service
  layer does. The *System* page reads OS, hardware and session data; *Sound*
  controls PipeWire output/input devices, volume and mute natively; *Network*
  shows connectivity, manages Ethernet and Wi-Fi through NetworkManager
  (`Quickshell.Networking`); *Display* shows an interactive monitor layout,
  temporarily changes position, mode, scale and orientation through niri
  IPC, and flashes large numbers on the physical monitors; *Personalization*
  switches complete themes (with previews), shared color palettes (with
  swatches and names), fonts, wallpapers (thumbnails, an in-window
  import picker and five fit modes) and cursor themes and sizes (with rendered
  previews), and resets to the Ash defaults. Custom themes and palettes live
  in `~/.config/ash/themes/` and `~/.config/ash/palettes/`; imported
  wallpapers are copied to `~/.local/share/ash/wallpapers/`; the selected
  look is saved in `~/.config/ash/personalization.json`. Built-in looks are
  Ash — square corners, opaque surfaces and Departure Mono — and Mac —
  Apple's dark-mode colors, frosted translucent layers, rounded corners, soft
  shadows, compact pill controls, monochrome icons, a slightly larger (2 px)
  UI font size, Inter interface text and JetBrainsMono Nerd Font Mono for
  terminal/editor text — both driven by the same style tokens, so every page
  adapts. The UI is entirely in English. Bluetooth,
  Desktop, Input Devices, Notifications, Applications, Updates and About are
  still placeholders.
- **gtklock module** (`modules/gtklock`): shows the user name and the current
  niri keyboard layout on the lock screen.
- **Waybar calendar and workspace pager** (`modules/waybar`): a GTK 3 popup
  that opens on a click on the clock, built on first use into
  `~/.cache/waybar-calendar/`, and a niri workspace pager that keeps the
  unified Mac bar to at most four numbered workspaces, sliding the window like
  a carousel and showing a dot for each hidden side; it is built into
  `~/.cache/waybar-workspaces/waybar-workspaces.so` by `install.sh` and
  personalization applies (or manually with `scripts/waybar-workspaces`).
- **Ash theme** (`modules/ash-theme`): a VSCodium colour theme built from the
  palette.

## Install

You need Arch Linux, a regular user with `sudo`, and, for the `desktop`, `vm`
and `laptop` profiles, an AUR helper (`yay` or `paru`). Do not run it as root.

```bash
git clone https://github.com/ashleyrossmitz/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run   # see what it would do
./install.sh
```

`install.sh` installs packages for the chosen profile, stows `configs/*` and
`assets`, makes fish the login shell, refreshes the font cache, builds the
Waybar workspaces module and gtklock module, installs the Ash theme if
`codium` is present, and finishes with `scripts/check`. Its messages are in
English on purpose: the default TTY font has no Cyrillic.

| Profile   | Contents                                      |
| --------- | --------------------------------------------- |
| `core`    | git, stow, fish, python, base-devel           |
| `desktop` | `core` + niri, Waybar, terminal, the desktop  |
| `vm`      | `desktop` + `virtualbox-guest-utils`          |
| `laptop`  | `desktop` + future hardware packages (empty)  |
| `auto`    | `vm` inside VirtualBox, otherwise `desktop`   |

```bash
./install.sh --profile vm          # pick a profile explicitly
./install.sh --with optional       # cava, fastfetch, VSCodium, obsidian, orca, ...
./install.sh --skip packages,aur   # skip package installation
./install.sh --backup-conflicts    # move conflicting files aside before stow
./install.sh --verify-only         # checks and stow only
./install.sh --uninstall           # remove symlinks, module and theme
```

By default a stow conflict stops the install. With `--backup-conflicts`
existing files are moved to `~/.local/state/dotfiles/backups/`. Uninstalling
leaves packages and the login shell alone.

<details>
<summary><b>Manual install, without the script</b></summary>

<br>

```bash
sudo pacman -S stow
git clone https://github.com/ashleyrossmitz/dotfiles.git ~/dotfiles
cd ~/dotfiles
stow -d configs --no-folding -v -t ~ alacritty fish fontconfig fuzzel git gtklock mako mimeapps niri nwg-bar quickshell vscodium waybar xdg
stow --no-folding -v -t ~ assets
chsh -s /usr/bin/fish
fc-cache -f
```

`--no-folding` matters: without it stow may replace `~/.local` or
`~/Pictures` with a symlink to the repository. `chsh` takes effect on the next
login, and niri autostart does not work until then.

To remove the configs (the repository files stay):

```bash
cd ~/dotfiles
stow -d configs -D --no-folding -v -t ~ alacritty fish fontconfig fuzzel git gtklock mako mimeapps niri nwg-bar quickshell vscodium waybar xdg
stow -D --no-folding -v -t ~ assets
fc-cache -f
```

To build the gtklock module by hand (needs `gcc`, `make`, `pkg-config`, GTK 3 headers):

```bash
cd ~/dotfiles/modules/gtklock
make
sudo make install     # installs gtklock-info.so into /usr/lib/gtklock/
```

The module is tested with gtklock 5.0.0. Its major and minor version must
match gtklock's, so after a gtklock update rebuild it and check that it loads.

</details>

## Day to day

Because configs are symlinks, edit the file in `~` and commit from the repository:

```bash
cd ~/dotfiles
./scripts/check          # palette, presets, TOML/JSON, shell/Python syntax, module builds
git add -A
git commit -m "feat: ..."
git push
```

On another machine, or after a pull:

```bash
git pull
./install.sh --dry-run
./install.sh             # uses stow --restow, rebuilds the module only on change
```

`scripts/check` runs the same checks as the GitHub Actions workflow
(`.github/workflows/check.yml`, an Arch Linux container): palette, built-in
palettes and themes, TOML/JSON, shell and Python syntax, and module builds.
It needs `python3` 3.11+, `fish`, `gcc`, `make`, `pkg-config`, `gtk3` and
`gtk-layer-shell`. QML is not checked in CI; run `qs -c control-center` after
UI changes.

Palette work: `palette.toml` is the source of truth and [`PALETTE.md`](PALETTE.md)
documents it. `./scripts/palette-check` fails if a config uses a colour that is
not in the palette or if the active palette misses the documented contrast
thresholds; `./scripts/personalization validate` checks the built-in presets
against the same thresholds.

### Personalization

The Personalization page is backed by `scripts/personalization`, a Python
standard-library CLI that writes transactional changes into the repository:

```bash
./scripts/personalization state              # current look and available presets (JSON)
./scripts/personalization validate           # check palettes/ and themes/
./scripts/personalization theme ash          # apply a complete theme
./scripts/personalization palette ash        # switch the shared palette
./scripts/personalization font "Departure Mono"
./scripts/personalization wallpaper lain-wallpaper.png
./scripts/personalization fit fill           # fill, fit, stretch, center or tile
./scripts/personalization cursor Adwaita
./scripts/personalization cursor-size 24     # integer from 8 to 128
./scripts/personalization import-wallpaper ~/Pictures/photo.png
./scripts/personalization reset              # restore the Ash defaults
```

Built-in presets live in `palettes/*.toml` and `themes/*/theme.toml` (Ash
and Mac ship built in); user presets live in `~/.config/ash/palettes/` and
`~/.config/ash/themes/`. A theme manifest sets `name`, `description`,
`palette`, `font`, optional `mono_font` (defaults to `font`), `wallpaper`,
`cursor`, `cursor_size`, optional `fit` and an optional `[style]` table; Ash
omits `[style]` and gets the defaults that reproduce the original square,
opaque look. Style tokens cover corners, borders, shadows, blur,
surface/window/terminal/overlay opacity, spacing, animations, pill controls,
monochrome icons, a UI font-size delta (`font_size_delta`), a Fuzzel
selection tint (`selection_tint`), a Fuzzel transparency switch
(`fuzzel_transparent`) and a subtle glass highlight (`highlight_opacity`).
The size delta adds pixels to interface
text in the Control Center, Waybar/nwg-bar/gtklock CSS, the Waybar calendar,
Fuzzel and mako; VSCodium receives the equivalent
`workbench.experimental.fontSize`. `selection_tint` blends Fuzzel's
selection background from palette `bg-alt` toward `accent` (0–0.5) in normal
mode, and `radius_small` sets its corner radius in Fuzzel's `[border]`
block; `fuzzel_transparent` switches Fuzzel to live frosted glass with a
light graphite veil, a white `fg` prompt, cyan `match` hits and a neutral
`border` selection so it stays readable over any wallpaper or window, while
layer blur uses `saturation 0.65` and `xray false`; `highlight_opacity`
adds a subtle 1 px top highlight to glass QML surfaces and CSS
panels/shadows. Ash uses the defaults (0, 0, disabled and 0) and stays
unchanged. Niri focus rings use at least 2 px
when enabled because the overview scales windows down and a 1 px ring loses
its top and left edges; `border_width = 0` still disables the ring. Waybar
composition has its own tokens: `bar_style` (`separated` or `unified`),
`bar_radius`, `bar_opacity`, `bar_padding`, `bar_margin`, `module_spacing`
and `module_background`. Their defaults (`separated`, 0, 1.0, 0, 0, 8 and
enabled) reproduce the existing separated modules. Unified mode paints one
rounded `window#waybar` panel with `bar_padding` inside it at half that value
as module horizontal padding, resets the first modules' left margins, and
`module_background = false` removes per-module frames. A non-zero
`bar_margin` adds that top/left/right gap around the bar through the
generated layout; Mac uses 16 px to match niri's default window gaps.
`bar_style` also
selects the generated Waybar layout in `layout.jsonc` (included by
`config.jsonc`): `separated` keeps workspaces, CPU, memory and tray left,
clock centre, and network, volume and power right; `unified` keeps numbered
workspaces left, clock centre, and tray, volume, network, Control Center and
power right. The power button in both layouts opens the same `nwg-bar` menu
with Lock, Logout, Reboot and Shutdown; Mac's `nwg-bar` style block renders
the shared palette and rounded translucent style tokens so the menu matches
the bar. The unified workspaces use a local Waybar CFFI pager
(`cffi/workspaces#mac`) that talks to niri directly, shows at most four
numbered workspaces and collapses hidden sides into single dots, sliding the
four-number window like a carousel as the focused workspace moves (for
example `. 2 3 4 5 .` when workspace 5 is active out of 24); buttons keep
equal 30×30 px targets with tabular digits, click to focus and scroll to move
between workspaces, and the active workspace keeps the rounded accent pill.
The original dot-glyph `niri/workspaces` config remains in `config.jsonc` for
`separated` (Ash). Mac opts into the unified look (`bar_style = "unified"`,
radius 12, opacity 0.62, padding 8, margin 16, spacing 8 and no module
background) while Ash keeps the defaults. `font` selects interface text;
`mono_font` selects the monospace family for Alacritty, VSCodium's editor,
terminal, debug and notebook fields, and Fontconfig `Mono`/`monospace`
requests. When the two roles differ, VSCodium's
`workbench.experimental.fontFamily` also switches
its interface text (supported by the bundled VSCodium 1.143). Palette, font
and style writes rewrite the marked blocks and generated Waybar layout in
every tracked config and `Theme.qml` in one transaction;
`scripts/palette-check` and style validation check the result, and all
touched files are restored if anything fails.
Imported wallpapers are copied to `~/.local/share/ash/wallpapers/`; previews
for cursor themes are cached as PNGs in `~/.cache/ash/cursors/`. Wallpaper
startup uses `scripts/personalization wallpaper-start`, and the cursor is
applied through the optional niri include `~/.config/ash/cursor.kdl`. After an
apply the backend refreshes Waybar, mako, niri and GTK cursor settings.
Palette changes reload Waybar (`SIGUSR2`) and mako; font and theme changes
restart the running Waybar and mako so they re-read Fontconfig, while other
open applications pick up the new font after a restart. Because those applies
rewrite `Theme.qml`, the Control Center pauses its own file watcher while the
backend action runs, updates the live `Theme` properties from the result (or
shows an error), then restores watching and reloads once after the backend has
finished restarting helpers and the wallpaper. This prevents a mid-transaction
hot reload from killing the backend before `swaybg` restarts, and keeps the
selected section across the final reload, so applying anything in
Personalization stays on that page.

## Dependencies

| Group      | Programs                                                                                     |
| ---------- | -------------------------------------------------------------------------------------------- |
| Core       | `niri`, `fish`, `alacritty`, `waybar` (`waybar-git` from the AUR), `swaybg`, `mako`           |
| Desktop    | `fuzzel`, `nwg-bar`, `gtklock`, `quickshell`, `playerctl`, `networkmanager`, `pipewire`, `pipewire-pulse`, `wireplumber`, `xdg-user-dirs`, `ttf-jetbrains-mono-nerd`, `firefox` |
| Optional   | VSCodium (`vscodium-bin`), `orca`, `cava`, `fastfetch`, `github-cli`, `nano`, `obsidian`, `opencode` |

Personalization relies only on tools already in these profiles: `python3`,
`fontconfig` (`fc-list`), `swaybg`, `niri`, `waybar`, `mako`, `niri msg` and
`gsettings` from GLib (installed as a dependency of GTK/Quickshell). No extra
packages are required.

Package lists live in `packages/profiles/` (`core`, `desktop`, `vm`, `laptop`,
`optional`, `optional-aur`, `aur`). `packages/packages.txt` and
`packages/aur-packages.txt` are `pacman -Qqen` / `-Qqem` snapshots for audit
only: they include hardware-specific packages (kernel, bootloader, filesystem
tools), and the installer never uses them. The installer also does not build an
AUR helper; install `yay` or `paru` first.

## Font and theme

The default font is [Departure Mono](https://departuremono.com) 1.500, shipped
in the `assets` package (OFL licence included), so there is nothing to download.
The Mac theme uses [Inter](https://rsms.me/inter/) 4.1 as an SF Pro-style
substitute: Regular, Medium, SemiBold and Bold static faces are bundled in the
same package with their OFL licence in
`assets/.local/share/licenses/Inter/LICENSE.txt`. The selected interface
family is set explicitly in waybar, fuzzel, nwg-bar, gtklock, mako, VSCodium
interface and the Control Center theme, and `fontconfig` prepends it to
non-monospace patterns for everything else, including GTK, Electron and
browsers. The Mac theme also sets `mono_font = "JetBrainsMono Nerd Font Mono"`
(from `ttf-jetbrains-mono-nerd` in the desktop profile): it is used by
Alacritty, VSCodium's editor, terminal, debug and notebook fields, and
Fontconfig patterns that request a `Mono` family or `monospace`. Original
fonts stay as fallbacks for missing glyphs (Nerd Font icons, emoji).
Switching the theme or font in Personalization rewrites these configs and
the Fontconfig rules and validates families with `fc-list`; the Font section
lists installed monospace families plus the bundled Inter family. Selecting a
font there applies it to both roles; theme manifests can keep them separate.

The `Ash` look — warm parchment text and dusty rose accents, square corners,
opaque surfaces, Departure Mono, the lain wallpaper, the Adwaita cursor, 24 px
cursor size and fill fit — is the default and reset target. The built-in `Mac`
theme (`themes/mac/theme.toml`, palette `palettes/mac.toml`) uses Apple's
dark-mode system palette (systemGray surfaces, systemBlue accents, systemCyan
matches and system status colors) with strongly translucent frosted layers,
blurred windows and layer-shell surfaces, subtle top highlights, a larger
outer window radius than inner cards (18 px vs 12 px), soft shadows, thin
borders, compact pill controls, monochrome icons, Inter interface text, a
2 px UI font-size increase (`font_size_delta = 2`), a balanced Fuzzel glass
surface (`fuzzel_transparent = true`: 45% graphite veil, white prompt, cyan
matches and neutral `border` selection) whose live blurred backdrop is
desaturated (`saturation 0.65`) so it shows the window underneath without
amplifying wallpaper colors, a unified translucent top bar floating 16 px
from the top, left and right edges like the niri window gaps (numbered
workspaces left, clock centre, tray, sound, network, Control Center and power
right) and JetBrainsMono Nerd Font Mono for terminal/editor text on the
`mac-wallpaper.jpeg` wallpaper
(`mac-graphite.png` remains available as an alternative). Its `[style]` tokens
and the Ash defaults are rendered into the configs by
`scripts/personalization_style.py`, so switching themes updates Waybar, mako,
niri, Fuzzel, nwg-bar, gtklock, the Waybar calendar, Alacritty, VSCodium
(font family and UI size) and the Control Center together. Palettes are
stored as TOML in `palettes/` (`ash.toml`, `mac.toml`), and themes in
`themes/<name>/theme.toml` (`ash`, `mac`).

The VSCodium theme `Ash` is installed by `./modules/ash-theme/install-theme`
and selected through `workbench.colorTheme`. When the extension is installed,
palette and theme changes copy the updated theme files into it; after changing
`modules/ash-theme` sources manually, run the installer again. Remove it with
`codium --uninstall-extension local.ash-theme`.

## Repository map

```text
dotfiles/
├── configs/     # application configs (stow packages)
├── assets/      # fonts, licences, wallpapers (stow package)
├── palettes/    # built-in color palettes (ash.toml, mac.toml)
├── themes/      # built-in theme manifests (ash, mac)
├── modules/     # own extensions: gtklock, waybar calendar/workspace pager, ash-theme
├── scripts/     # own utilities: check, palette-check, personalization, ...
├── packages/    # package snapshots and installer profiles
├── install.sh   # packages + configs + modules
├── palette.toml # machine-readable palette
├── PALETTE.md   # palette documentation
└── .github/     # CI checks
```

`modules/`, `scripts/`, `palettes/` and `themes/` are not installed through
stow: modules are built separately and scripts run from the repository.

## Not in the repository

SSH keys and other secrets (`~/.ssh`, `~/.config/opencode/service.json`),
browser profiles and caches, shell history, logs and state
(`~/.local/state`), `~/.config/ash/` (active personalization state, custom
presets and generated cursor include), `~/.local/share/ash/wallpapers/`
(imported wallpapers), `~/.cache/ash/cursors/` (cursor previews), and
`fish_variables` (generated by fish, ignored by git and stow).

## License

Code and configuration are released under the MIT licence (see
[`LICENSE`](LICENSE)). Third-party material is not covered by it:

- Departure Mono: SIL OFL 1.1, text in
  `assets/.local/share/licenses/DepartureMono/LICENSE`;
- Inter: SIL OFL 1.1, text in
  `assets/.local/share/licenses/Inter/LICENSE.txt`;
- the wallpapers `assets/Pictures/Wallpapers/lain-wallpaper.png` and
  `mac-wallpaper.jpeg`: under their copyright holders' terms; the latter is a
  third-party macOS-style wallpaper. The `mac-graphite.png` wallpaper is
  original artwork created for this repository.
