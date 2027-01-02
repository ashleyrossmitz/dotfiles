# Architecture

Updated: 2027-01-01

## Layers

The repository is split into five layers. Upper layers use lower ones, not the
reverse: configs contain no sources, and modules are not deployed via stow.

| Layer | Where | Purpose |
| --- | --- | --- |
| 1. Dependencies | `packages/profiles/`, `packages/*.txt` | installer profiles and package snapshots |
| 2. Configs | `configs/<app>/` | dotfiles mirroring the `~` structure for stow |
| 3. Appearance | `palette.toml`, `PALETTE.md`, `palettes/`, `themes/`, `assets/`, `configs/fontconfig`, `modules/ash-theme` | colors, fonts, wallpapers, VSCodium theme, theme manifests, style tokens |
| 4. Local code | `modules/gtklock`, `modules/waybar`, `scripts/` | extensions and utilities built separately |
| 5. Deployment | `install.sh`, `README.md`, `.github/workflows/check.yml` | installation, checks, environment recovery |

## Flows

### Session start

```text
TTY1 -> fish (login)
     -> niri-session
     -> systemd user niri.service + D-Bus
     -> niri
        -> waybar
        -> scripts/personalization wallpaper-start
           -> swaybg (configured wallpaper and fit mode)
        -> mako
```

There is no display manager. Autostart conditions: `status is-login`, empty
`WAYLAND_DISPLAY`, `XDG_VTNR=1`, empty `NIRI_AUTOSTART`. On other TTYs and
inside an already running session niri does not start.

### Installation

```text
install.sh
  -> argument parsing; auto: VirtualBox -> vm, otherwise desktop
  -> preflight: Arch Linux, not root, required commands
  -> profiles: core + desktop + (vm|laptop); optional with --with
  -> check the AUR helper (yay/paru)
  -> plan and confirmation (--yes for non-interactive runs)
  -> sudo pacman -S --needed; AUR helper -S --needed
  -> stow -n -> conflicts: stop or backup
  -> stow --no-folding --restow for configs/* and assets
  -> chsh -s /usr/bin/fish; fc-cache -f
  -> make/install gtklock; Ash theme if codium is found
  -> scripts/check, niri validate, stow check
```

`install.sh` is idempotent: a repeated run reapplies stow and skips an already
installed module/theme. `--dry-run` prints commands and does not change the
system; if `stow` or the AUR helper is missing, dry-run continues the plan with
a warning while a real run fails. `--skip` disables individual stages,
`--uninstall` removes stow links, the module and the theme, but not packages or
the login shell, `--verify-only` runs checks only. Logs, the lock file and
conflict backups live in `~/.local/state/dotfiles/`.

### Palette

```text
palette.toml  --(manual use)-->  configs/*, modules/ash-theme
      |                                            |
      |                                            v
      +-----> scripts/palette-check <---- PALETTE.md (documentation)
```

`palette.toml` is the only source of values. Configs contain plain hex values,
and `palette-check` verifies that every color in the checked files exists in
the palette, that key roles match tokens and that the active palette meets
the WCAG contrast thresholds. `scripts/personalization validate` checks the
same contrast rules for every built-in preset. `PALETTE.md` is parsed to check
that the main and ANSI tables are in sync; its contrast rules and Mac
provenance notes are documentation. Programs are not required to read
Markdown.

Checked: Alacritty, Niri, Waybar, the Waybar calendar, Fuzzel, nwg-bar, gtklock,
Mako and the `Ash` theme for VSCodium. Fish is not checked: it uses terminal
ANSI color names.

### Personalization

```text
Control Center PersonalizationPage
  -> PersonalizationService (QML singleton, Process calls)
     -> scripts/personalization <command>
        -> personalization_lib.py (state, discovery, apply, import, reset)
        -> personalization_palette.py (transactional palette/font rewrites)
        -> personalization_style.py (style schema, marker renders, validation)
        -> personalization_cursor.py (Xcursor parse, preview PNG)
        -> scripts/palette-check (validation + rollback on failure)
```

