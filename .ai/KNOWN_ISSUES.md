# Known issues and tech debt

Updated: 2027-01-01
Statuses: `[open]`, `[resolved]`, `[intentional]`, `[low]`, `[?]`.

## Environment

### [resolved] Configs referenced missing programs

| Program | Where the reference was | What happened |
| --- | --- | --- |
| `brightnessctl` | `configs/niri/.config/niri/config.kdl`, `XF86MonBrightnessUp/Down` | brightness keys did not work; the current VM has no `/sys/class/backlight` |
| `power-profiles-daemon` | `configs/waybar/.config/waybar/config.jsonc` | the power profile module was empty |
| `papirus-icon-theme` | `configs/fuzzel/.config/fuzzel/fuzzel.ini` | Fuzzel used fallback icons |
| `zen-browser` | `configs/mimeapps/.config/mimeapps.list` | the default browser did not start |

**Resolution (2026-12-12):** no new packages were installed. The browser was
replaced with Firefox, Fuzzel switched to `Adwaita`, brightness binds and the
power profile module were removed. `gio mime` confirms Firefox for `https` and
`text/html`; `niri validate`, `fuzzel --check` and `palette-check` pass.
See `DECISIONS.md`.

### [resolved] There was no CI or single check command

Previously `palette-check`, JSON/TOML validation, shell syntax and module builds
ran manually. Since 2026-12-12 all of them are collected in `scripts/check`;
the same script runs in GitHub Actions (`.github/workflows/check.yml`) on
`archlinux:latest`. Runtime checks (`niri validate`, `fuzzel --check`,
`gio mime`) and the stow dry-run remain manual — see `ROADMAP.md`.

### [resolved] No `install.sh`

Installation was described in the README and performed manually: stow, `chsh`,
`fc-cache`, module builds. Since 2026-12-13 there is `install.sh` with
profiles, dry-run, stages, conflict backup, uninstall and verify-only. The
manual procedure remains in the README as a fallback.

### [resolved] Russian installer output was broken in the TTY

The default console font (the built-in VGA font) has no Cyrillic, so Russian
`install.sh` headings were rendered corrupted. Since 2026-12-13 all user
messages of the installer, `scripts/check`, `scripts/palette-check` and
`modules/ash-theme/install-theme` are in English. `scripts/check` additionally
forbids non-ASCII in `install.sh`, `scripts/check` and `install-theme` so the
regression cannot pass CI.

### [resolved] `install.sh` completed a real installation on an Arch VM

The user performed an installation with the `vm` profile: official packages,
AUR, stow, login shell change, building and installing the gtklock module and
`scripts/check` all passed, and the installation completed successfully. The
`vm` profile does not include `vscodium-bin`: Codium and the `Ash` theme appear
only when `codium` is present or after `./install.sh --with optional`.
**Remaining:** a run on a completely clean system without pre-installed
dependencies and an automatic dry-run smoke test in CI remain manual.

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

Unified Mac `layout.jsonc` loads `cffi/workspaces#mac` from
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

### [resolved] Switching themes opened multiple Control Center windows

**Cause (2026-12-25):** two independent lifecycle bugs:
1. Closing the Control Center through the compositor (`niri msg action
   close-window`, e.g. Mod+Q) hid the `FloatingWindow` proxy and emitted
   `closed()`, but the Quickshell process stayed alive. Theme actions rewrite
   `Theme.qml`, and the watcher reload in that hidden old process created a
   new visible `FloatingWindow` proxy and re-showed its old `QQuickWindow`.
   A second process and window launched after the close then remained
   alongside the resurrected old one.
2. `scripts/control-center` performed window lookup and launch without
   serialization. Concurrent `Mod+S`/Waybar invocations before the first
   window mapped each saw no window and started their own `qs -c
   control-center` process (reproduced with 4 launches 0.12 s apart -> 4
   processes/windows).

**Resolution:** `shell.qml` binds `FloatingWindow.onClosed` to `Qt.quit()`,
so a compositor close terminates the owning process and no hidden orphan
survives to be resurrected by a reload. `scripts/control-center` serializes
the check-and-launch decision with a per-user runtime `flock`
(`$XDG_RUNTIME_DIR/ash-control-center-<uid>.lock`) inherited across `exec qs`
for the process lifetime; concurrent invocations wait for and focus the first
window, and the kernel releases the lock on exit or crash. Soft reload still
keeps the same window and selected section, and transactional rollback is
unchanged.
**Verified (2026-12-25):** isolated fake-HOME harness and live Personalization
switches (Ash -> Mac -> Ash -> Mac -> reset) kept one process, one window, the
same PID/window ID and section 5, with the lock held only by `qs`; closing via
compositor exited the process and released the lock; immediate relaunch,
concurrent launches during reload, stale-runtime-after-SIGKILL, workspace
switch and concurrent cold launches all ended with one window/process; git state
restored byte-identically to Ash and all checks passed. The temporary live
IPC trigger used to invoke Personalization actions was removed before commit.
**Tracked:** A0-1 closed in `.ai/ASHOS_PLAN.md`.

