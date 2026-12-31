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

## Current state (2026-12-20)

- The entire repository is in English: UI strings, documentation, config
  comments and package lists. `grep` finds no Cyrillic in text files and no
  non-ASCII file names.
- `install.sh` is implemented: profiles `core`/`desktop`/`vm`/`laptop`,
  `optional`/`optional-aur`, `auto`, `--dry-run`, `--skip`, `--with optional`,
  `--backup-conflicts`, `--uninstall`, `--verify-only`, logs and lock.
- All installer and check user messages are in English: the default console
  font has no Cyrillic, and Russian output in the TTY was broken.
  `scripts/check` forbids non-ASCII in `install.sh`, `scripts/check` and
  `modules/ash-theme/install-theme`.
- README updated: structure, quick start, profiles, package contents, checks;
  `packages/optional-packages.txt` is synchronized with the profiles.
- `scripts/check` validates `install.sh` syntax; CI runs the same checks in an
  Arch container.
- `fish_variables` is excluded from stow via `configs/fish/.stow-local-ignore`;
  the local link was replaced with a regular file preserving its contents.
- The installer completed a real install on an Arch VM with the `vm` profile:
  packages, AUR, stow, `chsh`, the gtklock module and checks all succeeded.
- Optional packages, including VSCodium, are not installed by default: they
  require `--with optional`; the `Ash` theme is installed only when `codium`
  is present.
- Control Center on Quickshell + QML: a window with sidebar navigation across
  12 sections, working *System*, *Sound*, *Display*, *Network* and
  *Personalization* pages; the rest are placeholders. The UI never calls
  `nmcli`, `pactl`, `wpctl` or `niri msg`: system data is read by
  `SystemService` (`/etc/os-release`, `/proc`, `niri --version`), audio by
  `AudioService` (`Quickshell.Services.Pipewire`), network by
  `NetworkService` (`Quickshell.Networking`), display by `DisplayService`
  (niri JSON IPC), personalization by `PersonalizationService` (backend
  `scripts/personalization`).
- `AudioService` shows output/input devices, volume, mute and default device
  selection. Volume and mute are only available on bound nodes, so the service
  keeps a `PwObjectTracker` for the current default sink/source; without it,
  `ready`, `volume`, `muted` and `volumes` remain empty. Device selection is
  done via `Pipewire.preferredDefaultAudioSink/Source`.
- `NetworkService` shows connectivity state and interface, outputs profile,
  speed and MAC for Ethernet, manages connect/disconnect, enables Wi-Fi and
  scans networks only while the page is open. The Wi-Fi password is requested
  immediately for new WPA-PSK/WPA2-PSK/SAE networks, and for saved ones after
  `connectionFailed` with `NoSecrets` or `WifiClientDisconnected`, and passed
  via `WifiNetwork.connectWithPsk()`; open and saved networks connect via
  `connect()`. The NetworkManager backend initializes lazily, so
  `ControlCenterContent` calls `NetworkService.warmUp()` at startup.
- Wi-Fi has not been tested on this VM: there is no adapter. The wired part of
  *Network* was tested live, including Ethernet disconnect/connect and the
  *Check* button.
- `DisplayService` obtains the monitor list, modes and logical positions via
  `niri msg --json outputs`. The *Display* page shows the current mode,
  resolution, refresh rate, scale, orientation, VRR and monitor details;
  changes are applied via `niri msg output` and last until niri restarts or the
  configuration is reloaded. At the top of the page is an interactive layout
  diagram: monitors are dragged with the mouse, the selected monitor is
  highlighted and its settings are shown below, the *Identify* button shows
  large numbers on each physical monitor, and the *Apply* button sends new
  positions. The resolution list scrolls inside the card; the refresh rate is
  tied to the selected resolution.