State lives in `~/.config/ash/personalization.json`. Built-in presets come
from `palettes/*.toml` and `themes/*/theme.toml` (Ash and Mac); user presets
override by id from `~/.config/ash/palettes/` and `~/.config/ash/themes/`. A
theme manifest contains `name`, `description`, `palette`, `font`, optional
`mono_font` (defaults to `font`), `wallpaper`,
`cursor`, `cursor_size`, optional `fit` and optional `[style]`. Style tokens
cover corners, borders, shadows, blur, surface/window/terminal/overlay
opacity, spacing, animation timing, pill controls, monochrome icons,
notification background/geometry/typography/urgency (card background
opacity, width, max height, icon size/radius, smaller body format, low-border
palette role, critical background opacity), calendar padding and gap, Waybar
composition (enum
`bar_style`, `bar_radius`, `bar_opacity`, `bar_padding`, `bar_margin`,
`module_spacing`, `module_background`), a `font_size_delta` UI size increase
(default 0; Mac 2), a `selection_tint` Fuzzel highlight blend (default 0; Mac
0.45, maximum 0.5), a `fuzzel_transparent` switch (default false; Mac true)
and a `highlight_opacity` top-highlight token (default 0; Mac 0.08); Ash
omits `[style]` and uses the defaults that reproduce its original square,
opaque geometry and separated modules. `font` selects interface text
and `mono_font` selects the monospace family for Alacritty, VSCodium
editor/terminal/debug/notebook fields and Fontconfig `Mono`/`monospace`
patterns; when they differ, VSCodium also receives
`workbench.experimental.fontFamily` and UI text fields use `font`.
`personalization_style.py` renders those tokens into marker blocks in niri,
Alacritty, Fuzzel, mako, Waybar/nwg-bar/gtklock CSS, the Waybar calendar and
`Theme.qml`, writes the generated Waybar `layout.jsonc` (included by
`config.jsonc`) from `bar_style` and `bar_margin` (unified lists
`cffi/workspaces#mac` with scroll actions and reuses `custom/power` after
`custom/control-center` while separated keeps the original dot-glyph
`niri/workspaces` module), writes the per-user
`~/.config/ash/waybar-workspaces.jsonc` include holding the absolute
`module_path` cache location (so the tracked layout stays portable), updates
Fuzzel/mako/VSCodium UI font sizes
(VSCodium `workbench.experimental.fontSize = 13 + delta`, omitted at 0;
Pango/GTK sizes converted from px to pt), renders Mako's main background from
`notification_opacity`, emits marker overrides (`width`, `height`,
`max-icon-size`, `icon-border-radius`, `format`) only when non-default and
rewrites `[urgency=low] border-color` and `[urgency=critical] background-color`
outside the marker block, derives Fuzzel's normal-mode
selection color by blending palette `bg-alt` toward `accent` with
`selection_tint`, renders Fuzzel's `[border]` block with `width`, `radius`
and `selection-radius` (`radius_small`; Fuzzel 1.15 rejects `selection-radius`
in `[main]`, failing `--check-config`), applies `fuzzel_transparent`
live-glass rules (45% `bg` veil, neutral `border` selection, `fg` prompt and
`match`-token hits with higher selection/border alpha) plus
`highlight_opacity` top highlights in CSS and QML, sets launcher layer blur
to `saturation 0.65`, raises an enabled 1 px niri focus ring to 2 px (Niri
26.04's overview scales windows roughly in half, making a 1 px ring
sub-pixel and losing top/left edges, and there is no separate overview
focus-ring width setting), adds `background-effect` blocks
with `xray false` on layer surfaces so blur samples the content below them
(except `^notifications$`, where Mako's transparent surface margins would
paint a blurred/shadowed backdrop outside the cards; that rule keeps only
radius and popup radius without layer/popup blur or layer shadow), and
validates the resulting files including the layout file. In unified mode
the bar pads its inner box, because CSS padding on `window#waybar` does not
grow Waybar's layer surface, sets module horizontal padding to half
`bar_padding`, styles workspace buttons as equal 30×30 px tabular targets
with centered digits and side dots (`#workspaces .workspace-dot`), zeroes
the rightmost `#custom-power` margin inherited from the separated bar so both
panel edges keep the same inset, and emits Waybar's outer `margin` from
`bar_margin` so the bar aligns with the niri window gaps. Before a unified
style is applied to a running bar, the backend
runs `scripts/waybar-workspaces` to ensure the cached CFFI module exists.
Imported
wallpapers are copied to `~/.local/share/ash/wallpapers/`; cursor previews
are rendered to `~/.cache/ash/cursors/`.