### [resolved] `qs -n` blocked relaunching after Esc

After Quickshell exited it left stale instance directories in
`/run/user/1000/quickshell`. The next `qs -n` saw them and exited without a
window ("An instance of this configuration is already running"), even though
the user process was no longer running. The `scripts/control-center` launcher
no longer uses `-n`: it looks for the window via `niri msg --json windows`,
focuses an existing one or launches a new one. Duplicate protection is the
window check plus the serialized launcher `flock`, not the Quickshell flag.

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
require a NetworkManager profile and are not supported yet.
**Action:** test on a machine with Wi-Fi or a USB adapter; until then consider
the Wi-Fi part of the page experimental.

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
**Action:** test dragging, overlap and VRR on a machine with several outputs.

### [open] BlueZ is not installed

The `bluez` and `bluez-utils` packages are absent, and the system D-Bus does not
expose `org.bluez`. The Bluetooth section in the Control Center is a
placeholder.
**Action:** before implementing the section, install the packages (with the
user's permission) and enable `bluetooth.service`, or leave the section
disabled.

### [low] QML is not checked in CI

`scripts/check` checks the palette, built-in palettes/themes, TOML/JSON,
shell/Python syntax and module builds, but not QML: `quickshell` is absent from
the CI Arch container. QML errors are caught only by manually running
`qs -c control-center` after changes. The Personalization page, service,
theme previews, wallpaper picker and the Mac theme styling were verified live
in a 1120×760 harness and in the real Control Center with `qmllint` reporting
no errors, but that coverage is manual.
**Action:** add a container with Quickshell or a separate smoke test on a
machine with a Wayland session.

## Personalization

### [resolved] Theme switch did not update the wallpaper until reselected

Applying Mac/Ash or reset from the Control Center rewrote `Theme.qml` early in
the backend transaction, which triggered Quickshell's file watcher reload;
destroying the old QML tree killed the `Process` running the Python backend
before its post-commit `swaybg` restart (and sometimes before state/helper
updates finished). The old wallpaper stayed visible while state could become
inconsistent. `PersonalizationService` now pauses file watching for actions
that rewrite `Theme.qml`, restores it on exit/startup failure, applies live
theme properties, and reloads once only after the backend completes. Verified
live through the QML IPC path: Ash → Mac and Mac → Ash/reset both launched the
target wallpaper and restarted helpers, errors kept rollback/error reporting,
and CLI round trips remained byte-identical to baseline.

### [resolved] Control Center jumped to System after a Personalization change

Palette, font and theme applies rewrite `Theme.qml`; Quickshell's watcher then
reloaded the configuration tree, and the freshly constructed
`ControlCenterContent` started with `currentIndex: 0` (System), so every such
change left the Personalization page. `currentIndex` is now stored in a
`PersistentProperties` object (`reloadableId` `controlCenterNavigation`) and
survives in-place config reloads. Verified in a QML harness that applying a
font on section 5 reloads the configuration and returns to section 5; a fresh
process still opens on System.

### [resolved] Waybar and mako kept the old font after switching

Applying a font or theme rewrote the configs and `fonts.conf`, but only sent
Waybar `SIGUSR2` and called `makoctl reload`. Both are Pango/Fontconfig
programs that load `fonts.conf` once at process start, so their reload kept
the old strong `prepend` rule and the bar/notifications rendered the previous
family even though the CSS/config contained the new one. Font/theme applies
now restart a running Waybar and mako (stopped with `pkill -TERM`, started
through `niri msg action spawn`, detached fallback) so they load the new
Fontconfig rule. Palette changes still use `SIGUSR2` and `makoctl reload`.
Verified live by switching Departure Mono ↔ JetBrainsMonoNL Nerd Font and
checking the bar and a test notification after the PIDs changed.

### [resolved] Mac theme terminal font and VSCodium UI font mapping

Applying `theme mac` used to write proportional Inter into every font slot,
including Alacritty and VSCodium editor/terminal fields, which produced uneven
terminal spacing and overlapping glyphs. `theme.toml` now supports optional
`mono_font`; Mac sets it to `JetBrainsMono Nerd Font Mono` while `font` stays
Inter. Fontconfig writes two rules when roles differ: a Mono/monospace rule
prepending the mono family and a non-Mono rule prepending the UI family, both
with `mode="prepend"` so icon/emoji fallbacks stay available. VSCodium writes
editor/chat/terminal/debug/notebook fields from `mono_font`, markdown/scm/
`workbench.experimental.fontFamily` from `font` (the latter feeds the UI font
variable in bundled VSCodium 1.143), and omits the workbench override when
both roles match. State/payload expose both `font` and `monoFont`, syncing
from `Theme.qml` and Alacritty. Verified by live apply/reset: Fontconfig
`fc-match` returns Inter for `sans-serif`/`Cantarell`/`system-ui`/`serif`,
JetBrainsMono Nerd Font Mono for `monospace`/`Mono`/`Fira Code, monospace`,
and Inter for explicit `Inter, monospace`; Alacritty, CSS/Fuzzel/mako/
calendar/Theme and VSCodium settings carry the expected split; single-role
Ash reset is byte-identical to the HEAD baseline; invalid font rejection is
atomic; manual `font Inter` collapses both roles and drops the workbench
override.
**Remaining:** the VSCodium mapping was verified in the generated settings and
bundled 1.143 workbench source, not in a live editor window; restart/reload
VSCodium after applying a theme to see the new UI font.

### [resolved] Mac theme UI font size scaling

The Mac theme used the same small UI text sizes as Ash and had no style
token for typography scaling. `font_size_delta` (`fontSizeDelta`, default 0,
Mac 2) now drives Control Center `Theme.fontSize(base)` text and previews,
fixed card/button heights, native Waybar/nwg-bar/gtklock CSS px sizes,
Fuzzel/mako/calendar pt sizes (0.75 × px) and VSCodium
`workbench.experimental.fontSize` (13 + delta, omitted at 0). Validators
check every target, and delta 0 regenerates the tracked Ash baseline
byte-identically. Verified via static checks, isolated rendering/validation
tests, transactional rollback, live Mac↔Ash round trip and an offscreen
Quickshell harness at delta 2 across all pages and fixed cards without
overflow.
**Remaining:** confirm the +2 px look in the live Control Center and after
restarting VSCodium. The Fuzzel `selection-radius` placement issue noted
earlier was fixed separately (see below).

### [resolved] Mac theme Fuzzel selection contrast

Fuzzel's selected row used palette `bg-alt` (`#242426`) at 90% alpha over the
frosted panel, only ~1.1:1 against the Mac background and nearly invisible.
Style token `selection_tint` (`selectionTint`, real 0..0.5, default 0, Mac
0.45) blends palette `bg-alt` toward `accent` in normal mode; Ash at 0
keeps `2a1d33ff` byte-identically. `apply_style` writes color and alpha inside
the shared transaction, palette applies re-render and preserve the tint, and
`palette-check` plus style validation verify the derived color. Verified with
isolated tests, transactional rollback and a live Fuzzel screenshot (mouse
hover and keyboard selection use the same Fuzzel `selection` style). P1-4
follow-up (2026-12-26) replaced the blue-tinted selection in transparent mode
with neutral palette `border` (`#48484ae6`) plus white `fg` prompt and cyan
`match` hits; see the Fuzzel balance entry below.

### [resolved] Mac Fuzzel background looked static and opaque

The Mac theme used a translucent-surface alpha on Fuzzel's background and
niri's layer blur was xray-enabled by default (any background effect enables
xray), so a fully transparent launcher would only show blurred wallpaper
instead of the window underneath. P1-4 adds `fuzzel_transparent` (Mac true),
and emits `xray false` in layer-rule `background-effect` blocks for
Waybar/Fuzzel/notifications/gtk-layer-shell so the compositor blurs the live
content below (windows keep xray); the notification layer blur/shadow was
later removed by the P1-7 follow-up below because Mako's layer surface
includes transparent margins around each card. The 2026-12-26 follow-up refined that mode
to a 45% graphite veil (`background=1c1c1e73`), white prompt, cyan matches
and neutral `border` selection (`selection=48484ae6`, border `48484ad9`),
with launcher blur `saturation 0.65` (below). Verified live: Fuzzel over
Alacritty shows the blurred terminal text underneath and over an empty
workspace shows the live blurred wallpaper; text, prompt, selection and
border stay readable. `fuzzel --check-config` and style validation
(including corrupt-alpha/corrupt-prompt rollback tests) pass; Ash reset stays
byte-identical.

