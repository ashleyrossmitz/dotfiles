# MacOS theme improvement plan

Updated: 2027-01-01
Source: user's Obsidian notes about fixing and extending the MacOS theme and
the local `macOS_reference.jpg` reference screenshot (macOS desktop with a
unified translucent menu bar, frosted rounded window chrome and a translucent
dock).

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

The cross-theme AshOS requests and the urgent duplicate-Control-Center fix
live in `.ai/ASHOS_PLAN.md`.

## Priorities

Ordered so correctness and readability come before broad visual redesign, and
broad visual redesign comes before optional new surfaces.

| ID | Priority | Item | Why / acceptance |
| --- | --- | --- | --- |
| P0-1a | P0 | Font roles (done) | Separate UI font from monospace/terminal/editor font, use JetBrainsMono Nerd Font Mono for Mac terminal/code, route Fontconfig Mono/monospace vs UI patterns, map VSCodium UI/editor fields with `workbench.experimental.fontFamily`. Ash single-role output stays byte-identical. |
| P0-1b | P0 | UI font size scaling (done) | Scale UI text up about 2 px in the Mac theme via a validated style token (control sizes and typography hierarchy included). Ash stays unchanged. |
| P0-2 | P0 | Fuzzel selection contrast (done) | Selected row stands out clearly with mouse and keyboard while keeping text readable; validated `selection_tint` blends palette `bg-alt` toward `accent`, Ash stays unchanged. |
| P0-3 | P0 | Niri overview focus ring (done) | Overview scales windows ~0.5×, turning a 1 px ring into a sub-pixel stroke with only bottom/right edges; radius/clip/blur/shadow ruled out. `niri_focus_ring_body` now raises an enabled 1 px ring to 2 px; Ash stays byte-identical. |
| P1-1 | P1 | Waybar token foundation (done) | Added validated `bar_style` (`separated`/`unified`), `bar_radius`, `bar_opacity`, `bar_padding`, `module_spacing` and `module_background`; defaults reproduce Ash's separated look and Mac's CSS stays unchanged until P1-2. |
| P1-2 | P1 | Unified Mac top bar (done) | Unified translucent panel with slight rounding and no module frames; workspaces left, clock centre, tray/sound/network/Control Center right. `bar_style` selects the generated Waybar layout; `bar_margin` floats it 16 px from the top/left/right edges like niri's window gaps; Ash keeps its separated baseline. |
| P1-3 | P1 | Official macOS palette (done) | Use Apple's dark-mode system palette (for example systemBlue `#0A84FF`, systemGray steps) with checked contrast and updated palette docs. |
| P1-4 | P1 | Frosted glass, Fuzzel transparency and radius hierarchy | Stronger surface translucency/blur where supported, subtle highlights, and outer window radius larger than card radius. Mac Fuzzel is live frosted glass (45% graphite veil with desaturated blur) so the window underneath is visible (not a static panel or stale wallpaper) while prompt, text, selection and border remain readable; Ash stays byte-identical. |
| P1-5 | P1 | Mac numbered workspaces (done) | Replaced the dot glyphs in the unified Mac bar's top-left workspaces with a local Waybar CFFI pager (`cffi/workspaces#mac`) that shows at most four numbered workspaces in equal 30×30 px tabular buttons, collapses hidden sides into dots, slides the four-number window with the focused workspace and keeps click/scroll navigation and the matching Mac active pill; Ash's separated dot-glyph workspaces stay unchanged. |
| P1-6 | P1 | Mac Waybar power menu (done) | Added the existing `custom/power` button to the unified Mac bar after Control Center; it opens the existing themed `nwg-bar` menu with Lock, Logout, Reboot and Shutdown, reusing the shared module/actions and Mac style tokens with a symmetric bar inset. Ash's separated layout stays unchanged. |
| P1-7 | P1 | Mac notifications polish (done) | Fix Mako placement, width, spacing, typography, urgency colors and icon/text alignment for Mac; verify live low, normal and critical notifications; Ash notifications stay unchanged. |
| P1-8 | P1 | Mac calendar alignment and theme (done) | Open the calendar below the floating Mac bar, aligned with the centered clock; style header, day names, selected/highlighted dates, frame and padding from tokens; remove stale hard-coded offsets/CSS; C compiles and GTK CSS parses; Ash alignment stays unchanged. |
| P2-2 | P2 | Dynamic window/brand identity (before P2-1) | Replace hard-coded `Ash Control Center` title and Sidebar `Ash`/`A` brand with theme/app identity tokens or properties; Ash remains the default identity; update launcher window matching; no per-theme QML trees. |
| P2-1 | P2 | Control Center refinement | Token-driven lighter sidebar with monochrome icons (remove the Ash brand lock, `SETTINGS` heading and footer captions from the Mac variant), grouped cards with separators instead of border-heavy cards, typography hierarchy, unified switches/sliders/dropdowns/buttons and restrained window/page animations; Ash stays unchanged. |
| P2-3 | P2 | Mac gear quick-settings popover | Clicking the gear opens a compact top-right popover with basic useful controls backed by existing services (for example volume/mute, network state, a theme/wallpaper shortcut and an Open Control Center action/button), omitting unavailable hardware; no shell commands in QML; exactly one popover/window; reuses theme components and tokens. |
| P2-4 | P2 | macOS-style volume control | Replace the Mac bar volume drawer with a compact macOS-like volume interaction/popover (clear fill/handle, mute, scroll step and slider feedback) backed by PipeWire/`AudioService` or the existing WirePlumber module; Ash's volume drawer stays unchanged. |
| P3-1 | P3 | Spotlight-style Fuzzel | Compact centred launcher, large search field, clean results with icons; builds on the P1-4 live frosted glass. |
| P3-2 | P3 | Window decoration consistency | Coherent active/inactive borders, radii, shadows and floating-window treatment. |
| P3-3 | P3 | Notification Center | Unified mako/notification presentation matching the Mac shell; builds on P1-7. |
| P3-4 | P3 | Remaining system popovers | Network/Bluetooth/brightness menus anchored to their bar items after P2-3/P2-4, driven by services, not shell commands in QML pages; Bluetooth remains blocked until BlueZ is available. |
| P3-5 | P3 | Dock or tiling analog | Evaluate a dock or styled workspace strip without harming tiling usability. |
| P3-6 | P3 | Palette variants | Optional Graphite, Sonoma and Sequoia presets built from the same token system. |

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

