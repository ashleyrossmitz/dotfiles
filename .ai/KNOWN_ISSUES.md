# Known issues and tech debt

Updated: 2027-01-01
Statuses: `[open]`, `[low]`, `[medium]`, `[intentional]`, `[?]`.

## Environment

### [low] Clean installation is not verified

`install.sh` has not been tested on a completely clean Arch system without
pre-installed dependencies, and the dry-run smoke test is not automated in CI.

### [low] `quickshell` is built against a different Qt version

`extra/quickshell` 0.3.2 is built against Qt 6.12.0; after the system update
Qt 6.12.1 is installed. On every launch Quickshell prints a warning that the
package has not been rebuilt and crashes are possible. The window, navigation
and `SystemService` work.
**Risk:** crashes are possible after the Qt update.
**Action:** wait for the `quickshell` rebuild in Arch or temporarily use
`quickshell-git`; this is not a configuration error.

## Code and build

### [open] The gtklock module is tied to API 5.0

`modules/gtklock/info-module.c` declares `module_major_version = 5`,
`module_minor_version = 0`. The `gtklock` package is 5.0.1 and the binary
reports 5.0.0. The module has been tested with 5.0.0; compatibility with other
versions is not claimed.
**Risk:** after a gtklock update the module may fail to load.
**Action:** compare `gtklock-module.h` and versions on every update, rebuild and
verify loading.

### [open] The gtklock module parses niri text output

`get_keyboard_layout()` parses `niri msg keyboard-layouts` manually; there is a
TODO in the code to switch to `niri msg --json keyboard-layouts`.
**Risk:** a change in niri's output format will break the layout on the lock
screen.
**Action:** rewrite it to JSON when possible.

### [low] Waybar workspace pager cache must exist when Waybar starts

Unified Mac `layout.jsonc` loads `cffi/workspaces#mac` configured by the
per-user `~/.config/ash/waybar-workspaces.jsonc` include, pointing at
`$XDG_CACHE_HOME/waybar-workspaces/waybar-workspaces.so`, which is a cache
artifact built by `scripts/waybar-workspaces` (called by `install.sh` and
unified personalization applies). If the cache is removed while Waybar is
not running, the module fails to load on the next session start until the
builder or a theme apply runs; other Waybar modules still load.
**Action:** run `scripts/waybar-workspaces` or re-apply the theme after
clearing the cache; the script rebuilds when its source, Makefile or itself
is newer.

### [low] Shell checks without shellcheck

`scripts/check` runs `sh -n`/`bash -n` but not `shellcheck`: it is not installed
locally, and adding a package without need was undesirable.
**Risk:** syntax is checked, but typical quoting/local-variable mistakes are
not.
**Action:** add `shellcheck` to the checks and CI when possible.

### [open] Manual VSCodium theme edits require reinstallation

`modules/ash-theme/install-theme` builds a VSIX and installs it via `codium`.
Palette and theme changes from Personalization copy the updated
`ash-color-theme.json` into an installed extension; after editing the theme
source under `modules/ash-theme` manually, the installer must be run again.
`palette-check` checks the source but not every installed extension copy.
**Action:** remember this when editing the theme source; in the future —
check the version/hash.

## Control Center

### [low] Audio device selection was tested on only one device

The current VM has one output and one input (`Built-in Audio`). `AudioService`
was tested for writing volume, toggling mute and setting
`preferredDefaultAudioSink/Source` for the current node; switching the default
between several devices has not been reproduced live.
**Action:** when a second sink/source appears, verify that the selected device
becomes the default and the list updates the "selected" mark.

### [low] Wi-Fi in the Control Center has not been tested live

The current VM has no Wi-Fi adapter (`nmcli` shows `WIFI-HW missing`). The wired
part of `NetworkService` was tested: status, profile, speed, MAC, Ethernet
disconnect and connect, the *Check* button and the disabled Wi-Fi toggle when no
adapter is present. The Wi-Fi code — scanning, network list, `connect()`,
`connectWithPsk()` and handling of `NoSecrets` / `WifiClientDisconnected` — was
written against the Quickshell API but has not run live.
Password entry is implemented for WPA-PSK/WPA2-PSK/SAE; WEP and Enterprise
require a NetworkManager profile and are not supported yet. Without a test on
Wi-Fi hardware or a USB adapter, the Wi-Fi part of the page is experimental.