- Personalization: *Personalization* page backed by `scripts/personalization`
  and Python modules `personalization_lib.py`, `personalization_palette.py`,
  `personalization_style.py` and `personalization_cursor.py`. It switches
  complete themes with style-aware previews, shared palettes with swatches
  and names, fonts (installed monospace families, bundled Inter and the active
  font), wallpapers with thumbnails, an in-window `FolderListModel` import
  picker and five fit modes, cursor themes with rendered previews and cursor
  sizes, and resets to Ash. Built-in presets: `palettes/ash.toml`,
  `palettes/mac.toml`, `themes/ash/theme.toml`, `themes/mac/theme.toml`; user
  copies live under `~/.config/ash/palettes/` and `~/.config/ash/themes/`;
  state is in `~/.config/ash/personalization.json`; imported wallpapers in
  `~/.local/share/ash/wallpapers/`; cursor previews in `~/.cache/ash/cursors/`.
  Theme manifest keys: `name`, `description`, `palette`, `font`, optional
  `mono_font` (defaults to `font`), `wallpaper`, `cursor`, `cursor_size`,
  optional `fit` and optional `[style]` (radii,
  border widths, shadow, blur, surface/window/terminal/overlay opacity,
  spacing, animations, title size, pill controls, monochrome icons,
  notification geometry, card background opacity, icon/body typography,
  low/critical urgency roles, calendar padding and gap, Fuzzel selection tint
  and transparency, glass highlight opacity, Waybar composition). Ash omits
  `[style]` and uses defaults that reproduce the original square opaque look;
  Mac sets rounded corners with outer `window_radius = 18` above card
  `radius = 12`, strongly translucent layers (`surface_opacity = 0.66`,
  `window_opacity = 0.72`, `terminal_opacity = 0.82`, `bar_opacity = 0.62`),
  soft shadows, blur, subtle top highlights, pill controls, monochrome icons,
  a unified top bar, polished Mako notifications (360 px cards, 40 px
  rounded icons, smaller body, muted low urgency, sharp 60% translucent card
  background without layer blur, translucent critical surface) and a
  token-styled calendar popup (8 px gap below the bar, centered under the
  clock, rounded translucent frame/header, 12 px padding, accent-blue day
  names and selected pill), with Inter
  for interface and JetBrainsMono Nerd Font
  Mono for terminal/editor text, with the Apple dark-mode system palette on
  `mac-wallpaper.jpeg`; `mac-graphite.png` stays as an alternative. Style
  tokens and palette colors are rendered into marker blocks in niri,
  Alacritty, Fuzzel, mako, Waybar/nwg-bar/gtklock CSS, the Waybar calendar,
  `Theme.qml` and the generated Waybar `layout.jsonc`.
  Palette, font and style writes are transactional, validated by
  `scripts/palette-check`/`fc-list`/style validation, and roll back all files
  on failure. Palette validation also enforces WCAG contrast rules
  (`fg` >= 7:1, `fg-muted` >= 4.5:1, `fg-subtle`/`accent`/`warning`/`error`
  >= 3:1 on all four opaque surfaces, and `accent` >= 4.5:1 on `bg`) for
  built-in presets and the active palette; `PALETTE.md` documents the rules
  and the built-in Mac palette's Apple sources and derivations. Palette
  applies re-render the current style markers with the
  new colors; font applies keep the style intact. Cursor theme/size write
  `~/.config/ash/cursor.kdl`; niri includes it optionally. Wallpaper startup
  and changes call `scripts/personalization wallpaper-start` / `swaybg`.
  Palette changes reload Waybar (`SIGUSR2`), mako and niri; font/theme
  changes restart a running Waybar and mako so Pango re-reads Fontconfig (the
  2026-12-18 Waybar font fix).
- Font roles: `font` drives interface surfaces (Waybar, Fuzzel, mako, nwg-bar,
  gtklock, Control Center `Theme.qml`, calendar popup, Fontconfig non-Mono
  patterns and VSCodium markdown/scm plus `workbench.experimental.fontFamily`);
  `mono_font` drives Alacritty, VSCodium editor/chat/terminal/debug/notebook
  fields and Fontconfig `Mono`/`monospace` patterns. When both roles are equal
  (Ash, or a manual font pick) Fontconfig keeps the single prepend rule and
  VSCodium omits the workbench override; the generated files stay
  byte-identical to the previous baseline. `sync_state` reads the interface
  role from `Theme.qml` and the mono role from Alacritty. VSCodium 1.143
  was inspected to confirm `workbench.experimental.fontFamily` feeds the
  workbench UI font variable.