### [resolved] Mac Fuzzel background looked oversaturated and prompt/selection vanished

After P1-4 the live Fuzzel background at alpha 0 with niri's default blur
saturation amplified vivid wallpaper blue/purple, and the accent-blue prompt
and blue-tinted selection disappeared against that wallpaper. Follow-up
(2026-12-26): transparent mode now uses a 45% alpha `bg` graphite veil
(`background=1c1c1e73`), white `fg` prompt (`prompt=ffffffff`), palette
`match` hits (`match=64d2ffff`), neutral palette `border` selection at 90%
(`selection=48484ae6`) and border `48484ad9`; the niri launcher layer rule
adds `saturation 0.65` inside its existing `xray false` blur block. Normal
mode/Ash defaults keep the original `selection_tint` blend and accent roles
byte-identically. Screenshot comparison across veil alpha, blur saturation,
selection and prompt variants selected the balanced values; background crop
saturation dropped from ~77 to ~21 while live blurred Alacritty/wallpaper
remained visible. Static checks, `fuzzel --check-config`, isolated
render/rollback/corrupt-alpha/corrupt-prompt tests and live Mac screenshots
passed.

### [resolved] Mac unified bar workspaces used dot glyphs

The unified Mac bar inherited Ash's dot-glyph `niri/workspaces` module.
P1-5 (2026-12-26) switched only the generated unified layout to numbers,
then its follow-up replaced the built-in instance with the local
`cffi/workspaces#mac` pager: at most four numbered workspaces slide like a
carousel with hidden sides shown as dots, buttons keep equal 30×30 px
tabular targets with centered digits, the accent active pill, click/scroll
navigation and built-in-like workspace classes. Ash's separated layout,
dot-glyph module config and style block stay byte-identical. Verified live
with active workspaces 1/5/24 out of 24, C fake-Niri pagination/action
checks, isolated Ash byte-identical and corrupt-layout rollback checks, and
static checks.