## Progress

- [x] P0-1a Font roles (UI vs monospace, Fontconfig routing, VSCodium mapping)
- [x] P0-1b UI font size scaling
- [x] P0-2 Fuzzel selection contrast
- [x] P0-3 Niri overview focus ring
- [x] P1-1 Waybar token foundation
- [x] P1-2 Unified Mac top bar
- [x] P1-3 Official macOS palette
- [x] P1-4 Frosted glass, Fuzzel transparency and radius hierarchy
- [x] P1-5 Mac numbered workspaces
- [x] P1-6 Mac Waybar power menu
- [x] P1-7 Mac notifications polish
- [x] P1-8 Mac calendar alignment and theme
- [ ] P2-2 Dynamic window/brand identity
- [ ] P2-1 Control Center refinement
- [ ] P2-3 Mac gear quick-settings popover
- [ ] P2-4 macOS-style volume control
- [ ] P3-1 Spotlight-style Fuzzel
- [ ] P3-2 Window decoration consistency
- [ ] P3-3 Notification Center
- [ ] P3-4 Remaining system popovers
- [ ] P3-5 Dock or tiling analog
- [ ] P3-6 Palette variants

### Work log

- 2027-01-01: P1-8 done — added a validated `calendar_gap` style token
  (`calendarGap`, int 0..32, default 4, Mac 8) and moved Waybar calendar
  placement and complete CSS into token-rendered marker blocks in
  `modules/waybar/calendar-popup.c`. The static `TOP_MARGIN 4`/`CLOCK_OFFSET
  8` macros and hard-coded CSS were removed: the `calendar-layout` block
  emits `CALENDAR_TOP_MARGIN` from `calendar_gap` and
  `CALENDAR_CLOCK_OFFSET` from `module_spacing` for separated bars (Ash 8) or
  0 for unified bars (Mac), matching `#clock`'s `margin-left`. The always
  rendered `theme-style` block covers frame surface/border/radius/shadow,
  transparent calendar/view backgrounds, font size, padding, header
  surface/border/radius/padding, buttons and hover, day-name highlight,
  active/selected/indeterminate dates and day-number padding from tokens and
  palette roles. Ash defaults (padding 8) produce `6px 4px` header / `2px
  3px` day padding, `@cal_bg_alt` hover, square corners and opaque frame;
  Mac (padding 12, gap 8) produces `8px 6px` / `3px 4px`, rounded translucent
  frame/header and accent-blue bold day names/selected pill. `Theme.qml`
  gained default `calendarGap: 4`, `PersonalizationService.qml` syncs it
  live (51 style tokens total), and `themes/mac/theme.toml` sets
  `calendar_gap = 8`. Because the Ash CSS is now generated, the committed
  Ash baseline for `calendar-popup.c` and `Theme.qml` contains the rendered
  Ash bytes and `calendarGap: 4`, keeping reset byte-identical. Verified live
  Mac popup: frame x=789..1130 (center 959.5) below clock glyphs x=863..1055
  (center 959.0), bar bottom y=63 to frame top y=72 (8 px gap), themed
  header/day names/selected/padding/frame; isolated harness passed Ash
  baseline compile/CSS parse, invalid/stale/corrupt rejection, layout/CSS
  derivation, rollback, Mac apply/palette/font switches and byte-identical
  Ash reset; extracted calendar CSS parsed by the GTK 3 CSS parser and C
  compiled; `./scripts/check`, `./scripts/palette-check` and
  `./scripts/personalization validate` pass. Updated README and `.ai/`
  memory. Awaiting evaluation before P2-2/P2-1.