- UI font size scaling: style token `font_size_delta` (`fontSizeDelta` in
  `Theme.qml`, default 0, Mac 2) adds pixels to interface typography.
  `Theme.fontSize(base)` applies it to Control Center text (the page title
  already uses `titleSize` and is not wrapped), theme previews use the
  previewed theme's delta, and card/button heights grow with the delta so
  text does not clip. Native renderers add the same delta: Waybar/nwg-bar/
  gtklock CSS in px, Fuzzel/mako/calendar in points (px × 0.75), and
  VSCodium `workbench.experimental.fontSize` (13 + delta). At delta 0 all
  outputs, including the omitted VSCodium key, match the Ash baseline.
- Fuzzel selection contrast: style token `selection_tint` (`selectionTint`,
  real 0..0.5, default 0, Mac 0.45) blends palette `bg-alt` toward palette
  `accent` in sRGB in normal mode. `apply_style` writes selection RGB/alpha
  plus the mode-specific role colors; `palette-check` reads `selectionTint`
  and `fuzzelTransparent` from `Theme.qml` and checks the active mode, and
  style validation rejects stale RGB/alpha and prompt/match colors. Applying
  a palette re-renders the style, so mode colors survive palette changes. At
  0 with transparent false the color is `bg-alt`, keeping Ash byte-identical
  (`selection=2a1d33ff` on Ash, `selection=242426ff` under the Mac palette).
  Transparent mode replaces the blue-tinted selection with neutral palette
  `border` (`selection=48484ae6` on Mac; `fg` 9.12:1, `match` 5.3:1),
  `prompt=fg` (`ffffffff`) and `match=match` (`64d2ffff`). Fuzzel's `[border]`
  block carries `width`, `radius` and `selection-radius` (from
  `radius_small`); `selection-radius` must not be placed in `[main]` because
  Fuzzel rejects it there.
- Fuzzel transparency and radius hierarchy: style token `fuzzel_transparent`
  (`fuzzelTransparent`, bool, default false, Mac true) switches Fuzzel to a
  live frosted-glass surface: a 45% alpha palette `bg` graphite veil
  (`background=1c1c1e73` on Mac), neutral `border` selection at 90%
  (`selection=48484ae6`), `fg` prompt, palette `match` hits
  (`match=64d2ffff`) and `border` at 0.85 alpha with blur
  (`border=48484ad9`); non-transparent mode keeps `surface_opacity`,
  selection `min(1.0, surface_opacity + 0.08)`, tinted blend and border
  `0.72`. Style validation checks both alpha sets and prompt/match/selection
  colors. Niri layer rules emit `background-effect { blur true; xray false }`
  so blur samples the actual window/content below layer surfaces (Fuzzel
  over Alacritty) instead of only the wallpaper; the launcher rule adds
  `saturation 0.65` to keep vivid wallpaper backgrounds balanced, while
  window rules keep niri's xray blur. Mac sets `window_radius = 18` larger
  than card `radius = 12` and `radius_small = 7`, plus `shadow_blur = 32.0`,
  `shadow_opacity = 0.4`, `shadow_offset = 8.0` and `highlight_opacity = 0.08`
  (see below); Ash keeps radius 0 and no shadow/blur.
- Glass highlights: style token `highlight_opacity` (`highlightOpacity`, real
  0..0.5, default 0, Mac 0.08) exposes `Theme.highlight` and drives
  `css_highlight`/`css_box_shadow` (`inset 0 1px 0 rgba(255, 255, 255,
  alpha)` prepended to Waybar/nwg-bar/gtklock/calendar box-shadows) and the
  reusable `ui/GlassHighlight.qml` top line on the Control Center window,
  settings cards and wallpaper picker; `ThemePreview` mirrors the top line
  for previewed windows/cards. At 0 Ash emits `box-shadow: none`/no QML
  highlight and stays byte-identical.
- Niri focus ring: rendered from `border_width` with a minimum of 2 px when
  enabled (`border_width = 0` stays 0). The overview scales windows by about
  0.5, and a 1 px ring loses its top and left edges there; the Mac theme keeps
  its other CSS borders at 1 px while its window ring uses 2 px, and Ash
  already uses 2 px.