### [resolved] Niri overview focus ring was missing top and left edges

The Mac theme (`border_width = 1`) showed the overview focus ring only on
the bottom and right edges of the focused window; the top and left edges were
missing. Isolated live tests with niri 26.04 ruled out the rest of the window
rule: `geometry-corner-radius 0`, removing `clip-to-geometry true`, disabling
blur, disabling the shadow, and removing the window rule entirely all kept the
partial ring. The ring width was the cause: the overview scales windows by
about 0.5, so a 1 px ring becomes a sub-pixel stroke and loses two edges.
`focus-ring width 2` or `3` rendered all four edges, and niri 26.04 has no
separate overview focus-ring width setting. `niri_focus_ring_body` now emits
2 px for an enabled 1 px ring (0 stays 0; widths 2–4 are unchanged). Mac gets
a 2 px ring in both normal and overview views; Ash already rendered 2 px and
its baseline is byte-identical. Verified with live niri overview and normal
screenshots, config reload, `scripts/check`, `palette-check` and
`personalization validate`.

### [resolved] Fuzzel selection corners were not rounded

The style renderer emitted `selection-radius` in Fuzzel's `[main]` block,
where Fuzzel 1.15 does not accept it (`[main].selection-radius: not a valid
option`), so `--check-config` failed and the fixed selection rendered with
square corners. `fuzzel_border_body` now writes `selection-radius` alongside
`width` and `radius` in `[border]`; the obsolete `theme-style:main` block is
removed from the tracked Fuzzel config. Mac (`radius_small = 7`) now draws a
rounded selected row, Ash keeps `selection-radius=0` (square), and both
generated configs pass `fuzzel --check-config`. Verified live on Mac with the
tracked config: the selected row's horizontal extent narrows over the top and
bottom 7 rows as expected, and the Ash round trip is byte-identical to the
updated baseline.

### [low] Cursor theme switching was tested only with Adwaita

The current VM has only the `Adwaita` cursor theme installed. Applying a cursor
theme, preserving the current size, writing `~/.config/ash/cursor.kdl`, GTK
`gsettings` and rendering the Adwaita preview were tested live; rendering
previews of other Xcursor themes and switching between several themes were not.
**Action:** verify on a machine with additional cursor themes (for example
`breeze` or `bibata`); the preview parser falls back to a "No preview" label
if a theme has no default cursor image.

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
**Action:** re-check visuals on real hardware with several outputs and
additional cursor themes; keep style defaults equal to Ash when editing tokens
so the reset look stays exact.

