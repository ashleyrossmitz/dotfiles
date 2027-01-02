# MacOS theme improvement plan

Updated: 2027-01-02
Source: user's Obsidian notes about fixing and extending the MacOS theme and
the local `macOS_reference.jpg` reference screenshot (macOS desktop with a
unified translucent menu bar, frosted rounded window chrome and a translucent
dock).

Current statuses, priorities and the global task order are tracked in
`.ai/ROADMAP.md` (`Current Snapshot`, `Active plan order`, `Done`). This
document defines the Mac Theme task requirements, acceptance criteria,
technical constraints and local dependencies.

## Goal

Make the built-in Mac theme feel like macOS in its visual shell while keeping
niri's tiling, this repository's token system and Ash defaults intact:

- Graphite neutral surfaces.
- Frosted glass transparency and depth.
- Soft geometry with a clear outer/inner radius hierarchy.
- Restrained official macOS blue accent.
- macOS-like panels and controls around niri window management.

## Captured requirements

### Fonts and typography

1. UI text is too small; increase it by a couple of points.
2. Terminal font is broken: uneven spacing, overlapping letters. The Mac
   theme currently uses proportional Inter globally, including Alacritty.
3. Consider a font from the Nerd Fonts collection.
4. VSCodium UI font does not change when switching to the Mac theme.

### Waybar and top bar

- Replace separate module rectangles with one unified translucent panel.
- Slightly round the panel itself; no visible borders around each module.
- Left: niri workspaces.
- Centre: date and time.
- Right: system tray, sound, network and Control Center.
- Make the bar thicker, like the macOS menu bar in the reference.

### Style tokens (proposed in the note)

Add explicit Waybar tokens instead of reusing general card tokens:

- `bar_style`: `unified` or `separated`
- `bar_radius`
- `bar_opacity`
- `bar_padding`
- `module_spacing`
- `module_background`: enabled or disabled

Ash should keep its familiar separated modules; Mac should opt into the
unified panel.

### Control Center

1. **Sidebar:** make it visually lighter. Remove the hard-coded Ash brand
   lock, `SETTINGS` heading and bottom captions from the Mac variant; use
   restrained navigation with small monochrome icons.
2. **Cards:** reduce the number of independent borders; macOS groups settings
   with separators.
3. **Typography:** establish a clear hierarchy of sizes, weights and contrast.
4. **Controls:** switches, sliders, dropdowns and buttons must share one
   coherent style.
5. **Animations:** smooth window appearance and page changes without excess.
6. **Radius hierarchy:** the outer window should be more rounded than inner
   cards (currently `window_radius = 10` is smaller than `radius = 12`).

### Niri and window decoration

- Keep niri tiling and make it look intentional inside the macOS-like shell.
- Fix the overview (`Mod+Tab`) active-window highlight: the blue focus border
  lags and is drawn only on the bottom and right edges.
- Keep floating windows, borders, shadows and popups consistent with the
  theme.

### Fuzzel

- Selection highlight (mouse hover or arrow keys) is too close to the
  background; make it visibly brighter and clearer.
- Later, explore a Spotlight-like launcher presentation: compact centred
  window, large search field, tidy results and application icons.

### Colours and future surfaces

- Move to the official macOS palette; current colours feel slightly off.
- Add more transparency and frosted-glass depth.
- Explore additional presets: **Graphite** (almost monochrome), **Sonoma**
  (more translucent surfaces, soft shadows, blue accents), **Sequoia**
  (modern Control Center composition, compact controls, strong grouping).
- Future surfaces: dock or tiled equivalent, Notification Center, system
  popovers anchored near the relevant bar item (sound, Bluetooth,
  brightness).

### Code notes

- `shell.qml` hard-codes the window title `"Ash Control Center"`.
- `Sidebar.qml` hard-codes the `Ash` name and `A` logo; separate AshOS
  identity from a particular theme's presentation.
- Keep `Theme.qml` as the dynamic styling foundation; do not create separate
  QML component trees per theme.

### Additional Mac requirements (captured 2026-12-23)

1. Workspaces at the top left: replace the dot glyphs with numbers, align and
   balance them symmetrically, and fit the Mac theme.