- Waybar composition tokens: `bar_style` (`barStyle`, string enum
  `separated`/`unified`, default `separated`), `bar_radius` (`barRadius`,
  0..40, default 0), `bar_opacity` (`barOpacity`, 0.25..1.0, default 1.0),
  `bar_padding` (`barPadding`, 0..32, default 0), `bar_margin` (`barMargin`,
  0..48, default 0), `module_spacing` (`moduleSpacing`, 0..32, default 8) and
  `module_background` (`moduleBackground`, bool, default true).
  `bar_style = unified` emits one `window#waybar` panel from `bar_radius`,
  `bar_opacity`, `bar_padding` (as padding on `window#waybar > box`, since
  window padding does not grow the layer surface) and the theme border/shadow
  tokens, emits `module_spacing` as module `margin-left` with zero margins for
  workspaces/clock/tray, sets module horizontal padding to half
  `bar_padding`, and `module_background = false` makes module cards
  transparent with no border/shadow. `bar_style` also selects the generated
  `configs/waybar/.config/waybar/layout.jsonc` included by `config.jsonc`:
  `separated` keeps Ash's original modules and dot-glyph `niri/workspaces`
  config in `config.jsonc`; `unified` lists `cffi/workspaces#mac` on the left
  with the cached `module_path` for `modules/waybar/waybar-workspaces.c` and
  scroll actions (`on-scroll-*` → `scroll-up`/`scroll-down`), with clock
  centre and tray/volume/network/Control Center/power right. `custom/power`
  reuses the shared `config.jsonc` module (`on-click: nwg-bar`) and existing
  four-action `nwg-bar` menu (Lock/Logout/Reboot/Shutdown). Unified CSS zeroes
  `#custom-power`'s separated-bar right margin so both unified panel edges
  keep the same inset. The pager queries
  niri (`Workspaces` + `EventStream` worker), filters to the bar output from
  the window CSS class, shows at most four numbered buttons and collapses
  hidden sides to one `•` dot each; the four-number window follows the
  focused workspace (`start = clamp(focused - 3, 0, count - 4)`). Buttons
  keep click-to-focus, scroll navigation, `niri-workspace`/`focused`/
  `active`/`urgent`/`empty`/`current_output` classes, equal 30×30 px targets
  (`min-width: 30px`, `min-height: 30px`, `padding: 0`) and tabular digits.
  A non-zero `bar_margin` adds `"margin": "<n> <n> 0 <n>"` at
  the start of the generated layout, floating the bar from the
  top/left/right edges. Mac opts into
  unified mode (`bar_style = "unified"`, radius 12, opacity 0.62, padding 8,
  margin 16 matching niri's default window gaps, spacing 8, transparent
  modules); unified Waybar also gets a niri layer rule with radius 12,
  shadow and non-xray blur. Ash defaults reproduce its separated modules
  byte-identically
  with an empty marker block, separated layout and no margin. Style
  validation rejects a stale layout and rejects invalid enum values;
  rollback restores it with the other style files. String tokens are
  validated against `STYLE_CHOICES` and serialized as quoted QML strings.
- Notifications (Mako): style tokens `notification_padding`,
  `notification_margin`, `notification_outer_margin`, `notification_opacity`,
  `notification_width`, `notification_height`, `notification_icon_size`,
  `notification_icon_radius`, `notification_body_style`,
  `notification_low_border_role` and `notification_critical_opacity`.
  `mako_style_body` renders the main background from `notification_opacity`
  (default 1.0 → opaque Ash `#1c171d`; Mac 0.6 → `#1c1c1e99`) and adds
  width/height/max-icon-size/icon-border-radius/format only when non-default;
  the default marker block matches Ash byte-identically. Mac sets padding 14,
  margin 10, outer margin 6 (16 px top/right inset aligned below the floating
  bar), width 360, height 180, icon size 40, icon radius 8, `smaller` body
  (`<b>%s</b>` title plus smaller body span), low border `border` and critical
  opacity 0.86 (`#2c2c2edb`). Urgency lines live outside the marker block:
  `apply_style` rewrites `[urgency=low] border-color` and
  `[urgency=critical] background-color`, style validation checks them, and
  `palette-check` reads `notificationLowBorderRole`/`notificationCriticalOpacity`/
  `notificationOpacity` from `Theme.qml` so palette switches and main
  background alpha stay validated. Niri's `^notifications$` layer rule omits
  layer and popup `background-effect` blur and the layer shadow (Mako's
  surface includes transparent margins; blur/shadow painted a visible
  backdrop around cards) while keeping only radius/popup metadata; other
  layer rules keep blur and shadow. Mako's 12.5 pt Inter comes from
  `font_size_delta = 2`.