Palette changes copy the chosen palette into `palette.toml`, rewrite every
checked config plus `Theme.qml` and the VSCodium theme source in one file
transaction, and re-apply the current style markers and UI font sizes with
the new palette colors. Font changes rewrite every family reference and
validate the family with `fc-list`, preserving the active style sizes. When `font` and `mono_font` differ,
interface configs (Waybar, Fuzzel, nwg-bar, gtklock, mako, calendar popup,
`Theme.qml`, VSCodium markdown/scm/workbench) use `font`, while Alacritty,
VSCodium editor/chat/terminal/debug/notebook fields and Fontconfig
`Mono`/`monospace` patterns use `mono_font`; when both are equal, the
generated single-role files are identical to Ash's original baseline.
`sync_state` syncs the interface family from `Theme.qml` and the mono family
from Alacritty. If `scripts/palette-check` or
validation fails, all touched files are rolled back byte-for-byte. Applying
a theme or reset runs palette, font, style, cursor include, fit, wallpaper
and GTK settings in one backend action. Cursor theme and size are written to
`~/.config/ash/cursor.kdl`, loaded by niri through an optional include.
Wallpaper startup and changes run `swaybg` with the selected fit mode. After
a palette apply the backend signals Waybar (`SIGUSR2`), reloads mako and
reloads niri. Font and theme applies restart the running Waybar and mako
instead, because Pango/Fontconfig cache `fonts.conf` at process start;
helpers are stopped with `pkill -TERM` and started again through
`niri msg action spawn` (with a detached spawn fallback). The backend also
sets the GTK cursor via `gsettings`. Rewriting `Theme.qml`
would trigger Quickshell's file watcher while the backend is still running,
so for actions that rewrite it (theme, palette, font, reset)
`PersonalizationService` pauses watching (`Quickshell.watchFiles = false`),
applies the action result to the writable `Theme` singleton properties, and
restores watching (including on startup error) after the process exits. On
success it then calls `Quickshell.reload(false)` once, after the backend has
finished restarting helpers and `swaybg`, so the transaction cannot be killed
mid-write and the QML scanner picks up the final files. `ControlCenterContent`
keeps the selected section across that reload in a `PersistentProperties`
object (`reloadableId` `controlCenterNavigation`), so the reload does not jump
back to System; non-theme actions leave file watching enabled.

### Control Center

```text
Mod+S / Mac bar Control Center button -> scripts/control-center
      -> per-user flock in XDG_RUNTIME_DIR (fd inherited by qs)
      -> niri msg --json windows (focus existing)
      -> qs -c control-center
         -> shell.qml: FloatingWindow + Esc + onClosed quit
         -> ui/: Sidebar, 12 sections, pages
         -> services/: QML singletons
            SystemService          -> /etc/os-release, /proc, niri --version
            AudioService           -> Quickshell.Services.Pipewire
            NetworkService         -> Quickshell.Networking
            DisplayService         -> niri msg --json outputs / niri msg output
            PersonalizationService -> scripts/personalization (Process)
```

The launcher serializes window lookup and launch with a per-user runtime
`flock` kept open across `exec qs -c control-center`; concurrent invocations
wait for and focus the existing window instead of spawning another process.
Do not use `qs -n`: stale Quickshell instance directories in the runtime
directory can make it falsely detect a running instance and block relaunch;
the launcher relies on the Niri window check and `flock` instead.
`FloatingWindow.onClosed` calls `Qt.quit()`, so closing through the compositor
exits the process and no hidden old process remains for a watcher reload to
resurrect after a theme change.