2. Notifications: fix the notification presentation.
3. Calendar: fix its alignment and fit it to the theme.
4. Gear action: clicking the gear opens a small top-right quick-settings
   popover with basic useful controls; a separate button opens the full
   Control Center.
5. Volume: make volume adjustment look and behave like macOS.
6. Power: add a power button to the Waybar opening a menu with reboot, logout,
   shutdown and lock screen.
7. Fuzzel background: make it live translucent frosted glass so the window
   underneath is visible instead of a static-looking panel, while keeping the
   background calm and readable.

The requirements and acceptance criteria for the remaining cross-theme AshOS
tasks live in `.ai/ASHOS_PLAN.md`.

## Tasks and acceptance criteria

Task IDs match `.ai/ROADMAP.md`; completion status, priorities and the global
execution order live only there. The table is grouped by task ID, not by
implementation order.

| ID | Task | Requirements and acceptance criteria |
| --- | --- | --- |
| P0-1a | Font roles | Separate UI font from monospace/terminal/editor font, use JetBrainsMono Nerd Font Mono for Mac terminal/code, route Fontconfig Mono/monospace vs UI patterns, map VSCodium UI/editor fields with `workbench.experimental.fontFamily`. Ash single-role output stays byte-identical. |
| P0-1b | UI font size scaling | Scale UI text up about 2 px in the Mac theme via a validated style token (control sizes and typography hierarchy included). Ash stays unchanged. |
| P0-2 | Fuzzel selection contrast | Selected row stands out clearly with mouse and keyboard while keeping text readable; validated `selection_tint` blends palette `bg-alt` toward `accent`, Ash stays unchanged. |
| P0-3 | Niri overview focus ring | Overview scales windows ~0.5×, turning a 1 px ring into a sub-pixel stroke with only bottom/right edges; radius/clip/blur/shadow ruled out, and no separate overview ring-width option exists in niri 26.04. `niri_focus_ring_body` now raises an enabled 1 px ring to 2 px; Ash stays byte-identical. |
| P1-1 | Waybar token foundation | Added validated `bar_style` (`separated`/`unified`), `bar_radius`, `bar_opacity`, `bar_padding`, `module_spacing` and `module_background`; defaults reproduce Ash's separated look and Mac's CSS stays unchanged until P1-2. |
| P1-2 | Unified Mac top bar | Unified translucent panel with slight rounding and no module frames; workspaces left, clock centre, tray/sound/network/Control Center right. `bar_style` selects the generated Waybar layout; `bar_margin` floats it 16 px from the top/left/right edges like niri's window gaps; Ash keeps its separated baseline. |
| P1-3 | Official macOS palette | Use Apple's dark-mode system palette (for example systemBlue `#0A84FF`, systemGray steps) with checked contrast and updated palette docs. |
| P1-4 | Frosted glass, Fuzzel transparency and radius hierarchy | Stronger surface translucency/blur where supported, subtle highlights, and outer window radius larger than card radius. Mac Fuzzel is live frosted glass (45% graphite veil with desaturated blur) so the window underneath is visible (not a static panel or stale wallpaper) while prompt, text, selection and border remain readable; Ash stays byte-identical. |
| P1-5 | Mac numbered workspaces | Replaced the dot glyphs in the unified Mac bar's top-left workspaces with a local Waybar CFFI pager (`cffi/workspaces#mac`) that shows at most four numbered workspaces in equal 30×30 px tabular buttons, collapses hidden sides into dots, slides the four-number window with the focused workspace and keeps click/scroll navigation and the matching Mac active pill; Ash's separated dot-glyph workspaces stay unchanged. |
| P1-6 | Mac Waybar power menu | Added the existing `custom/power` button to the unified Mac bar after Control Center; it opens the existing themed `nwg-bar` menu with Lock, Logout, Reboot and Shutdown, reusing the shared module/actions and Mac style tokens with a symmetric bar inset. Ash's separated layout stays unchanged. |
| P1-7 | Mac notifications polish | Fix Mako placement, width, spacing, typography, urgency colors and icon/text alignment for Mac; verify live low, normal and critical notifications; Ash notifications stay unchanged. |
| P1-8 | Mac calendar alignment and theme | Open the calendar below the floating Mac bar, aligned with the centered clock; style header, day names, selected/highlighted dates, frame and padding from tokens; remove stale hard-coded offsets/CSS; C compiles and GTK CSS parses; Ash alignment stays unchanged. |
| P2-2 | Dynamic window/brand identity (before P2-1) | Replace hard-coded `Ash Control Center` title and Sidebar `Ash`/`A` brand with theme/app identity tokens or properties; Ash remains the default identity; update launcher window matching; no per-theme QML trees. |
| P2-1 | Control Center refinement | Token-driven lighter sidebar with monochrome icons (remove the Ash brand lock, `SETTINGS` heading and footer captions from the Mac variant), grouped cards with separators instead of border-heavy cards, typography hierarchy, unified switches/sliders/dropdowns/buttons and restrained window/page animations; Ash stays unchanged. |
| P2-3 | Mac gear quick-settings popover | Clicking the gear opens a compact top-right popover with basic useful controls backed by existing services (for example volume/mute, network state, a theme/wallpaper shortcut and an Open Control Center action/button), omitting unavailable hardware; no shell commands in QML; exactly one popover/window; reuses theme components and tokens. |
| P2-4 | macOS-style volume control | Replace the Mac bar volume drawer with a compact macOS-like volume interaction/popover (clear fill/handle, mute, scroll step and slider feedback) backed by PipeWire/`AudioService` or the existing WirePlumber module; Ash's volume drawer stays unchanged. |
| P3-1 | Spotlight-style Fuzzel | Compact centred launcher, large search field, clean results with icons; builds on the P1-4 live frosted glass. |
| P3-2 | Window decoration consistency | Coherent active/inactive borders, radii, shadows and floating-window treatment. |
| P3-3 | Notification Center | Unified mako/notification presentation matching the Mac shell; builds on P1-7. |
| P3-4 | Remaining system popovers | Network/Bluetooth/brightness menus anchored to their bar items after P2-3/P2-4, driven by services, not shell commands in QML pages; Bluetooth remains blocked until BlueZ is available. |
| P3-5 | Dock or tiling analog | Evaluate a dock or styled workspace strip without harming tiling usability. |
| P3-6 | Palette variants | Optional Graphite, Sonoma and Sequoia presets built from the same token system. |