- Waybar calendar: style token `calendar_gap` (`calendarGap`, int 0..32,
  default 4, Mac 8) plus the complete theme CSS is rendered into marker
  blocks in `modules/waybar/calendar-popup.c`. The `calendar-layout` block
  emits `CALENDAR_TOP_MARGIN` from `calendar_gap` and
  `CALENDAR_CLOCK_OFFSET` from `module_spacing` for separated bars (Ash 8)
  or 0 for unified bars (Mac), matching `#clock`'s `margin-left`. The
  `theme-style` block always emits frame surface/border/radius/shadow,
  transparent calendar/view backgrounds, font size, padding, header
  surface/border/radius/padding, buttons/hover, day-name highlight,
  active/selected/indeterminate dates and day-number padding from tokens
  and palette roles. Ash defaults keep square opaque styling, `@cal_bg_alt`
  hover, `6px 4px` header / `2px 3px` day padding and 4 px gap/8 px offset;
  Mac uses padding 12/gap 8, rounded translucent frame/header, accent-blue
  bold day names and selected pill, and `8px 6px` / `3px 4px` padding.
  Validation checks layout markers, palette defines and complete CSS; the
  committed Ash baseline includes the rendered Ash calendar CSS and
  `calendarGap: 4`.
- The Control Center theme takes colors from `palette.toml` and style tokens
  from `Theme.qml` (checked by `palette-check` and style validation); the
  default font is Departure Mono. `Theme` color properties, `fontFamily` and
  the 51 style tokens are writable so `PersonalizationService` updates the UI
  immediately from action results; derived surfaces, `accentSoft`, `hover`,
  `highlight`, `overlay` and `accentText` adapt controls. `shell.qml` uses a
  transparent `FloatingWindow` with a rounded surface backdrop, rounded
  mask/blur region, border overlay and `GlassHighlight` top line; the sidebar
  has matching left corner radii. Ash
  defaults (`windowRadius` 0, opaque surfaces, no shadow/blur, square
  geometry) reproduce the original look; Mac enables rounded
  translucent chrome. `PersonalizationService` pauses Quickshell file watching
  for actions that rewrite `Theme.qml` (theme, palette, font, reset), applies
  the result to the writable `Theme` properties, restores watching and reloads
  once after the backend (including wallpaper and helper restarts) finishes;
  `PersistentProperties` (`controlCenterNavigation`) preserves the selected
  section across that reload so Personalization changes do not jump back to
  System, and the mid-transaction reload cannot kill the backend before
  `swaybg` restarts. `FloatingWindow.onClosed` calls `Qt.quit()`, so a
  compositor close exits the process instead of leaving a hidden window that a
  later watcher reload could resurrect. The launcher serializes its
  check-and-launch with a per-user runtime `flock` inherited across `exec qs`,
  so concurrent `Mod+S`/bar invocations focus one window rather than starting
  another process.
- `quickshell` was added to the `desktop` profile and the `packages.txt`
  snapshot; README, both stow commands and dependencies were updated.
- Verified live: launching `qs -c control-center`, the window and navigation,
  *System* page data, volume, mute and devices on *Sound*, Ethernet on
  *Network*, changing resolution/refresh rate/scale/orientation and monitor
  position on *Display*, the *Personalization* page at 1120×760 (theme,
  palette, font, wallpaper, fit, cursor-size and reset actions; picker
  directory navigation, selection and import; live palette/font/theme updates
  and hot reload staying on Personalization; Waybar/mako font refresh), hover,
  closing with `Esc`,
  pressing `Mod+S` again without a second window. The two-monitor layout was
  tested on a mockup. `scripts/check` and `niri validate` pass.