The UI layer only displays state and calls service methods. Pages do not run
`nmcli`, `pactl`, `wpctl` or `niri msg` and do not parse their output.
`SystemService` reads files and the niri version; `AudioService` filters
`Pipewire.nodes` by audio nodes, keeps the current default sink/source in
`PwObjectTracker` (otherwise `volume`, `muted` and `ready` are empty), changes
volume and mute via the node's `audio`, and the default output/input via
`preferredDefaultAudioSink/Source`. `NetworkService` gets devices and networks
from `Networking`, enables and disables Wi-Fi, connects Ethernet via
`Network.connect()/disconnect()` and requests the Wi-Fi password for new
WPA-PSK/WPA2-PSK/SAE networks immediately, and for saved ones after
`connectionFailed` with `NoSecrets` or `WifiClientDisconnected`. The
NetworkManager backend is created on the first access to `Networking`, so
`ControlCenterContent` calls `NetworkService.warmUp()` when the window starts.
Wi-Fi scanning is enabled only while the page is open. `DisplayService` runs
`niri msg --json outputs`, parses monitors, modes and logical positions, and
applies resolution, refresh rate, scale, orientation and position changes via
`niri msg output ...`; niri settings remain temporary. Position changes happen
in the interactive diagram: dragging updates only the draft, the *Apply* button
sends positions as one sequential batch, after which the service re-reads the
outputs. The *Display* page shows settings only for the selected monitor;
selection, number and highlighting are synchronized with the diagram, and the
*Identify* button shows full-screen numbers on each monitor for 2.2 seconds via
`DisplayIdentifyOverlay`. *Personalization* is backed by
`PersonalizationService` and `scripts/personalization`: theme cards with
style-aware previews, palette cards with swatches, a font list of installed
monospace families plus the bundled Inter family, wallpaper thumbnails with
an in-window `FolderListModel` import picker and fit modes, cursor preview
cards and sizes, plus reset to Ash. `PersonalizationPage` never runs the
backend directly; it only calls service methods. The *System*, *Sound*,
*Display*, *Network* and *Personalization* pages are working; the remaining
sections show `PlaceholderPage`. `shell.qml` uses a transparent
`FloatingWindow` over a rounded `Theme.windowSurface` backdrop, with a
per-corner-rounded sidebar, an input mask and blur region when the active
style enables them, a thin border overlay and a `GlassHighlight` top line;
Ash's defaults make this visually identical to the original square opaque
window. Style-aware components cover cards, buttons, toggles, inputs,
navigation, modals and previews, so the Mac theme's rounded translucent
surfaces, top highlights, pill controls and monochrome icons apply across
all pages.

### Waybar calendar

```text
click on #clock
  -> scripts/calendar-popup
     -> make -C modules/waybar if needed
     -> $XDG_CACHE_HOME/waybar-calendar/waybar-calendar
        -> GTK 3 / gtk-layer-shell popup
```

The binary is built on demand if the source, Makefile or script is newer than
the cache; it never enters the repository. Placement and CSS are rendered
from style tokens into marker blocks in `calendar-popup.c`: the
`calendar-layout` block emits `CALENDAR_TOP_MARGIN` from `calendar_gap`
(default 4, Mac 8) and `CALENDAR_CLOCK_OFFSET` from `module_spacing` for
separated bars (Ash 8) or 0 for unified bars (Mac), matching `#clock`'s
`margin-left` so the popup stays centered under the clock in both layouts.
The `theme-style` block emits the complete calendar CSS (frame
surface/border/radius/shadow, transparent calendar/view backgrounds, font
size, padding, header surface/border/radius/padding, buttons and hover,
day-name highlight, active/selected/indeterminate dates and day-number
padding) from style tokens and palette roles; Ash defaults still render the
original square opaque look, while Mac's padding 12/gap 8 and radius/shadow
tokens produce its rounded translucent styling.

### Waybar workspace pager