- 2026-12-27: P1-7 follow-up — removed niri's notification layer effects so
  no backdrop is painted outside Mako's transparent margins: the
  `^notifications$` layer rule omits both layer/popup `background-effect`
  blur and the layer `shadow` (`layer_blur=False, layer_shadow=False`),
  keeping only radius/popup metadata; other layer surfaces keep blur and
  shadow. A first blur-only pass still left the soft layer shadow visible
  around cards, so the second pass removed the shadow as well. Added a
  validated `notification_opacity` token (real 0.25–1.0, default 1.0, Mac
  0.6 → Mako `background-color=#1c1c1e99`), independent of `surface_opacity`;
  `palette-check` now verifies the main Mako background alpha from
  `Theme.qml` as well. `Theme.qml` gains default `notificationOpacity: 1.0`,
  `PersonalizationService.qml` syncs it live (51 style tokens total), and Ash
  keeps byte-identical marker bytes. Verified live low/normal/critical
  notifications: sharp wallpaper visible through the translucent cards, no
  blurred/shadowed halo outside frames (zero changed pixels outside the three
  card rectangles versus the no-notification baseline), 360 px width, 10 px
  gaps, 16 px insets, critical `#2c2c2edb`/red border and muted low priority
  readable; isolated harness passed Ash baseline/reset byte-identical, Mac
  apply/palette switches, 17 invalid token cases, Niri notification blur and
  shadow omission, corrupt Mako/marker/alpha rejection, palette-check
  rejection and rollback; `./scripts/check` and
  `./scripts/personalization validate` pass.