### P1-5a: Workspace pager startup recovery (follow-up to P1-5)

This follow-up is not yet queued in `.ai/ROADMAP.md`.

The unified Mac bar's workspace pager depends on a generated per-user include
(`~/.config/ash/waybar-workspaces.jsonc`) and the cached CFFI module
(`$XDG_CACHE_HOME/waybar-workspaces/waybar-workspaces.so`). Both are created
by the installer and personalization applies, but normal Waybar startup does
not check them, and style validation only checks the include when it already
exists. If either file is missing, the top-left workspace block silently
disappears until a theme reapply or manual rebuild.

Requirements:

- Every AshOS-managed Waybar start (niri startup and personalization restart)
  checks the workspace include and cached module and restores missing or
  stale ones through the existing `scripts/waybar-workspaces` builder before
  the bar appears.
- Recovery is best-effort: if it fails (for example, no compiler), Waybar must
  still start with all other modules working; only the workspace block is
  absent.
- Personalization/style validation reports a missing generated include or
  cached module as an explicit error for the unified layout.
- Workspace appearance and behavior stay unchanged: at most four numbered
  workspaces, side dots, focused-workspace sliding, click and scroll
  navigation, and Mac active styling.
- Ash's separated layout and built-in `niri/workspaces` configuration stay
  byte-identical.

Acceptance criteria:

- A normal login/start shows numbered workspaces in the Mac bar.
- Removing either the include or the cached module while Waybar is stopped
  and starting the bar through the normal AshOS path restores the missing
  file and shows numbered workspaces without switching themes.
- A simulated builder failure still starts the bar and leaves other modules
  usable.
- `personalization validate` fails with a clear message when the generated
  file or module is missing in the unified layout and passes after recovery.
- Mac → Ash → Mac switching and the Ash bar remain unchanged.
- Workspace click/scroll, the four-number window and side dots behave as
  before.
- `./scripts/check`, `./scripts/palette-check` and `./install.sh --dry-run`
  pass.

Constraints and dependencies:

- Reuse `scripts/waybar-workspaces`, the existing cache location and the
  generated include; do not replace the CFFI workspace pager.