```text
generated layout.jsonc (unified)
  -> cffi/workspaces#mac
     -> $XDG_CACHE_HOME/waybar-workspaces/waybar-workspaces.so
        -> modules/waybar/waybar-workspaces.c (GTK 3 + Waybar CFFI ABI 2)
           -> niri IPC "Workspaces" + "EventStream" worker thread
           -> at most four numbered GtkButtons + workspace-dot labels
           -> click FocusWorkspace Id; scroll FocusWorkspaceUp/Down
scripts/waybar-workspaces
  -> make -C modules/waybar WORKSPACES_TARGET=<cache tmp> (skips if fresh)
install.sh modules stage and personalization applies call the builder
```

The pager queries niri directly with a dependency-free JSON parser and
filters workspaces to the bar output recovered from the bar window CSS class
(added by Waybar). Unified CSS keeps 30×30 px clickable buttons with
`font-feature-settings: "tnum"` and the existing accent active pill; hidden
sides use one `•` dot each. When there are more than four workspaces the
window starts at `clamp(focused_index - 3, 0, count - 4)` so active 1–4 show
`1 2 3 4 .`, active 5 shows `. 2 3 4 5 .`, active 6 shows `. 3 4 5 6 .`
and active 24 omits the absent right dot (`. 21 22 23 24`). Buttons carry
`niri-workspace`, `focused`, `active`, `urgent`, `empty` and `current_output`
classes like Waybar's built-in niri module. The module path is generated as
an absolute cache path in the per-user
`~/.config/ash/waybar-workspaces.jsonc` include because Waybar `dlopen`s it
from the config; `layout.jsonc` stays environment-independent. The installer
and every unified personalization action build the module and write that
include before Waybar starts or reloads. Ash's separated layout and static
dot-glyph `niri/workspaces` config stay byte-identical.

### Waybar power menu

```text
unified Mac modules-right -> custom/power (shared config.jsonc)
  -> on-click: nwg-bar
     -> configs/nwg-bar/.config/nwg-bar/bar.json (unchanged actions)
        Lock: gtklock
        Logout: niri msg action quit
        Reboot: systemctl reboot
        Shutdown: systemctl poweroff
     -> style.css theme-style block from personalization_style.py
```

The unified Mac bar appends the existing `custom/power` module after
`custom/control-center`; it reuses the shared module definition and the
four-action `nwg-bar` template without duplicating commands. `nwg-bar`'s
Mac marker block renders the palette's `bar_*` roles into the rounded,
translucent card and button geometry from the style tokens, so the menu
matches the bar. Unified CSS cancels the separated bar's extra right margin
on `#custom-power`; Ash's separated layout and nwg-bar baseline remain
byte-identical.

### gtklock

```text
configs/gtklock/config.ini -> modules=gtklock-info.so
modules/gtklock/info-module.c
  -> make -> gtklock-info.so
  -> sudo make install -> /usr/lib/gtklock/gtklock-info.so
```

The module shows the user name and the active niri layout. It is built as a
user and installed with a separate root `make install` target. The module API
version is 5.0; compatibility with other gtklock versions is not claimed. The
config loads the module by name, without an absolute path.

### VSCodium theme

```text
modules/ash-theme/theme/package.json
modules/ash-theme/theme/themes/ash-color-theme.json
  -> install-theme -> temporary VSIX
  -> codium --install-extension --force
  -> local.ash-theme
```

The theme is called `Ash`, the publisher is `local`. Theme colors are checked
by `palette-check`. Palette and theme applies copy the updated theme source
into an installed extension; after changing `modules/ash-theme` sources
manually, repeat the installation.

### Font

```text
assets/.local/share/fonts/DepartureMono-Regular.otf
assets/.local/share/fonts/Inter-{Regular,Medium,SemiBold,Bold}.ttf
  -> stow -> ~/.local/share/fonts/
  -> fc-cache -f
  -> configs/fontconfig/fonts.conf
     (single role: prepend + strong for the selected family;
      dual role: prepend + strong mono family for Mono/monospace patterns,
      and prepend + strong UI family for non-Mono patterns)
```