- 2026-12-27: P1-7 done — added seven validated Mako style tokens:
  `notification_width` (200–640, default 300, Mac 360),
  `notification_height` (60–480, default 100, Mac 180),
  `notification_icon_size` (16–128, default 64, Mac 40),
  `notification_icon_radius` (0–32, default 0, Mac 8),
  `notification_body_style` (`same`/`smaller`, default `same`, Mac
  `smaller` via `<b>%s</b>\n<span size="smaller">%b</span>`),
  `notification_low_border_role` (`accent-dim`/`border`, default
  `accent-dim`, Mac `border`) and `notification_critical_opacity`
  (0.25–1.0, default 1.0, Mac 0.86 → `#2c2c2edb`). The marker block emits
  width/height/icon-size/icon-radius/format only when non-default; the
  renderer updates `[urgency=low] border-color` and
  `[urgency=critical] background-color` outside the marker block, and style
  validation plus `palette-check` read the active roles/opacity from
  `Theme.qml` so palette switches follow. Mac also uses
  `notification_padding = 14` with `margin = 10` and `outer_margin = 6`,
  preserving the 16 px top/right inset aligned below the floating bar,
  Inter 12.5 pt (bold title, smaller body), 40 px rounded icons, muted low
  text and a translucent critical surface. Ash defaults keep the original
  marker bytes and rewrite urgency lines to the same bytes, so reset remains
  byte-identical. Verified live low/normal/critical notifications: 360 px
  wide cards, ~106 px dynamic height with no truncation, 10 px gaps, 16 px
  insets, 40 px rounded icons, red critical border and muted low priority;
  isolated harness verified Ash baseline/reset byte-identical, Mac
  apply/palette switches, 14 invalid token cases, corrupt Mako/marker
  rejection, palette-check rejection and transaction rollback;
  `./scripts/check` and `./scripts/personalization validate` pass. Updated
  README and `.ai/` memory. Awaiting evaluation before P1-8.
- 2026-12-26: P1-6 done — added the existing `custom/power` module to the
  unified Mac bar after `custom/control-center` in the generated layout, so
  its `on-click: nwg-bar` opens the same four-action menu as the separated
  bar (Lock → gtklock, Logout → `niri msg action quit`, Reboot →
  `systemctl reboot`, Shutdown → `systemctl poweroff`) with no duplicated
  actions or template changes. Unified CSS zeroes `#custom-power`'s
  separated-bar `margin-right` so the panel has symmetric edge insets. The
  existing token-driven `nwg-bar` Mac marker block supplies the matching
  rounded translucent card, Inter 16 px labels, subtle hover and accent
  focus/active states. Verified live bar screenshot with the power glyph at
  the right edge, live `nwg-bar` menu screenshot with all four themed
  buttons, GTK CSS parsing of Waybar and nwg-bar styles, isolated
  byte-identical Ash baseline/nwg-bar restore, stale layout rejection,
  rollback and static checks. Updated README and `.ai/` memory. Awaiting
  evaluation before P1-7.
- 2026-12-26: P1-5 follow-up done — capped the unified Mac workspace strip
  at four numbered workspaces. Built-in `niri/workspaces` cannot paginate, so
  `modules/waybar/waybar-workspaces.c` implements a local Waybar CFFI ABI v2
  module (`cffi/workspaces#mac`) that talks to niri over its Unix socket with
  a worker thread and dependency-free JSON parser. Unified layout points at
  `~/.cache/waybar-workspaces/waybar-workspaces.so` and maps scroll actions to
  `FocusWorkspaceUp`/`FocusWorkspaceDown`; click sends `FocusWorkspace` by id.
  The four-number window follows the focused workspace and shows one dot per
  hidden side (active 1–4 `1 2 3 4 .`, 5 `. 2 3 4 5 .`, 6 `. 3 4 5 6 .`,
  24 `. 21 22 23 24`). Buttons stay 30×30 px with tabular digits, accent pill
  and built-in-like `niri-workspace`/`focused`/`active`/`urgent`/`empty`/
  `current_output` classes; workspaces are filtered to the bar output via the
  window CSS class. `scripts/waybar-workspaces` caches the build; `install.sh`
  and unified personalization applies run it before Waybar starts/reloads.
  Verified live Mac screenshots for active workspaces 1/5/24 with 24
  workspaces, C fake-Niri harness for pagination/click/scroll/urgent/empty/
  output filtering/worker refresh, isolated Ash byte-identical/corrupt-layout/
  rollback tests, live Mac↔Ash reset and static checks. Updated README and
  `.ai/` memory. Awaiting evaluation before P1-6.