### [low] The *Network* page has no IP, DNS or VPN

`Quickshell.Networking` 0.3.2 exposes devices, networks, state, profile, speed
and MAC, but not addresses, DNS or VPN connections. The page shows only what the
API provides.
**Action:** if needed, add addresses via NetworkManager D-Bus or a separate
service; do not call `nmcli` from a QML page.

### [medium] Display settings in the Control Center are not saved

`DisplayService` changes position, mode, scale and orientation via
`niri msg output`; niri applies them temporarily. After niri restarts or the
configuration is reloaded, the values return to `config.kdl`.
**Action:** if needed, save settings to the config (a separate generated
include or a careful edit of `config.kdl`), not from the UI.

### [low] Display arrangement was tested on one real output

The VM has one output, `Virtual-1`, without VRR and physical size. Mode, scale,
orientation and position changes were tested live; the two-monitor diagram and
selection highlighting were tested on a mockup, and full-screen numbers on the
real `Virtual-1`. Dragging with the mouse and the multi-monitor scenario on real
hardware have not been tested. There is intentionally no output-disable button,
so the only screen cannot be lost.

### [open] BlueZ is not installed

The `bluez` and `bluez-utils` packages are absent, and the system D-Bus does not
expose `org.bluez`. The Bluetooth section in the Control Center is a
placeholder and requires those packages, `bluetooth.service` and `org.bluez`
over D-Bus to be implemented.

### [low] QML is not checked in CI

`scripts/check` checks the palette, built-in palettes/themes, TOML/JSON,
shell/Python syntax and module builds, but not QML: `quickshell` is absent from
the CI Arch container. QML errors are caught only by manually running
`qs -c control-center` after changes. The Personalization page, service,
theme previews, wallpaper picker and the Mac theme styling were verified live
in a 1120×760 harness and in the real Control Center with `qmllint` reporting
no errors, but that coverage is manual.

## Personalization

### [low] VSCodium font mapping and Mac UI scaling are not confirmed live

The VSCodium UI font mapping is verified in generated settings and the bundled
1.143 workbench source, but not in a live editor window; VSCodium must be
restarted or reloaded after a theme apply to pick up the UI font. The Mac
`font_size_delta` (+2 px) layout was checked in an offscreen Quickshell harness
across pages and fixed cards, not visually in the live Control Center or after
restarting VSCodium. No functional failure is known; live confirmation remains.

### [low] Cursor theme switching was tested only with Adwaita

The current VM has only the `Adwaita` cursor theme installed. Applying a cursor
theme, preserving the current size, writing `~/.config/ash/cursor.kdl`, GTK
`gsettings` and rendering the Adwaita preview were tested live; rendering
previews of other Xcursor themes and switching between several themes were not.
The preview parser falls back to a "No preview" label if a theme has no default
cursor image.

### [low] Wallpaper and cursor changes refresh running apps lazily

Palette, font, cursor and wallpaper changes are applied to configs and
services immediately. Waybar and mako are refreshed by the backend (restarted
on font/theme changes so Fontconfig is reloaded), but other open applications
may keep their old colors, font or cursor until reloaded, restarted or the
pointer moves over the window. The wallpaper and cursor fit/size are read from
state on niri startup or config reload. The page documents these restart
notes.
**Action:** none required; document in user help if more apps need explicit
reload signals.

### [intentional] Personalization writes tracked configs in the working tree

Applying a palette, font, theme or reset rewrites tracked files such as
`palette.toml`, `PALETTE.md`, application configs, `Theme.qml` and the
VSCodium theme source. They appear as git changes by design; commit or revert
them like any other config edit. User presets and imported wallpapers remain
outside the repository.
**Risk:** uncommitted unrelated edits in those files are not preserved by a
palette/font apply beyond the transactional rollback on failure.
**Action:** before applying a palette or font while carrying manual edits in
the rewritten configs, commit or stash them first.

### [low] Mac theme effects depend on niri compositor rules