- A0-1 verified on 2026-12-25 in an isolated fake-HOME harness and live via
  Personalization Mac<->Ash and reset: one process, one window, same PID and
  window ID, section 5 preserved across each soft reload, lock held only by
  `qs`; compositor close exited the process and released the lock; immediate
  relaunch, concurrent cold launches, concurrent launches during reload,
  stale-runtime-after-SIGKILL and workspace switch each ended with exactly one
  window/process; Ash files restored cleanly and all checks passed.
- Mac P1-4 verified on 2026-12-25: style schema/`Theme.qml`/payload carried
  `fuzzel_transparent` and `highlight_opacity`; live Mac screenshots showed
  the 18 px outer window/12 px cards with top highlights, translucent glass
  and underlying Alacritty, Fuzzel over Alacritty and over blurred wallpaper
  with readable text/selection/border (`background=1c1c1e00`,
  `selection=184f88db`, `border=48484ad9`), and the unified bar layer rule
  with `xray false` on layer blur; isolated apply/rollback restored files
  byte-identically and rejected a corrupt Fuzzel alpha; Mac→Ash reset matched
  HEAD generated configs byte-for-byte with Ash screenshots unchanged and no
  runtime errors. Static checks passed (`py_compile`, `personalization
  validate` = `OK: 2 palettes, 2 themes`, `palette-check`, `scripts/check`,
  `niri validate`, `fuzzel --check-config`, `git diff --check`, GTK3 CSS
  parse). Follow-up 2026-12-26 balanced Fuzzel to `background=1c1c1e73`,
  `prompt=ffffffff`, `match=64d2ffff`, `selection=48484ae6` and launcher blur
  `saturation 0.65` after live wallpaper/Alacritty screenshot comparisons.
- Mac P1-8 verified on 2027-01-01: live Mac calendar popup launched via
  `scripts/calendar-popup` (rebuilt cache binary, exclusive
  `waybar-calendar` overlay) opened below the floating bar; clock glyphs
  spanned x=863..1055 (center 959.0) and the calendar frame x=789..1130
  (center 959.5), with bar bottom at y=63 and frame top at y=72 (8 px gap).
  Screenshot showed the rounded translucent frame, card header, accent-blue
  bold day names, selected accent pill, 12 px padding and `8px 6px` /
  `3px 4px` header/day padding; closing removed the overlay. Isolated harness
  passed Ash baseline compile/CSS parse, invalid `calendar_gap`/unknown
  token/missing QML property rejection, layout derivation for
  separated/unified/custom spacing, custom token CSS derivation, stale
  layout/CSS marker and corrupt palette rejection, transactional rollback,
  Mac apply/CSS parse/palette/font switches and byte-identical Ash reset;
  extracted CSS parsed by the GTK 3 CSS parser, calendar C compiled, and
  `./scripts/check`, `./scripts/palette-check` and
  `./scripts/personalization validate` passed.
- Mac P1-7 follow-up verified on 2026-12-27: live low/normal/critical
  notifications over the sharp wallpaper (`/tmp/opencode/p17-shadow-final.png`
  and crop `p17-shadow-final-crop.jpg`) show no blurred or shadowed halo
  outside the 360 px cards, and a pixel diff against the no-notification
  baseline has zero changed pixels outside the three card rectangles;
  `#1c1c1e99` cards let the wallpaper show through with readable text, critical
  stays `#2c2c2edb` with red border and low priority uses muted text. Isolated
  harness verified Ash baseline/reset byte-identical, Mac apply with Niri
  notification blur and shadow omitted while other layers keep both, Mac
  palette-switch validation, 17 invalid token cases, corrupt main alpha/
  marker/urgency rejection and transactional rollback; `./scripts/check`,
  `./scripts/palette-check` and `./scripts/personalization validate` passed.