- 2026-12-26: P1-5 done — replaced the unified Mac bar's dot-glyph
  workspaces with numbers. `WAYBAR_LAYOUT_UNIFIED` now lists
  `niri/workspaces#mac` and configures it with `format: "{index}"`; the
  original `niri/workspaces` dot-glyph config remains in static
  `config.jsonc` for Ash's separated layout. Unified CSS gives workspace
  buttons `min-width: 0`, `min-height: 30px`, `padding: 0 10px` and
  `font-feature-settings: "tnum"` (Inter digits are proportional and GTK
  left-aligns the label when extra min-width exists), producing equal 30×30
  px targets with centered digits and the existing 30 px rounded accent
  active pill. Verified live with workspaces 1 and 2 active, isolated Ash
  byte-identical and corrupt-layout rollback tests, Mac↔Ash live reset and
  static checks. Updated README and `.ai/` memory. Awaiting evaluation
  before P1-6.
- 2026-12-25: P1-4 done — added validated style tokens
  `fuzzel_transparent` (bool, default false, Mac true) and
  `highlight_opacity` (real 0..0.5, default 0, Mac 0.08) across the manifest
  schema, `Theme.qml`, state payload and `PersonalizationService`. Mac now
  uses stronger translucency, shadows and a clear radius hierarchy:
  `window_radius = 18` above card `radius = 12` (`radius_small = 7`),
  `surface_opacity = 0.66`, `window_opacity = 0.72`,
  `terminal_opacity = 0.82`, `overlay_opacity = 0.32`, `bar_opacity = 0.62`,
  `shadow_blur = 32.0`, `shadow_opacity = 0.4` and `shadow_offset = 8.0`.
  Fuzzel transparent mode renders a 45% graphite veil
  (`background=1c1c1e73`), white `fg` prompt (`prompt=ffffffff`), palette
  `match` hits (`match=64d2ffff`), neutral `border` selection at 90%
  (`selection=48484ae6`) and border `0.85` with blur (`border=48484ad9`);
  the launcher layer blur adds `saturation 0.65`, and validation checks both
  transparent and non-transparent color/alpha roles. Subtle 1 px top highlights
  use `css_highlight`/`css_box_shadow` (prepended `inset 0 1px 0
  rgba(255, 255, 255, 0.08)`) in Waybar/nwg-bar/gtklock/calendar CSS, the new
  `ui/GlassHighlight.qml` on the Control Center window/cards/wallpaper picker
  and `ThemePreview.qml`; Ash at defaults emits no highlight. Unified Waybar
  gets its own niri layer rule (radius 12, shadow, blur) instead of
  popups-only, and all layer-rule `background-effect` blocks emit
  `blur true` + `xray false` so Fuzzel's transparent surface blurs the live
  window underneath instead of only the wallpaper (window rules keep niri's
  xray path). Updated README, PALETTE.md and `.ai/` memory. Verified static
  checks, GTK3 CSS parsing, isolated style apply/rollback with corrupt-alpha
  rejection and byte-identical restore, live Mac apply/screenshots (Control
  Center glass/cards, Fuzzel over Alacritty and over blurred wallpaper with
  readable text/selection/border), live Mac→Ash reset with generated configs
  matching HEAD byte-for-byte and no runtime errors. Follow-up 2026-12-26:
  user evaluation reported oversaturated Fuzzel background and hard-to-see
  prompt/selection on wallpaper; after screenshot comparisons (veil alpha,
  blur saturation, prompt and selection variants) Fuzzel was balanced with a
  45% graphite veil, white prompt, cyan matches, neutral border selection and
  launcher blur `saturation 0.65`; live wallpaper/Alacritty screenshots,
  isolated rollback/corrupt-color tests and Ash byte-identical checks passed.
  Awaiting evaluation before P1-5.