The Mac theme's rounded window clipping, blur and diffuse shadows are rendered
by niri window/layer rules generated from style markers; the Control Center's
transparent window, rounded backdrop, mask/blur region, `GlassHighlight` top
line, translucent sidebar and `WallpaperPicker` scrim are QML. Verified live
under niri 26.04 on the single VM output `Virtual-1` with the Adwaita cursor;
the blur behind translucent windows and layer surfaces depends on niri's
background-effect support. Without those compositor effects, surfaces still
use the translucent theme colors and rounded shapes but lack backdrop blur.
Layer surfaces disable xray so their blur samples the live content below
(needed for transparent Fuzzel); windows keep niri's cheaper wallpaper-only
xray path. Non-xray layer blur is experimental in niri and recomputes when
the content below changes, so watch idle/GPU cost on low-end hardware.
**Action:** keep style defaults equal to Ash when editing tokens so the reset
look stays exact.

## Mac theme

### [open] Mac shell polish gaps

- Clicking the gear opens the full Control Center instead of a compact
  quick-settings popover with a separate full Control Center action.
- Volume control is not macOS-like.

Tracked as P2-3 and P2-4 in `ROADMAP.md`.

## Intentional oddities

### [intentional] Fontconfig overrides explicitly requested fonts

With a single font role (Ash, or any manual font pick) the `prepend` +
`binding="strong"` rule puts the selected family (Departure Mono by default)
above the family requested by the application. With two roles (the Mac theme)
the monospace rule does the same for patterns mentioning `Mono` or the generic
monospace, and the UI rule prepends Inter to non-Mono patterns; explicit UI
families mixed with lowercase generic `monospace` stay UI-first in tested
patterns. This is done for a consistent look; original families remain in the
fallback for icons and emoji. Personalization rewrites the families in the
rules and validates them with `fc-list`. Do not "fix" without revisiting the
decision.

### [intentional] Colors are duplicated in configs, synchronization via the checker

Configs remain native: they contain plain hex values, not templates.
`palette-check` catches discrepancies. Config generation from the palette is
deferred.

### [intentional] Calendar placement and style are token-rendered

Waybar's centered `#clock` carries `margin-left: module_spacing` in the
separated bar and no left margin in the unified bar. The `calendar-layout`
marker block in `modules/waybar/calendar-popup.c` renders
`CALENDAR_TOP_MARGIN` from the `calendar_gap` token (default 4, Mac 8) and
`CALENDAR_CLOCK_OFFSET` as `module_spacing` for separated bars (Ash 8) or 0
for unified bars (Mac), so the popup stays centered under the clock. The
`theme-style` block renders the complete calendar CSS from style tokens and
palette roles. Do not edit these defines or the calendar CSS by hand: apply a
theme/palette or change tokens through `scripts/personalization_style.py`.

### [intentional] No display manager

fish on TTY1 runs `exec niri-session`. This is deliberate minimalism; login and
autostart depend on `XDG_VTNR=1` and `NIRI_AUTOSTART`.

### [intentional] `install.sh` does not manage boot or services

The script installs packages and configs, but does not touch the kernel,
bootloader, firmware or systemd services: a working Arch is assumed. This
reduces the risk of breaking boot; restoring a package snapshot requires a
separate check.

### [intentional] `--uninstall` does not remove packages or change the shell

Stow links, the gtklock module and the `Ash` theme are removed. Packages, the
login shell, logs and backups in `~/.local/state/dotfiles/` remain; bash can be
restored manually. This way uninstall does not break the system or delete data.

### [intentional] `auto` selects `vm` only in VirtualBox

`vm.txt` contains `virtualbox-guest-utils`. KVM/QEMU needs other guest packages,
so the `vm` profile is not applied automatically; on another VM it is selected
explicitly or a custom profile is added.

## Low priority

### [low] Package snapshots reflect the current VM

`packages.txt` and `aur-packages.txt` contain `linux`, `linux-firmware`, `grub`,
`efibootmgr`, `btrfs-progs`, `virtualbox-guest-utils`. The installer uses
profiles and does not read them, but when restoring a snapshot manually, check
hardware-dependent packages.

### [low] Absolute icon paths in nwg-bar

`configs/nwg-bar/.config/nwg-bar/bar.json` references
`/usr/share/nwg-bar/images/*.svg`. The path is system-wide, not a home path, but
it depends on the nwg-bar package. When moving to another version, verify that
the files exist.

## Open questions

- [?] Is a CI smoke test of `install.sh --dry-run` from an unprivileged user
  needed, or is `bash -n` in `scripts/check` enough?
- [?] Is a separate power profile module needed if the project returns to a
  laptop with `power-profiles-daemon` support?