Fontconfig prepends the selected family to the start of the pattern list,
even if the application requested another family. With a single role (Ash or
a manual font pick) one rule prepends the family to all patterns. When the
Mac theme keeps separate roles, the monospace rule prepends `mono_font`
(Inter's Mac counterpart: JetBrainsMono Nerd Font Mono) to patterns whose
families contain `Mono` (explicit Nerd/Mono fonts; generic `monospace`
requests resolve to it as well), and the UI rule prepends `font` to the
remaining patterns (`qual="all" compare="not_contains" Mono`), while
explicit families such as `Inter, monospace` stay UI-first. Original families
remain in the fallback for glyphs missing from the selected font. There are
no separate GTK font settings: the family comes from Fontconfig and the size
from system settings. The Mac theme uses Inter 4.1 (static
Regular/Medium/SemiBold/Bold faces, OFL licence in `assets`), an SF Pro-style
substitute; Personalization lists installed monospace families plus the
bundled Inter family and the active fonts. Font switching rewrites the
families in Fontconfig, Alacritty, Waybar, Fuzzel, nwg-bar, gtklock, mako,
VSCodium (editor/chat/terminal/debug/notebook = mono; markdown/scm =
UI; `workbench.experimental.fontFamily` = UI when roles differ),
`Theme.qml` and the Waybar calendar, and validates the families with
`fc-list`. Long-running Pango/Fontconfig helpers cache `fonts.conf` at process
start, so font/theme applies restart a running Waybar and mako to load the new
rule; other open applications still need a restart (VSCodium picks up its
settings at reload/restart).

### Checks

```text
scripts/check
  -> scripts/palette-check
  -> scripts/personalization validate (presets, theme style renders)
  -> TOML/JSON (including palettes/*.toml, themes/*/theme.toml)
  -> sh/bash/fish + Python AST (including personalization modules,
     personalization_style.py, waybar-workspaces)
  -> make modules/gtklock
  -> make modules/waybar (waybar-calendar + waybar-workspaces.so)
  -> make clean (trap EXIT)
```

`.github/workflows/check.yml` runs the same script in an `archlinux:latest`
container on pushes to `main` and pull requests. CI installs only build
dependencies and uses no secrets. Runtime checks (`niri validate`,
`fuzzel --check`, `gio mime`) remain manual.

## Boundaries and rules

### `configs/`

- One subdirectory — one stow package; the path inside mirrors the path in `~`.
- Application configs only. Sources, binaries and scripts do not belong here.
- A new package is added to both stow commands in the README (install and
  remove).
- An application without a package is not added "for the future".

### `configs/quickshell`

- `control-center/ui/` — presentation only: pages, cards, navigation. A page
  does not run system commands or parse their output.
- `control-center/services/` — QML singletons that know about the system; a new
  section gets a service with public properties and methods.
- `control-center/theme/` — colors from `palette.toml` and shared sizes;
  `Theme.qml` holds the active palette values, font family and writable
  style tokens (radii, borders, opacity, blur, shadows, spacing, animation,
  title size, UI font-size delta, selection tint, Fuzzel transparency,
  highlight opacity, Waybar composition tokens, pill controls, monochrome
  icons, notification background/geometry/typography/urgency, calendar
  padding/gap, Control Center style) and derives
  surfaces, `accentSoft`, `hover`, `highlight`, `overlay`,
  `shadowColor` and `accentText`.
  `Theme.fontSize(base)` adds the active `fontSizeDelta` to Control Center
  text; fixed text containers and buttons grow with the delta, and
  `ThemePreview` applies the previewed theme's delta to its miniature label.
  Hex values are not duplicated in pages. Ash defaults set `radius`,
  `radiusSmall` and `windowRadius` to 0 with opaque surfaces and no
  shadows/blur; non-zero values and translucent surfaces come from theme
  `[style]` tables. `control_center_style` defaults to `classic` (Ash) and
  selects the token-driven `refined` presentation for Mac: plain sidebar,
  grouped cards, row typography, control details and window/page motion.
- Personalization is a backend CLI/service boundary: pages call
  `PersonalizationService`, which calls `scripts/personalization`; pages do
  not read or rewrite configs. New files under `control-center` require
  `stow --restow quickshell`.
- A new file inside `control-center` requires `stow --restow quickshell`:
  stow creates links to existing files, not to the directory as a whole.
  Likewise a new file in `configs/waybar` (such as the generated
  `layout.jsonc`) requires `stow --restow waybar` on an existing machine.
- UI labels are English; technical names, commands and comments are also
  English.

### `assets/`

- Separate stow package for the fonts (Departure Mono and Inter), their
  licenses and wallpapers.
- Third-party materials keep their licenses; the repository MIT does not cover
  them. `mac-graphite.png` is original project artwork; `mac-wallpaper.jpeg`
  is a downloaded third-party macOS-style wallpaper and is the Mac theme
  default.
- Wallpaper paths must not be absolute: use `$HOME`.

### `modules/`

- One module — one folder with sources, a `Makefile` and a `.gitignore` for
  artifacts.
- Building requires no root; installation is a separate target/script.
- No `/home/<user>` or host name: only `$HOME`, `$XDG_*` or system paths.
- Modules are not deployed via stow and do not go into `configs/`.

### `scripts/`

- Shebang, a comment about purpose, `set -eu` (for POSIX sh) or
  `set -euo pipefail` (for bash).
- Scripts are idempotent, do not install packages and do not call `sudo`
  without an explicit need.
- They are not installed via stow; they are called from the repository or via
  `$HOME/dotfiles/...`.
- `scripts/check` is the single entry point for checks; new checks are added
  there rather than duplicated in CI.
- Installer and check output is ASCII-only: the built-in VGA console font has
  no Cyrillic glyphs. `scripts/check` rejects non-ASCII in `install.sh`,
  `scripts/check` and `modules/ash-theme/install-theme`.
- New utilities appear here first, not in `configs/`.

### `packages/`

- Installer source — `packages/profiles/*.txt`: `core`, `desktop`, `vm`,
  `laptop`, `optional`, `optional-aur`, `aur`.
- `desktop` = `core` + `desktop`; `vm` and `laptop` = `desktop` + their own
  profile. `optional` is enabled only via `--with optional`.
- `packages.txt` — a snapshot of `pacman -Qqen`, `aur-packages.txt` —
  `pacman -Qqem`; the installer does not read them. `optional-packages.txt` is
  synchronized with `profiles/optional*.txt` for manual installation.
- A new package is added to the profile, README and, if installed, the
  snapshot.
- The kernel, bootloader, firmware and systemd services are not managed by the
  installer: a working Arch installation is assumed.
- `yay` or `paru` is a prerequisite for AUR; the installer does not build the
  helper.
- `auto` selects `vm` only for VirtualBox: the `vm` profile contains
  `virtualbox-guest-utils`, and other hypervisors need their own packages.

### `palette.toml` and `PALETTE.md`

- A new color is first added to `palette.toml`, then to the `PALETTE.md`
  tables, then used in a config.
- Hex is lowercase, `#rrggbb`. Alpha suffixes are allowed only where the format
  requires it (for example Fuzzel), but the base color must come from the
  palette. Fuzzel's normal-mode selection background is derived by blending
  palette `bg-alt` toward `accent` with `selection_tint`; transparent mode
  reuses palette `border` for selection and `fg`/`match` for prompt/hits.
  `palette-check` reads `selectionTint` and `fuzzelTransparent` from
  `Theme.qml` and verifies the active mode.
- For key places `palette-check` checks not only the presence of the color but
  also the token match; when a new config is added, the check is extended.
- Text and state contrast is validated with WCAG relative luminance: `fg`
  >= 7:1, `fg-muted` >= 4.5:1, and `fg-subtle`, `accent`, `warning` and
  `error` >= 3:1 on `bg`, `bg-alt`, `bg-card` and `bg-raised`, plus `accent`
  >= 4.5:1 on `bg`. `palette-check` checks the active palette, and
  `personalization validate` checks every built-in preset. Thresholds and
  the built-in Mac palette's Apple dark-mode mappings and derivations are
  documented in `PALETTE.md`.
- The palette is data, not a template: configs remain native and readable
  without a generator.

## What not to do

- Do not run `install.sh` as root: `sudo` is called only for individual
  commands; packages and the module are installed as the user.
- Do not use `stow --adopt`: resolve conflicts manually or with
  `--backup-conflicts`.
- Do not add kernel, bootloader, firmware or systemd service management to
  `install.sh`.
- Do not read `packages.txt`/`aur-packages.txt` in the installer: they are
  snapshots, not profiles.
- Do not put sources and binaries in `configs/`.
- Do not add dependencies without updating profiles, snapshots and README.
- Do not commit secrets, keys, tokens or machine state, including
  `fish_variables`.
- Do not hard-code the user name, host or absolute home paths.

### `palettes/` and `themes/`

- Built-in palettes are `palettes/<id>.toml` with `name`, `description`,
  `[colors]` and `[ansi.<slot>]`; the active palette is copied into
  `palette.toml`. Built-in palettes must pass the contrast rules above;
  `palettes/mac.toml` uses Apple's dark-mode system colors with documented
  opaque derivations for alpha or derived roles.
- Themes are `themes/<id>/theme.toml` with `name`, `description`, `palette`,
  `font`, `wallpaper`, `cursor`, `cursor_size`, optional `fit` and optional
  `[style]`. Style keys cover radii, border widths, shadows, blur, opacity,
  spacing, animations, title size, UI font-size delta, selection tint,
  Fuzzel transparency, highlight opacity, Waybar composition tokens
  (`bar_style` enum `separated`/`unified`, `bar_radius`, `bar_opacity`,
  `bar_padding`, `bar_margin`, `module_spacing`, `module_background`), pill
  controls, monochrome icons, notification background/geometry/typography/
  urgency, calendar padding and gap;
  Ash omits `[style]` so the defaults reproduce the original Ash look and
  separated modules. Marker blocks (`BEGIN/END theme-style`) in native
  configs are rendered from these tokens and the active palette; Mako's
  urgency rules stay outside the marker block and are validated with the
  active palette, and the notification layer rule omits blur and shadow
  while other layer surfaces keep both;
  `bar_style = unified` selects the unified Waybar layout (generated
  `layout.jsonc`, Mac opts in with radius 12, opacity 0.62, padding 8,
  margin 16, spacing 8 and transparent modules, and paginated numbered
  workspaces via the local `cffi/workspaces#mac` pager with equal 30×30 px
  buttons and side dots, plus the shared power button opening the
  theme-styled nwg-bar menu) while `separated` keeps Ash's original dot-glyph
  layout byte-identically.
  Mac also uses `window_radius = 18` above card
  `radius = 12` (`radius_small = 7`), stronger surface/window/terminal/bar
  translucency, `highlight_opacity = 0.08` and `fuzzel_transparent = true`;
  Fuzzel renders a 45% graphite veil with white prompt, cyan matches and
  neutral border selection, and launcher layer blur uses `xray false` plus
  `saturation 0.65` so transparent surfaces sample the live content below
  without amplifying wallpaper colors. Mac's Mako notifications use 360 px
  wide cards, 180 px max height, 40 px icons with 8 px radius, padding 14,
  a sharp 60% opaque `bg` card background (`#1c1c1e99`) with no layer blur
  or shadow outside its transparent margins, `border` low-priority border,
  critical `bg-card` at 0.86 opacity and a smaller body span with a bold
  title. Fuzzel
  selection/role colors and alphas, Fuzzel/mako font sizes, Mako main
  background/urgency colors and opacities, VSCodium
  `workbench.experimental.fontSize` and the Waybar layout are validated
  alongside them and reset to baseline defaults at their Ash values.
- Adding a built-in preset is data only; `scripts/personalization validate`
  checks references to built-in palettes and wallpapers, validates style keys
  and renders every theme style, without requiring installed fonts or
  cursors. `scripts/personalization_style.py` is in the `scripts/check`
  Python AST list.

## Foundation for a distribution

The installer and profiles already exist; the next steps do not rewrite the
configs:

- a clean-install test on a clean Arch VM, including AUR, `chsh` and the
  module;
- separate files for hardware specifics (drivers, power, brightness);
- expanded checks (runtime, stow, installation) and a CI smoke test;
- first-time user setup and distribution documentation.

These are future ideas; do not implement them without a separate task.