- 2026-12-24: plan refreshed from the user's additional Mac note (captured
  2026-12-23): added P1-4 Fuzzel live frosted transparency, P1-5 numbered
  workspaces, P1-6 power menu, P1-7 notifications polish, P1-8 calendar alignment/theme,
  P2-3 gear quick-settings popover and P2-4 macOS-style volume control;
  ordered P2-2 identity before P2-1 refinement. Cross-theme AshOS requests
  and the urgent duplicate-Control-Center fix are in `.ai/ASHOS_PLAN.md`. No
  implementation in this step; awaiting evaluation before starting A0-1 and
  P1-4.
- 2026-12-24: P1-3 done — replaced Mac's hand-tuned palette with Apple's
  dark-mode system colors: `systemGray6`/`systemGray5`/`systemGray4`
  surfaces, `label` white text, `secondaryLabel` flattened over `bg-raised`
  for `fg-muted`, opaque `systemGray` for `fg-subtle`, `systemBlue` accent,
  `systemCyan` search match, system status colors and system ANSI colors
  with documented 25% white bright variants (`black`/`white` use Apple
  grays, `cyan` derives both slots from `systemTeal` so no ANSI value
  collides with `match`). Derived tokens (`bg-alt`, `bg-gradient`,
  `fg-muted`, `fg-subtle`, `accent-dim`, bright ANSI) are noted in
  `palettes/mac.toml` and `PALETTE.md`. Added WCAG
  relative-luminance contrast checks in `personalization_palette.py`,
  enforced on every built-in preset by `personalization validate` and on the
  active palette by `palette-check`/transactional rollback: `fg` 7:1,
  `fg-muted` 4.5:1, `fg-subtle`/`accent`/`warning`/`error` 3:1 on all four
  surfaces, plus `accent` 4.5:1 on `bg`. Mac minima: `fg` 11.35 on raised,
  `fg-muted` 4.58 on raised, `fg-subtle` 3.48 on raised, `accent` 4.66 on
  bg (3.11 on raised), `warning` 8.04, `error` 3.33; Fuzzel selection
  `#184f88` keeps `fg` 8.36 and `match` 4.86. Updated theme description,
  README, `PALETTE.md` contrast and Apple provenance notes, and `.ai/`
  memory. Verified Mac/Ash apply/reset round trip with byte-identical Ash
  baseline, `./scripts/check`, `./scripts/palette-check`,
  `./scripts/personalization validate`, `py_compile`, `niri validate`,
  `git diff --check`, live Mac screenshot and Control Center/Fuzzel checks;
  awaiting user evaluation before P1-4.
- 2026-12-23: P1-2 follow-up — added validated `bar_margin` token (0..48,
  default 0; Mac 16) emitted as the generated layout's top/right/left margin
  so the bar floats with the same 16 px gap as niri's default windows; unified
  CSS halves inherited module horizontal padding from `bar_padding` (Mac 4 px)
  to tighten gaps between right-side modules. Verified live geometry, GTK CSS
  parsing, isolated layout/QML/rollback tests, static checks and Ash baseline
  restore; awaiting evaluation.
- 2026-12-23: P1-2 done — opted Mac into the unified top bar
  (`bar_style = "unified"`, `bar_radius = 12`, `bar_opacity = 0.76`,
  `bar_padding = 8`, `module_spacing = 8`, `module_background = false`).
  `config.jsonc` now includes the generated `layout.jsonc`; the style
  renderer writes and validates it transactionally from `bar_style`.
  Separated keeps Ash's original layout and empty style block; unified uses
  workspaces left, clock centre, and tray, sound, network and Control Center
  right. Added the `custom/control-center` module calling
  `scripts/control-center`; unified CSS paints one panel, applies
  `bar_padding` to the inner box (window padding did not thicken the layer
  surface), zeroes module top/bottom margins, applies module spacing with
  zero left margins on the edge modules, and makes module frames transparent.
  Verified CSS parsing, isolated apply/rollback, live Mac/Ash screenshots and
  static checks; awaiting user evaluation before P1-3.