### [resolved] Mac theme and style round trip verified live

Applying `theme mac` from Ash rewrote palette, font, style markers, cursor
state and wallpaper; Waybar/mako restarted (font refresh), niri validated,
GTK CSS parsed for Waybar/nwg-bar/gtklock/calendar, the calendar C compiled,
and both modules built. Switching fonts (`Departure Mono` ↔ `Inter`) restarted
Waybar/mako while preserving Mac style markers; switching palettes
(`ash` ↔ `mac`) reloaded Waybar/mako in place while re-rendering style colors
and preserving Mac tokens. `reset` restored every tracked file byte-for-byte
against the pre-test baseline and restarted helpers/wallpaper. QML hot reload
reported no runtime errors. Live screenshots confirmed Mac's rounded,
translucent, Inter-based layout and Ash's restored square opaque look.
**Remaining:** visual treatment on real multi-monitor hardware and other
cursor themes; Quickshell still prints the Qt patch-version warning noted
above.

## Mac theme

### [resolved] Mac notifications were cramped and off-style

The Mac Mako config inherited Mako's 300 px width and 100 px height defaults,
so multi-line notification bodies truncated; low urgency used a bright blue
`accent-dim` border, critical used an opaque `bg-card` surface, and 64 px
icons dominated the card. P1-7 (2026-12-27) added validated style tokens for
notification width/height, icon size/radius, body style, low-border palette
role and critical background opacity, and taught `apply_style`, validation
and `palette-check` to manage the urgency lines outside the marker block. Mac
now renders 360 px wide cards with 180 px max height (cards grow to fit, ~106 px
for three body lines), 10 px gaps, 16 px top/right insets aligned below the
floating bar, 40 px icons with 8 px radius, Inter 12.5 pt with a bold title and
smaller body, muted low-priority text over a neutral `border` outline, and a
translucent critical surface (`bg-card` at 0.86, `#2c2c2edb`) with a red
border. The 2026-12-27 follow-up removed the niri notification layer blur
and layer shadow (Mako's surface includes transparent margins, so both painted
a blurred/glassy backdrop outside the card) and added `notification_opacity`
(default 1.0, Mac 0.6): normal/low cards now use `bg` at `#1c1c1e99`, showing
the sharp background through while remaining readable, with zero changed
pixels outside the card rectangles against the no-notification baseline. Ash
defaults emit the original marker bytes and rewrite urgency lines to their
original values, so reset stays byte-identical. Verified live low/normal/
critical notifications and isolated apply/palette/rollback/corrupt-input
tests plus static checks.

### [open] Mac shell polish gaps from the additional note

The additional Mac note (captured 2026-12-23) lists several current visual and
functional gaps: clicking the gear opens the full Control Center instead of a
compact quick-settings popover with a separate full Control Center action;
and volume is not macOS-like. Fuzzel's static/opaque background and later
saturation/palette balance were resolved by P1-4 and its 2026-12-26 follow-up,
the Mac bar's numbered workspaces were resolved by P1-5, its power button/menu
was resolved by P1-6, notifications were resolved by P1-7, and calendar
alignment/theme was resolved by P1-8 (see above).
**Action:** tracked as P2-3 and P2-4 in
`.ai/MAC_THEME_PLAN.md`; update this entry as each item is resolved.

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

### [resolved] `.ai/` used to be local

Previously the agent's memory was in `.gitignore` and did not transfer to
another machine. Since 2026-12-12 `.ai/` is versioned in git; the source of
truth for code remains the repository and git log.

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

### [resolved] `fish_variables` was linked as a symlink

Previously the file was generated by fish and ignored by git, but stow created a
link to it, and state leaked into the working tree. Since 2026-12-13 it is
excluded via `configs/fish/.stow-local-ignore`; on the current machine the link
was replaced with a regular file. On older installations where the link still
exists, stow will no longer remove it — replace it manually, preserving the
contents.

### [resolved] `vscodium-bin` was duplicated in the lists

In the installer profiles it is split: `waybar-git` — in `aur.txt`,
`vscodium-bin` — in `optional-aur.txt`. The `aur-packages.txt` snapshot also
contains `vscodium-bin`, but the installer does not read it; this is harmless for
manual installation.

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