- Keep the Waybar process name `waybar` (for example via `exec`) so existing
  `pkill`/signal restart logic keeps working.
- AshOS startup and restarts already rely on `~/dotfiles`; the startup check
  may use the same path.
- The niri startup change takes effect after a niri config reload or the next
  login.
- No background file watcher: if generated files disappear while Waybar is
  running, the current loaded module keeps working and the next normal start
  recovers them.
- Out of scope: workspace pager internals/visual redesign, Ash's separated
  workspaces, daemon-based file watching and cache location changes.

## Local dependencies and open choices

- **P2-2 → P2-1:** P2-2 (dynamic window/brand identity) must precede P2-1
  (Control Center refinement) so the refined Mac Control Center builds on
  theme/app identity tokens or properties instead of hard-coded Ash branding.
- **P2-2:** choose between theme/app identity tokens and properties; Ash
  remains the default identity, launcher window matching must be updated, and
  no per-theme QML trees are allowed.
- **P2-1:** keep the lighter sidebar, grouped cards with separators,
  typography hierarchy, unified controls and restrained animations
  token-driven; Ash stays unchanged.
- **P2-3:** choose the basic controls backed by existing services (for example
  volume/mute, network state, a theme/wallpaper shortcut and an Open Control
  Center action/button), omit unavailable hardware, keep exactly one
  popover/window, use no shell commands in QML and reuse theme components and
  tokens.
- **P2-4:** choose PipeWire/`AudioService` or the existing WirePlumber module
  as the backing implementation; keep the compact macOS-like volume
  interaction/popover with clear fill/handle, mute, scroll step and slider
  feedback, and keep Ash's volume drawer unchanged.
- **P3-1:** builds on the P1-4 live frosted glass; the Spotlight-like
  launcher presentation remains an exploration.
- **P3-3:** builds on P1-7 notification polish.
- **P3-4:** depends on P2-3 and P2-4; network/Bluetooth/brightness popovers
  stay service-driven, and Bluetooth remains blocked until BlueZ is
  available.
- **P3-5:** evaluate a dock or styled workspace strip without harming tiling
  usability.
- **P3-6:** Graphite, Sonoma and Sequoia presets are optional additions
  built from the same token system.

## Constraints

- All repository content stays in English.
- Keep transactional personalization writes, validation and byte-for-byte
  rollback.
- Keep Ash defaults, square geometry, opaque surfaces and Departure Mono;
  applying/resetting Ash must stay byte-identical to the tracked baseline.
- QML pages only display state and call services; no `nmcli`, `pactl`,
  `wpctl` or `niri msg` in page code.
- Do not duplicate QML components per theme; add data/tokens to `Theme.qml`.
- Do not install packages or use `sudo` without permission; do not run
  `gtklock`.
- Palette contrast is enforced with WCAG relative-luminance checks: `fg`
  7:1, `fg-muted` 4.5:1, `fg-subtle`/`accent`/`warning`/`error` 3:1 on all
  four surfaces, and `accent` 4.5:1 on `bg`; `personalization validate`
  checks built-in presets and `palette-check` checks the active palette with
  rollback.
- Fuzzel live transparency uses layer-rule `background-effect` with `blur
  true` and `xray false` so the live window underneath is blurred rather
  than only the wallpaper; window rules keep niri's xray path. Fuzzel
  `selection-radius` is rendered from `radius_small` in the `[border]`
  block, not `[main]`.
- Notifications: the `^notifications$` niri layer rule omits layer/popup
  blur and layer shadow so no backdrop is painted outside Mako's transparent
  margins, while other layer surfaces keep blur and shadow;
  `notification_opacity` stays independent of `surface_opacity`, and
  `palette-check` verifies Mako's main background alpha from `Theme.qml`.
- Calendar placement and styling are token-rendered (`calendar_gap`,
  `module_spacing`): marker blocks emit offsets and CSS with no static
  `TOP_MARGIN`/`CLOCK_OFFSET` or hard-coded CSS.
- UI font-size scaling stays token-driven via `font_size_delta`: CSS px for
  Waybar/nwg-bar/gtklock, pt (0.75 × px) for Fuzzel/mako/Waybar calendar,
  and VSCodium `workbench.experimental.fontSize` = 13 + delta (key omitted at
  0); `Theme.fontSize(base)` is used by Control Center text and previews.