- 2026-12-23: P1-1 done — added validated Waybar composition tokens
  `bar_style` (string enum `separated`/`unified`, default `separated`),
  `bar_radius` (0..40, default 0), `bar_opacity` (0.25..1.0, default 1.0),
  `bar_padding` (0..32, default 0), `module_spacing` (0..32, default 8) and
  `module_background` (default true). The style schema now handles string
  enums in manifests, `Theme.qml`, payload and live QML sync.
  `waybar_style_body` emits a unified `window#waybar` panel only for
  `bar_style = unified`, applies `module_spacing` to module `margin-left`, and
  removes module cards when `module_background = false`; defaults keep Ash
  byte-identical and leave Mac's separated CSS unchanged pending P1-2.
- 2026-12-21: captured the user's note and reference, defined the ordered plan
  and priorities; starting with P0-1.
- 2026-12-21: P0-1a done — theme manifests accept optional `mono_font`; Mac
  uses Inter for UI and JetBrainsMono Nerd Font Mono for Alacritty/VSCodium
  code fields; Fontconfig routes Mono/monospace patterns to mono and other
  patterns to UI; VSCodium sets `workbench.experimental.fontFamily` to UI and
  markdown/scm to UI while editor/chat/terminal/debug/notebook use mono;
  `sync_state` reads UI from `Theme.qml` and mono from Alacritty. Verified
  static checks, isolated `fc-match`/VSCodium tests, live apply/reset round
  trip with byte-identical Ash baseline. Awaiting user evaluation; next is
  P0-1b (UI size scaling).
- 2026-12-23: P0-3 done — reproduced the overview focus ring missing its top
  and left edges. Isolated live niri 26.04 tests ruled out corner radius,
  `clip-to-geometry`, blur, shadow and the window rule itself; a 1 px
  `focus-ring` width becomes sub-pixel at the overview's ~0.5× scale.
  `niri_focus_ring_body` now raises an enabled 1 px ring to 2 px (0 stays 0,
  2–4 unchanged); Mac shows all four edges in normal and overview views, Ash
  remains byte-identical, and no separate overview ring-width option exists in
  niri 26.04. Verified with live screenshots, config reload and checks.
- 2026-12-23: P0-2 follow-up — moved Fuzzel `selection-radius` from the
  invalid `[main]` block to `[border]` (rendered from `radius_small`), fixing
  `fuzzel --check-config` and rounding the Mac selected row (Ash stays
  `selection-radius=0`). Verified live screenshot with rounded corners.
- 2026-12-23: P0-2 done — added validated style token `selection_tint`
  (`selectionTint` in `Theme.qml`, real 0..0.5, default 0, Mac 0.45) that
  blends Fuzzel's selected-row background from palette `bg-alt` toward
  `accent` in sRGB while keeping the existing opacity-derived alpha.
  `apply_style` writes the derived RGB/alpha in the shared transaction and
  palette changes re-render it; `palette-check` verifies the blend from
  `Theme.qml` and style validation rejects stale color/alpha. Mac's selection
  becomes `#455f87e5` (~2.6:1 against `bg`; `fg` ~5.9:1, selection `match`
  ~3.5:1), clearly visible over the frosted panel for both hover and keyboard
  selection; Ash keeps `bg-alt` at tint 0 byte-identically. Verified static
  checks, isolated rendering/validation/rollback and live Fuzzel screenshot.
- 2026-12-22: P0-1b done — added style token `font_size_delta`
  (`fontSizeDelta` in `Theme.qml`; default 0, range 0..8, Mac 2) and
  `Theme.fontSize(base)` for Control Center text, previews use the previewed
  theme delta, and fixed text containers/buttons scale so text does not
  clip. Native renderers add the delta to Waybar/nwg-bar/gtklock CSS (px),
  Fuzzel/mako/Waybar calendar (pt, 0.75 × px), and VSCodium
  `workbench.experimental.fontSize` (13 + delta, key omitted at 0).
  Validated all targets; verified static checks, isolated rendering and
  validation tests, transactional rollback, live Mac↔Ash round trip
  byte-identical baseline, and offscreen Quickshell layout harness at
  delta 2 across pages/cards. Awaiting user evaluation; next is P0-2
  (Fuzzel selection contrast).