- Mac P1-7 verified on 2026-12-27: live low/normal/critical Mako
  notifications rendered 360 px wide cards with dynamic ~106 px height,
  10 px gaps, 16 px top/right insets aligned below the floating bar, 40 px
  rounded icons, bold title/smaller body, muted low-priority text, neutral
  borders and translucent critical surface (`2c2c2edb`, red border) without
  truncation; `makoctl list -j` confirmed all three urgencies. Isolated tests
  verified Ash baseline/reset byte-identical (Mako matches HEAD), Mac
  apply/palette switches, 14 invalid token cases, corrupt Mako/marker
  rejection by style validation and palette-check, and transactional rollback;
  `./scripts/check` and `./scripts/personalization validate` passed.
- Mac P1-6 verified on 2026-12-26: the unified Mac layout appends the shared
  `custom/power` module after `custom/control-center`; its existing
  `on-click: nwg-bar` opens the unchanged four-action menu (Lock, Logout,
  Reboot, Shutdown) styled by the Mac `nwg-bar` theme marker (rounded cards,
  frosted surface, Inter 16 px, accent focus/active states). Live screenshots
  showed the power glyph at the right edge with symmetric bar inset; the
  nwg-bar menu opened and rendered all four themed buttons. Isolated tests
  verified Ash's separated layout/style and nwg-bar baseline stay
  byte-identical, Mac layout/CSS validate and roll back on corrupt layout,
  and static checks passed.
- Mac P1-5 verified on 2026-12-26: unified `layout.jsonc` uses the local
  `cffi/workspaces#mac` pager built into `~/.cache/waybar-workspaces/`;
  live Mac screenshots with workspace 1, 5 and 24 active (out of 24) showed
  `1 2 3 4 •`, `• 2 3 4 5 •` and `• 21 22 23 24` with equal 30×30 px buttons,
  centred digits and the active accent pill; the C fake-Niri harness verified
  pagination boundaries, dot sides, urgent/empty classes, click/scroll IPC
  actions, output filtering and worker refresh; Ash's separated layout/dot
  glyphs stayed byte-identical in isolated HEAD tests and live Mac↔Ash reset,
  with transactional rollback restoring corrupt layout changes; static checks
  passed.
- Mac theme and style system verified live on 2026-12-20: applied `theme mac`
  from Ash (rounded translucent Control Center and sidebar, Inter, Mac
  palette/wallpaper, pill Waybar modules, rounded niri window rule/mako/fuzzel,
  layout options and calendar), switched fonts Departure Mono ↔ Inter with
  Waybar/mako PIDs restarting while style stayed Mac, switched palettes
  Ash ↔ Mac with Waybar/mako reloading in place and style tokens preserved,
  then reset to Ash; repo files matched the pre-test baseline byte-for-byte.
  Temp-repo round trip Mac→Ash also matched byte-for-byte; `niri validate -c`,
  GTK CSS parsing (Waybar/nwg-bar/gtklock/calendar), calendar C compile and
  both module builds passed; `scripts/personalization validate` and
  `scripts/palette-check` pass. QML hot reload loaded without runtime errors;
  one temporary preview harness used only to screenshot the Personalization
  page and wallpaper picker.
- Limitation: `extra/quickshell` is built against Qt 6.12.0 while the system
  has been updated to 6.12.1, so a crash warning is printed at startup. The
  package must be rebuilt after the Qt update. Other open applications still
  need their own restart to pick up a new font or palette.
- `main` is synchronized with `origin/main`; the Ash/Mac theme branch is
  merged and pushed after checks pass.

## Where to find details

- `.ai/ARCHITECTURE.md` — layers, modules, flows, placement rules.
- `.ai/DECISIONS.md` — decision log and rejected options.
- `.ai/ROADMAP.md` — done, active plan order, next, path to the
  distribution.
- `.ai/MAC_THEME_PLAN.md` — Mac theme requirements, priorities and work log.
- `.ai/ASHOS_PLAN.md` — cross-theme and AshOS plan: urgent Control Center
  fix, live/theme wallpapers, Waybar keyboard layout, screenshot tool, Ash
  animations/Chibi Lain and optimization.
- `.ai/SESSION_LOG.md` — session log and next step.
- `.ai/KNOWN_ISSUES.md` — bugs, tech debt, intentional oddities.
- `README.md` — user documentation; `PALETTE.md` — palette.
