# Session log

New entries on top. Each entry: goal, done, unfinished, next step.

## 2027-01-01 — Mac P1-8: Calendar alignment and theme

**Goal:** open the calendar below the floating Mac bar, aligned with the
centered clock; style header, day names, selected/highlighted dates, frame
and padding from tokens; remove stale hard-coded offsets/CSS; keep Ash
alignment/look byte-identical under reset, preserve transactional
validation/rollback and the working-tree Mac configs; verify live, update
docs/memory, commit/push and stop for evaluation before P2-2/P2-1.

**Done:**
- `scripts/personalization_style.py`: added validated `calendar_gap`
  (`calendarGap`, int 0..32, default 4, Mac 8); the new `calendar-layout`
  marker block in `modules/waybar/calendar-popup.c` emits
  `CALENDAR_TOP_MARGIN` from `calendar_gap` and `CALENDAR_CLOCK_OFFSET` from
  `module_spacing` for separated bars (Ash 8) or 0 for unified bars (Mac);
  `calendar_style_body` now always renders complete token/palette-driven CSS
  (frame, transparent calendar/view backgrounds, font size, padding, header
  surface/border/radius/padding, buttons/hover, highlight, active, selected,
  indeterminate, day-number padding) with Ash-default `6px 4px` / `2px 3px`
  padding and `@cal_bg_alt` hover preserved and Mac `8px 6px` / `3px 4px`
  derived from `calendar_padding = 12`. Removed old `TOP_MARGIN`/`CLOCK_OFFSET`
  and static CSS from the C source.
- `themes/mac/theme.toml` sets `calendar_gap = 8`; `Theme.qml` gains default
  `calendarGap: 4`; `PersonalizationService.qml` syncs `style.calendarGap`
  live (51 style tokens total). Committed Ash baseline for `calendar-popup.c`
  and `Theme.qml` now contains rendered Ash calendar CSS and `calendarGap: 4`.
- Live verification: rebuilt cache binary, launched `scripts/calendar-popup`,
  confirmed exclusive `waybar-calendar` overlay, captured open/closed
  screenshots; clock glyphs x=863..1055 (center 959.0) vs frame x=789..1130
  (center 959.5), bar bottom y=63 to frame top y=72 (8 px gap), rounded
  translucent frame/header, blue bold day names, selected accent pill and
  token padding visible; closed popup and verified overlay layer empty.
- Isolated harness `/tmp/opencode/p18-harness.py` passed all checks: Ash
  baseline compile/CSS parse/defaults, invalid token and missing QML property
  rejection, layout derivation (separated/unified/custom spacing), custom CSS
  derivation, stale layout/CSS marker and palette-define corruption
  rejection, rollback on palette-check failure, Mac apply/palette/font
  switches, byte-identical Ash reset.
- GTK CSS parser accepted extracted calendar CSS; calendar C compiled;
  `./scripts/check`, `./scripts/palette-check`, `./scripts/personalization
  validate` passed. Updated README and `.ai/` memory.

**Unfinished / notes:**
- Active live state remains Mac; the 15 generated Mac config diffs stay
  uncommitted.
- `./scripts/check` cleans module build outputs on exit; live cache calendar
  binary remains at `~/.cache/waybar-calendar/waybar-calendar`.

**Next:** wait for explicit evaluation, then advance to P2-2/P2-1 per
`.ai/MAC_THEME_PLAN.md` and `.ai/ROADMAP.md`.

## 2026-12-27 — Mac P1-7 follow-up: Remove notification layer shadow

**Goal:** after the blur-only fix the user still saw a glass-like blurred
backdrop around notifications; remove all compositor effects outside the Mako
cards while keeping the translucent card background and validation tests.

**Done:**
- `scripts/personalization_style.py`: `niri_layer_rule` gained
  `layer_shadow=False`; the `^notifications$` rule now passes both
  `layer_blur=False` and `layer_shadow=False`, omitting layer/popup
  `background-effect` and the layer `shadow` block (which was applied to
  Mako's larger surface including transparent 10 px margins). Card/popup
  radius metadata remains; Waybar/launcher/gtk-layer-shell keep blur and
  shadow.
- Applied live `./scripts/personalization theme mac`; `palette-check` and
  `personalization validate` passed. Isolated harness re-run passed all
  checks including the notification rule having neither `background-effect`
  nor `shadow` while other layer rules keep both, Ash baseline/reset
  byte-identical, 17 invalid token cases, corrupt input rejection and
  rollback.
- Live verification: captured low/normal/critical notifications over the
  sharp wallpaper (`/tmp/opencode/p17-shadow-final.png`, crop
  `/tmp/opencode/p17-shadow-final-crop.jpg`, screenshot also restored at
  `~/Pictures/Screenshots/Screenshot from 2026-12-27 16-35-24.png`) and
  compared against a no-notification baseline of the same wallpaper: zero
  changed pixels outside the three card rectangles (critical 360×106 at
  y=80..185, normal y=196..301, low y=312..417, 10 px gaps); critical border
  red, neutral borders, `#1c1c1e99` translucent cards readable over wallpaper.
- Updated `.ai/` memory (`MAC_THEME_PLAN`, `KNOWN_ISSUES`, `ROADMAP`,
  `DECISIONS`, `CONTEXT`, `ARCHITECTURE`, `SESSION_LOG`).

**Unfinished / notes:**
- Active live state remains Mac; the 15 generated Mac config diffs stay
  uncommitted.
- Niri layer rule still carries `geometry-corner-radius 12` and popup radius
  7 metadata, but no layer effects are rendered around cards.

**Next:** wait for explicit evaluation, then advance to P1-8 per
`.ai/MAC_THEME_PLAN.md` and `.ai/ROADMAP.md`.

## 2026-12-27 — Mac P1-7 follow-up: Sharp translucent notifications

**Goal:** after reviewing the latest screenshots, remove the blurred
background behind notification frames and make the notification card itself
translucent but still readable, keeping Ash reset bytes and transactional
validation intact.

**Done:**
- `scripts/personalization_style.py`: added `notification_opacity` (QML
  `notificationOpacity`, real 0.25–1.0, default 1.0, Mac 0.6); Mako's main
  `background-color` now uses this token explicitly instead of
  `surface_opacity`. `niri_layer_rule` gained `layer_blur=False` for the
  `^notifications$` layer rule: no layer or popup `background-effect` blocks
  (Mako's layer surface includes its transparent margin, so blur painted a
  visible rounded halo outside each card); card radius/shadow and popup radius
  stay, and Waybar/launcher/gtk-layer-shell keep blur.
- `scripts/palette-check`: reads `notificationOpacity` from `Theme.qml` and
  validates the raw main Mako `background-color` base+alpha alongside the
  urgency checks, so palette switches and stale cards are caught.
- `Theme.qml` defaults and `PersonalizationService.qml` live sync gained
  `notificationOpacity`; `themes/mac/theme.toml` sets `notification_opacity =
  0.6` → Mako `background-color=#1c1c1e99`. Ash default stays opaque
  `#1c171d` and byte-identical.
- Live verification on the live Mac apply (`./scripts/personalization theme
  mac`): low/normal/critical notifications over the sharp wallpaper captured
  in `/tmp/opencode/p17-followup-final.png` and crop
  `/tmp/opencode/p17-followup-final-crop.jpg`; cards are 360 px wide, 10 px
  gaps, 16 px insets, no blurred halo outside frames (margin pixels match the
  no-notification wallpaper baseline), and the translucent dark cards show the
  wallpaper through while title/body remain readable; critical is
  `#2c2c2edb` with red border, low text is muted. `makoctl list -j` showed low,
  normal and critical urgencies.
- Isolated harness `/tmp/opencode/p17-followup-harness.py` passed: Ash
  baseline validation and byte-identical reset (Mako matches HEAD), Mac apply
  output with Niri notification blur omitted while other layers keep blur,
  Mac style under Ash/Mac palette switches, 17 invalid token cases rejected,
  corrupt Mako/marker/main-alpha/urgency rejection by style validation and
  `palette-check`, and transactional rollback restoring all target files.
  `./scripts/check`, `./scripts/palette-check` and `./scripts/personalization
  validate` pass.
- Updated README and `.ai/` memory (`CONTEXT`, `ARCHITECTURE`, `DECISIONS`,
  `MAC_THEME_PLAN`, `KNOWN_ISSUES`, `ROADMAP`, `SESSION_LOG`).

**Unfinished / notes:**
- Active live state remains Mac; the 15 generated Mac config diffs stay
  uncommitted. The notification layer shadow remained after this first pass
  and was removed in the next entry.

**Next:** wait for explicit evaluation, then advance to P1-8 per
`.ai/MAC_THEME_PLAN.md` and `.ai/ROADMAP.md`.

## 2026-12-27 — Mac P1-7: Notifications polish

**Goal:** make Mac Mako notifications readable and macOS-like (placement,
width, spacing, typography, urgency colors, icon/text alignment), verify live
low/normal/critical notifications, keep Ash bytes unchanged and preserve
transactional validation/rollback and the live Mac state; stop for evaluation
before P1-8.

**Done:**
- `scripts/personalization_style.py`: added seven validated style tokens:
  `notification_width` (200–640, default 300, Mac 360),
  `notification_height` (60–480, default 100, Mac 180),
  `notification_icon_size` (16–128, default 64, Mac 40),
  `notification_icon_radius` (0–32, default 0, Mac 8),
  `notification_body_style` (`same`/`smaller`, default `same`, Mac
  `smaller` using a bold summary and `<span size="smaller">%b</span>` body
  format), `notification_low_border_role` (`accent-dim`/`border`, default
  `accent-dim`, Mac `border`) and `notification_critical_opacity`
  (0.25–1.0, default 1.0, Mac 0.86 → `#2c2c2edb`). `mako_style_body` emits
  width/height/max-icon-size/icon-border-radius/format only when non-default;
  `mako_urgency_values`/`update_mako_urgency` rewrite `[urgency=low]
  border-color` and `[urgency=critical] background-color` outside the marker
  block and fail when a line is missing or duplicated; `_validate_mako_urgency`
  checks both lines.
- `scripts/palette-check`: reads `notificationLowBorderRole` and
  `notificationCriticalOpacity` from `Theme.qml` and validates the low-border
  palette role plus exact critical background alpha.
- `Theme.qml` defaults and `PersonalizationService.qml` live sync gained the
  seven new token properties; `themes/mac/theme.toml` sets padding 14, margin
  10, outer margin 6, width 360, height 180, icon size 40, icon radius 8,
  smaller body, low border `border` and critical opacity 0.86. The combined
  outer margin + margin keeps the 16 px top/right inset aligned with the
  floating bar.
- Live verification: captured the final low/normal/critical notifications
  with `makoctl list -j`, `/tmp/opencode/p17-final.png` and crop
  `/tmp/opencode/p17-final-crop.jpg`; cards were 360 px wide with a dynamic
  ~106 px height (three-line body, no truncation), 10 px gaps, 16 px top and
  right insets, 40 px rounded icons, bold title/smaller body, muted low text
  with neutral border, and critical `#2c2c2edb` surface with red border.
  `makoctl reload` accepted the config.
- Isolated harness: Ash baseline validation and byte-identical reset (Mako
  matches HEAD), Mac apply output, Mac style under Ash/Mac palette switches,
  14 invalid token cases rejected, corrupt Mako urgency/marker rejected by
  style validation and palette-check, rollback restored all 15 target files
  byte-identically, and corrupt Mako aborted apply with rollback.
  `./scripts/check` and `./scripts/personalization validate` pass.
- Updated README and `.ai/` memory (`CONTEXT`, `ARCHITECTURE`, `DECISIONS`,
  `MAC_THEME_PLAN`, `KNOWN_ISSUES`, `ROADMAP`, `SESSION_LOG`).

**Unfinished / notes:**
- Active live state remains Mac; the 15 generated Mac config diffs stay
  uncommitted.
- Live icon verification used explicit AdwaitaLegacy PNG paths
  (`/usr/share/icons/AdwaitaLegacy/48x48/legacy/dialog-*.png`) because Mako's
  default icon lookup does not resolve symbolic theme names without an
  `icon-path` entry; icon theme lookup was left unchanged.

**Next:** wait for explicit evaluation of P1-7, then advance to P1-8 per
`.ai/MAC_THEME_PLAN.md` and `.ai/ROADMAP.md`.

## 2026-12-26 — Mac P1-6: Waybar power button and themed menu

**Goal:** add a power button to the unified Mac Waybar opening a
theme-matching menu with Lock, Logout, Reboot and Shutdown, reuse the existing
power actions, keep Ash's separated layout unchanged and preserve
transactional validation/rollback and the live Mac state; stop for evaluation
before P1-7.

**Done:**
- `scripts/personalization_style.py`: `WAYBAR_LAYOUT_UNIFIED` now lists the
  shared `custom/power` module after `custom/control-center`; no new module
  definition or action was added. Unified CSS emits
  `#custom-power { margin-right: 0; }` so the separated bar's 10 px outer
  margin does not break the unified panel's symmetric edge inset. No
  changes were needed to `config.jsonc`, `nwg-bar/bar.json` or `nwg-bar`
  styling: the module already runs `nwg-bar`, the template already holds the
  four actions, and the Mac
  `nwg-bar` theme marker already renders palette/radius/opacity/font/shadow
  tokens into the matching rounded translucent menu.
- Re-applied `theme mac` live; layout and unified CSS regenerated and Waybar
  restarted. Live bar screenshot confirmed the power glyph at the right edge
  with balanced inset; launching `nwg-bar` showed the themed card with Lock,
  Logout, Reboot and Shutdown buttons.
- Verified isolated transaction harness: Ash defaults/separated layout/style
  and nwg-bar baseline byte-identical, shared `custom/power` config and
  four-action `bar.json` intact, Mac layout right modules include
  `custom/power` last, Mac nwg-bar and Waybar CSS expected rules present,
  stale layout rejection, corrupt-layout rollback byte-identical and Ash
  restore byte-identical. GTK 3 CSS parser returned zero errors for both live
  styles; `./scripts/check` and `./scripts/personalization validate` passed.
  Updated README and `.ai/` memory (`CONTEXT`, `ARCHITECTURE`, `DECISIONS`,
  `MAC_THEME_PLAN`, `ROADMAP`, `SESSION_LOG`).

**Unfinished / notes:**
- Active live state remains Mac (not reset to Ash); generated config diffs
  remain uncommitted as live Mac state.
- Live pointer click on the Waybar power glyph was not injected (no input
  injection tooling); the shared `on-click: nwg-bar` config and four actions
  are unchanged from the working separated bar, and the menu was verified by
  launching `nwg-bar` directly. Lock/Logout/Reboot/Shutdown actions were not
  triggered (gtklock must not run and session/reboot actions are destructive).

**Next:** wait for explicit evaluation of P1-6, then advance to P1-7 per
`.ai/MAC_THEME_PLAN.md` and `.ai/ROADMAP.md`.

## 2026-12-26 — Mac P1-5 follow-up: paginated four-number workspace strip

**Goal:** fix P1-5 follow-up: show at most four numbered workspaces in the
unified Mac bar, collapse hidden sides into dots and slide the four-number
window as the active workspace moves, while preserving 30×30 clickable
buttons, accent pill, click/scroll navigation, urgent/empty states, Ash
bytes, transactional validation/rollback and live Mac state; stop for
evaluation before P1-6.

**Done:**
- `modules/waybar/waybar-workspaces.c`: new local Waybar CFFI ABI v2 module
  (`cffi/workspaces#mac`, GTK 3 only). Queries niri over `$NIRI_SOCKET` with
  a worker thread (EventStream + Workspaces) and dependency-free JSON parser,
  filters workspaces to the bar output recovered from the bar window CSS
  class, and renders up to four `GtkButton` numbers plus one `workspace-dot`
  `•` label per hidden side. Window formula
  `start = clamp(focused_index - 3, 0, count - 4)` gives `1 2 3 4 •` for
  active 1–4, `• 2 3 4 5 •` for 5, `• 3 4 5 6 •` for 6 and
  `• 21 22 23 24` for 24 of 24. Buttons carry `niri-workspace`, `focused`,
  `active`, `urgent`, `empty`, `current_output` classes; click sends
  `FocusWorkspace {reference:{Id}}`; `wbcffi_doaction` maps
  `scroll-up`/`scroll-down` to `FocusWorkspaceUp`/`FocusWorkspaceDown`.
- `scripts/personalization_style.py`: unified layout uses
  `cffi/workspaces#mac` with absolute cache `module_path` and scroll
  `actions`; unified CSS gives `#workspaces button` `min-width: 30px`,
  `min-height: 30px`, `padding: 0`, tabular figures and styles
  `#workspaces .workspace-dot`; separated Ash layout/style stay
  byte-identical.
- `scripts/waybar-workspaces`: cache builder into
  `$XDG_CACHE_HOME/waybar-workspaces/waybar-workspaces.so`; `install.sh`
  modules stage builds it and `personalization_lib.py` ensures it before
  unified theme/palette/font applies; `scripts/check` syntax-checks it.
- Verified isolated transaction harness: Ash byte-identical, cached build
  idempotency, Mac layout/CSS/validation, corrupt layout rejection, rollback
  byte-identical, Ash switch restore. C fake-Niri harness verified
  pagination 1/4/5/6/7/23/24, ≤4 workspaces (no dots), urgent/empty classes,
  click/scroll IPC requests, output filtering with two outputs and worker
  event refresh. Live Mac apply and screenshots for active 1/5/24 of 24
  showed the expected carousel states, 30×30 px active pill and dots; state
  restored to workspace 1; static checks passed. Updated README and `.ai/`
  memory (`CONTEXT`, `ARCHITECTURE`, `DECISIONS`, `KNOWN_ISSUES`,
  `MAC_THEME_PLAN`, `ROADMAP`, `SESSION_LOG`).

**Unfinished / notes:**
- Active live state remains Mac (not reset to Ash); generated config diffs
  in the working tree are live Mac state and are not committed.
- Cache-cleared Waybar start needs re-running `scripts/waybar-workspaces` or
  re-applying the theme (documented in KNOWN_ISSUES).
- Live click/scroll buttons were exercised through the fake-Niri C harness;
  visual live checks used niri focus changes on the single `Virtual-1`
  output and screenshots via Quickshell.

**Next:** wait for explicit evaluation of the P1-5 follow-up, then advance to
P1-6 per `.ai/ROADMAP.md`.

## 2026-12-26 — Mac P1-5: numbered workspaces

**Goal:** replace the unified Mac bar's dot-glyph workspaces with balanced
numbers matching the Mac bar geometry and active pill, keep Ash's separated
dot glyphs byte-identical, preserve transactional validation/rollback and the
active Mac state; stop for evaluation before P1-6.

**Done:**
- `scripts/personalization_style.py`: `WAYBAR_LAYOUT_UNIFIED` now lists
  `niri/workspaces#mac` and configures that module instance with
  `"format": "{index}"`; `WAYBAR_LAYOUT_SEPARATED` is unchanged and static
  `config.jsonc` keeps the original dot-glyph `niri/workspaces` config for
  Ash. Unified CSS adds workspace button rules `min-width: 0`,
  `min-height: 30px`, `padding: 0 10px` and
  `font-feature-settings: "tnum"` (Inter's proportional digits become equal
  width; zero min-width avoids GTK left-aligning digits in an oversized
  content box).
- Live `theme mac` apply regenerated `layout.jsonc`/`style.css`; live
  screenshots with workspace 1 active and workspace 2 active confirmed
  equal 30×30 px rounded buttons, centered digits and the unchanged 30 px
  accent active pill height.
- Isolated working-tree tests confirmed Ash defaults are byte-identical,
  unified layout/CSS carry the numbered instance rules, but keep separated
  layout unchanged, corrupt layout validation is rejected and rollback
  restores bytes, and switching style back restores the separated layout.
- Live Mac↔Ash reset confirmed Ash's dot glyphs render unchanged and
  applying Mac restores numbered workspaces with active state back on Mac;
  statics `py_compile`, `personalization validate`, `palette-check`,
  `scripts/check`, `git diff --check` passed. Updated README and `.ai/`
  memory (`CONTEXT`, `ARCHITECTURE`, `DECISIONS`, `KNOWN_ISSUES`,
  `MAC_THEME_PLAN`, `ROADMAP`, `SESSION_LOG`).

**Unfinished / notes:**
- Active live state remains Mac (not reset to Ash); generated config diffs
  in the working tree are the user's live Mac state and are not committed.
- Live visual checks remain limited to the single `Virtual-1` VM output.
- Awaiting explicit evaluation of P1-5; do not start P1-6 yet.

**Next:** wait for evaluation, then advance to P1-6 per `.ai/ROADMAP.md`.

## 2026-12-26 — Mac P1-4 follow-up: balance Fuzzel glass and palette

**Goal:** fix live evaluation feedback that P1-4's transparent Fuzzel looked
oversaturated/high-contrast on wallpaper and that the search prompt and
selected app were sometimes invisible; keep changes Fuzzel-focused and
preserve the active Mac state, transactional validation and Ash bytes; stop
for evaluation before P1-5.

**Done:**
- Captured wallpaper/Alacritty screenshot matrices across background veil
  alpha, launcher blur saturation, prompt color and selection color; picked
  a 45% graphite veil, launcher blur `saturation 0.65`, white prompt, cyan
  matches and neutral border selection. Background crop saturation dropped
  from ~77 (old alpha 0, default saturation) to ~21 while live blurred
  Alacritty/wallpaper stayed visible.
- `scripts/personalization_style.py`: in `fuzzel_transparent` mode background
  alpha is 0.45 (`background=1c1c1e73`), selection uses palette `border` at
  90% (`selection=48484ae6`), prompt uses `fg` (`ffffffff`), match uses
  palette `match` (`64d2ffff`); border stays `48484ad9`. Non-transparent
  mode keeps `surface_opacity`, `selection_tint` blend and accent roles
  byte-identically for Ash. Niri launcher layer rule adds `saturation 0.65`
  inside its `background-effect { blur true; xray false }` block.
- `scripts/palette-check`: reads `fuzzelTransparent` from `Theme.qml` and
  validates the active mode's prompt/match/selection roles; style validation
  rejects stale transparent-mode colors and alphas.
- Re-applied `theme mac` live (active state preserved), verified generated
  Fuzzel/niri configs, `fuzzel --check-config`, `niri validate`, live
  screenshots `/tmp/opencode/fz-fixed-wallpaper-crop.png` and
  `/tmp/opencode/fz-fixed-alacritty-crop.png`; isolated HEAD worktree test
  confirmed Ash defaults are byte-identical, Mac renders the new values,
  corrupt alpha/prompt colors are rejected and rollback restores bytes, and
  switching style back restores normal-mode roles.

**Unfinished / notes:**
- Active live state remains Mac (not reset to Ash); generated config diffs in
  the working tree are the user's live Mac state and are not committed.
- Awaiting explicit evaluation of this P1-4 fix; do not start P1-5 yet.

**Next:** wait for evaluation, then advance to P1-5 per `.ai/ROADMAP.md`.

## 2026-12-25 — Mac P1-4: frosted glass, Fuzzel transparency and radius hierarchy

**Goal:** make Mac surfaces more frosted/translucent with subtle highlights
and a clear outer/inner radius hierarchy, make Fuzzel's background fully
transparent so the live window underneath shows through, keep text,
selection and border readable, and keep Ash byte-identical; verify and stop
for evaluation.

**Done:**
- Added validated style tokens `fuzzel_transparent` (bool, default false, Mac
  true) and `highlight_opacity` (real 0..0.5, default 0, Mac 0.08) to
  `scripts/personalization_style.py`, `Theme.qml`, state payload and
  `PersonalizationService`.
- Mac `[style]`: `window_radius = 18` (larger than card `radius = 12`,
  `radius_small = 7`), `surface_opacity = 0.66`, `window_opacity = 0.72`,
  `terminal_opacity = 0.82`, `overlay_opacity = 0.32`, `bar_opacity = 0.62`,
  `shadow_blur = 32.0`, `shadow_opacity = 0.4`, `shadow_offset = 8.0`.
- Fuzzel transparent mode: background alpha `0.0`; selection alpha
  `min(1.0, max(0.82, surface_opacity + 0.20))`; border `0.85` when blur is
  enabled (else `1.0`). Non-transparent keeps `surface_opacity`, selection
  `min(1.0, surface_opacity + 0.08)` and border `0.72` with blur. Mac renders
  `background=1c1c1e00`, `selection=184f88db`, `border=48484ad9`; validation
  checks both mode alpha sets.
- Subtle highlight helpers `css_highlight`/`css_box_shadow` prepend `inset 0
  1px 0 rgba(255, 255, 255, alpha)` to Waybar/nwg-bar/gtklock/calendar
  shadows; new `ui/GlassHighlight.qml` (1 px top line inset by the radius) is
  used on the Control Center window, `SettingsCard`, `WallpaperPicker`, and
  `ThemePreview` mirrors it for windows/cards. At `highlight_opacity = 0`
  Ash emits `none`/no highlight.
- Niri layer rules: unified Waybar gets a surface rule with `bar_radius` 12,
  shadow and blur instead of popups-only; all layer-rule blur blocks emit
  `background-effect { blur true; xray false }` so blur samples the live
  content below layer surfaces. Window rules keep niri's xray blur path.
- Updated README, PALETTE.md and `.ai/` memory. Verified `py_compile`,
  `./scripts/personalization validate` (`OK: 2 palettes, 2 themes`),
  `./scripts/palette-check`, `./scripts/check`, `niri validate`,
  `fuzzel --check-config`, `git diff --check`, GTK3 CSS parse for
  Waybar/nwg-bar/gtklock/calendar; isolated style transaction/rollback with
  corrupt Fuzzel alpha rejection and byte-identical restore; live Mac apply
  with new tokens in state/`Theme.qml`/payload, screenshots of Control Center
  glass/cards, Fuzzel over Alacritty and over blurred wallpaper (text,
  selection and border readable), and Mac→Ash reset with generated configs
  matching HEAD, Ash Control Center unchanged and no runtime errors. Live
  state restored to Ash with no leftover Control Center or Fuzzel processes.

**Unfinished / notes:**
- Live visual checks remain limited to the single `Virtual-1` VM output and
  Adwaita cursor; QML is outside CI; no packages installed and no `sudo`.
- Awaiting explicit user evaluation of P1-4 before P1-5.

**Next:** wait for evaluation, then advance to P1-5 (Mac numbered and balanced
workspaces) per `.ai/ROADMAP.md`.

## 2026-12-25 — A0-1: fix multiple Control Center windows on theme switch

**Goal:** fix the urgent duplicate-Control-Center bug at the root while
preserving Quickshell hot reload, selected-section state, Ash defaults and
transactional personalization rollback; verify in an isolated harness and live,
then stop for user evaluation.

**Done:**
- Confirmed two independent root causes. Closing a Control Center window via
  the compositor (for example `niri msg action close-window`) left the `qs`
  process alive and hidden; the next theme action rewrote `Theme.qml`, its
  watcher reload resurrected the old hidden `QQuickWindow` through a new
  visible `FloatingWindow` proxy, and both old and newly launched windows
  remained. Separately, concurrent `scripts/control-center` invocations before
  the first window mapped each started their own `qs` process (4 launches
  0.12 s apart -> 4 processes/windows; also seen in historical journal scopes).
- `configs/quickshell/.config/quickshell/control-center/shell.qml`:
  `FloatingWindow.onClosed: Qt.quit()`, so closing through the compositor ends
  the owning process; `Esc` still relies on its existing `Qt.quit()` shortcut.
- `scripts/control-center`: per-user runtime `flock`
  (`${XDG_RUNTIME_DIR:-/tmp}/ash-control-center-$(id -u).lock`) around the
  lookup/launch decision. The flock fd is inherited across `exec qs -c
  control-center` and stays open for the process lifetime; concurrent
  invocations wait/poll for the window and focus it, or launch a new instance
  if the previous one exited. Stale `qs` runtime directories no longer block
  relaunch because `-n` remains unused.
- Verified in the isolated fake-HOME harness and live via Personalization
  `applyTheme`/`reset` actions (Ash -> Mac -> Ash -> Mac -> reset, using a
  temporary IPC trigger removed before commit): exactly one `qs` process and
  window with unchanged PID/window ID, selected section 5 preserved across
  every soft reload, lock held only by `qs`, no errors in QML logs, backend
  state correct, compositor close exits with status 0 and releases the lock,
  immediate relaunch, concurrent cold launches, concurrent launches during
  theme reload, stale runtime after SIGKILL and workspace switch all pass.
  Ash files restored byte-identically; final live state Ash with no Control
  Center window or process.
- Updated `.ai/` memory (`ASHOS_PLAN`, `KNOWN_ISSUES`, `DECISIONS`,
  `ARCHITECTURE`, `CONTEXT`, `ROADMAP`, this log). Ran `./scripts/check`,
  `./scripts/palette-check`, `./scripts/personalization validate`,
  `niri validate`, `git diff --check` and `sh -n scripts/control-center`; all
  pass.

**Unfinished / notes:**
- Temporary live IPC test hook was removed; only `shell.qml` and
  `scripts/control-center` are modified in code. No QML tests were added to CI
  (QML remains outside CI).
- Awaiting explicit user evaluation of A0-1 before advancing.

**Next:** wait for user assessment, fix if requested, then advance to Mac
P1-4 (frosted glass, Fuzzel full transparency and radius hierarchy) per
`.ai/ROADMAP.md`.

## 2026-12-24 — Plan refresh from Obsidian notes

**Goal:** review the user's Obsidian notes for AshOS and Mac, reconcile them
with existing plans, update the plans and choose the execution order; do not
start implementation yet.

**Done:**
- Read all four notes in the AshOS project folder: the original Mac fix note
  (already mapped to the Mac plan), the Ash theme palette/identity reference,
  the additional Mac note (7 items) and the AshOS request/urgent bug note.
- Created `.ai/ASHOS_PLAN.md` with requirements, priorities, dependencies,
  constraints, progress checklist and work log for A0-1 (duplicate Control
  Center windows), A1-1 (Waybar keyboard layout), A1-2 (theme-aware
  wallpaper menu on `Mod+W` with per-theme catalogs/pins), A1-3 (live
  wallpapers), A1-4 (scissors screenshot tool on `Mod+Shift+S`), A2-1 (Ash
  animations), A2-2 (Chibi Lain companion) and A2-3 (cleanup/low-end
  optimization).
- Extended `.ai/MAC_THEME_PLAN.md` with the additional Mac items: Fuzzel full
  transparency folded into P1-4; new P1-5 numbered workspaces, P1-6 power
  button/menu, P1-7 notification polish, P1-8 calendar alignment/theme;
  P2-3 gear quick-settings popover, P2-4 macOS-style volume control; P2-2
  identity ordered before P2-1 Control Center refinement; P3-4 narrowed to
  remaining popovers.
- Updated `.ai/ROADMAP.md` with the cross-plan active order (A0-1 first, then
  Mac P1-4..P1-8, AshOS A1-1..A1-4, P2 refinements/animations/cleanup, then
  P3 experiments), `.ai/KNOWN_ISSUES.md` with the urgent duplicate-window bug
  and Mac shell polish gaps, `.ai/CONTEXT.md` plan pointers, and
  `.ai/DECISIONS.md` with the ordering rationale.
- Noted constraints/dependencies: `Mod+W` currently toggles tabbed columns;
  live wallpapers and screenshot capture/clipboard need a feasibility spike
  and no package installs without permission; Chibi Lain needs an
  original/licensed asset; Ash Theme's palette and sharp minimalism stay the
  identity reference; deliberate Ash baseline changes must update checks/docs.
- No code changes in this step. The working tree had the Mac theme active
  from the live session, so generated config diffs were left untouched and
  only `.ai/` plan files are committed.

**Unfinished / notes:**
- Awaiting user evaluation of the updated plan/order before implementation;
  no task started yet.

**Next:** start A0-1 (fix multiple Control Center windows on theme switch),
then proceed through the active order in `.ai/ROADMAP.md`, one point at a
time with verification and user evaluation.

## 2026-12-24 — Mac theme P1-3: official Apple dark-mode palette

**Goal:** replace the Mac theme's hand-tuned palette with Apple's dark-mode
system palette, verify contrast automatically and document the mapping; stop
after verification and await evaluation.

**Done:**
- Replaced Mac palette values in `palettes/mac.toml` with Apple dark-mode
  system colors: `systemGray6`/`systemGray5`/`systemGray4` for `bg`,
  `bg-card` and `bg-raised`, `systemGray3` border, `systemGray` for
  `fg-subtle`, `label` for `fg`, `systemBlue` accent, `systemCyan` match,
  `systemYellow` warning, `systemRed` error and `systemBackground` for
  `bg-gradient`. Documented derivations: `bg-alt` 50/50 `systemGray6`/
  `systemGray5`; `fg-muted` `secondaryLabel` flattened over `bg-raised`;
  `accent-dim` `systemBlue` 25% toward `bg`; ANSI normal system colors and
  bright variants 25% toward white (with `black` mapped to `systemGray2`,
  `white` to `label`, and `cyan` using `systemTeal` with a 25% white bright
  variant so it does not collide with `match`).
- Added WCAG relative-luminance contrast helpers and `CONTRAST_RULES` in
  `scripts/personalization_palette.py`; `personalization validate` checks
  every built-in preset and active palette, and `scripts/palette-check`
  checks the active palette so transactional applies reject low-contrast
  palettes and roll back. Rules: `fg` 7:1, `fg-muted` 4.5:1,
  `fg-subtle`/`accent`/`warning`/`error` 3:1 on `bg`, `bg-alt`, `bg-card`,
  `bg-raised`; `accent` additionally 4.5:1 on `bg`.
- Updated `PALETTE.md` with contrast thresholds and Apple palette
  provenance/derivations, the Mac theme description, README, and `.ai/`
  memory (`CONTEXT`, `ARCHITECTURE`, `DECISIONS`, `MAC_THEME_PLAN`,
  `ROADMAP`, this log). Updated the stale `CONTEXT` Fuzzel selection color
  to the new `#184f88e5`.
- Verified Mac contrast minima: `fg` 11.35:1 on `bg-raised`, `fg-muted`
  4.58:1 on `bg-raised`, `fg-subtle` 3.48:1 on `bg-raised`, `accent`
  4.66:1 on `bg` (3.11:1 on `bg-raised`), `warning` 8.04:1, `error`
  3.33:1; Fuzzel selection at `selection_tint = 0.45` is `#184f88` with
  `fg` 8.36:1 and `match` 4.86:1. Ash still passes all rules.
- Verified live Mac application, screenshot, Control Center/Fuzzel startup,
  `./scripts/check`, `./scripts/palette-check`, `./scripts/personalization
  validate`, `py_compile`, `niri validate`, `git diff --check`, an isolated
  contrast rejection test and Mac-to-Ash byte-identical baseline restore.

**Unfinished / notes:**
- Awaiting user evaluation of P1-3 before P1-4. Contrast checks use opaque
  tokens; translucent Mac surfaces still composite over the wallpaper, and
  the Fuzzel selection is a derived blend checked against `fg`/`match`.
  QML remains outside CI.

**Next:** wait for explicit user yes/no evaluation of P1-3, fix if asked,
then advance to P1-4 (frosted glass and radius hierarchy).

## 2026-12-23 — Mac theme P1-2 follow-up: bar margins and module spacing

**Goal:** address the P1-2 feedback: make the Mac top bar's distance from
the top/left/right screen edges match the niri window gaps, and tighten the
empty spacing between modules inside the unified panel; stop after
verification and await evaluation.

**Done:**
- Added validated style token `bar_margin` (`barMargin`, int 0..48, default
  0) after `bar_padding`, synced by `PersonalizationService`; Mac sets
  `bar_margin = 16` to match niri's default 16 px window gaps.
- `waybar_layout_body` emits `"margin": "16 16 0 16"` at the start of the
  generated layout when `bar_margin` is non-zero, leaving Ash's separated
  layout without a margin key. Live Waybar/gtk-layer-shell confirms the
  layer margin is part of the exclusive zone: the bar spans a 16 px inset
  on top/left/right and windows keep a 16 px gap below it.
- Unified CSS now sets module horizontal padding to half `bar_padding`
  (Mac 4 px) instead of the inherited 10 px, reducing right-cluster spacing
  from about 32 px to 16 px and keeping the panel edge inset proportional.
- Updated README, `.ai/CONTEXT.md`, `.ai/ARCHITECTURE.md`,
  `.ai/DECISIONS.md`, `.ai/MAC_THEME_PLAN.md`, `.ai/ROADMAP.md` and this
  log.
- Verified: live Mac screenshot with uniform 16 px outer gaps aligned to
  window edges; `./scripts/check`, `./scripts/palette-check`,
  `./scripts/personalization validate`, `py_compile`, `niri validate`,
  `git diff --check`; isolated schema/layout/QML tests, transactional
  rollback, GTK CSS parsing, Mac-to-Ash byte-identical baseline restore.

**Unfinished / notes:**
- Awaiting user evaluation; wide empty areas between the left, centre and
  right zones remain inherent to the agreed full-width unified bar with a
  centred clock. QML is still not checked in CI.

**Next:** wait for explicit user yes/no evaluation of this P1-2 follow-up,
fix if asked, then advance to P1-3 (official macOS palette).

## 2026-12-23 — Mac theme P1-2: Unified Mac top bar

**Goal:** replace Mac's separated bar modules with one thicker, slightly
rounded translucent panel without per-module frames, workspaces left, clock
centre and tray/sound/network/Control Center right, while keeping Ash's
separated baseline byte-identical; stop after verification and await user
evaluation.

**Done:**
- Mac now opts into the P1-1 tokens: `bar_style = "unified"`, `bar_radius =
  12`, `bar_opacity = 0.76`, `bar_padding = 8`, `module_spacing = 8` and
  `module_background = false`.
- `configs/waybar/.config/waybar/config.jsonc` includes the generated
  `layout.jsonc`; `personalization_style.py` writes that file in the shared
  style transaction and validates it against the active `bar_style`.
  `separated` keeps Ash's original modules; `unified` uses workspaces left,
  clock centre and tray, group/volume, network and Control Center right.
- Added the `custom/control-center` module (`scripts/control-center` on
  click) and included it in the shared module selector. Unified CSS paints
  `window#waybar`, applies `bar_padding` to `window#waybar > box` (padding on
  the window did not grow the layer surface), resets module vertical margins,
  applies `module_spacing` and zeroes the edge modules' left margins, then
  makes module backgrounds, borders and shadows transparent.
- Updated README, `.ai/CONTEXT.md`, `.ai/ARCHITECTURE.md`, `.ai/DECISIONS.md`,
  `.ai/MAC_THEME_PLAN.md`, `.ai/ROADMAP.md` and this log; added `layout.jsonc`
  to `scripts/check`.

**Unfinished / notes:**
- Awaiting user evaluation of P1-2 before P1-3. QML is still not checked in
  CI. Existing machines need `stow --restow waybar` once for the new
  `layout.jsonc` symlink (or rerun `install.sh`).
- Verified: `./scripts/check`, `./scripts/palette-check`,
  `./scripts/personalization validate`, `py_compile`, `niri validate`,
  `git diff --check`; isolated schema/layout/validation tests, Mac→Ash
  byte-identical style-file round trip and transactional rollback restoring
  `layout.jsonc`; GTK 3 CSS parsing of Mac and Ash Waybar styles with zero
  errors; live Waybar reload/screenshots for both Mac unified and Ash
  separated bars.

**Next:** wait for explicit user yes/no evaluation of P1-2, fix if asked,
then advance to P1-3 (official macOS palette).

## 2026-12-23 — Mac theme P1-1: Waybar token foundation

**Goal:** add and validate explicit Waybar composition tokens
(`bar_style`, `bar_radius`, `bar_opacity`, `bar_padding`, `module_spacing`,
`module_background`) so Ash's defaults reproduce the current separated bar and
P1-2 can opt Mac into a unified panel; stop after verification and await user
evaluation.

**Done:**
- Added the six tokens to `STYLE_SPEC` with defaults `separated`, 0, 1.0, 0,
  8 and true; string enum support in style validation, QML serialization
  (`property string barStyle: "separated"`), `Theme.qml` parsing, payload and
  `PersonalizationService` live-style sync.
- `waybar_style_body` now keeps the existing separated module CSS unchanged
  at defaults; unified mode emits a `window#waybar` panel from `bar_radius`,
  `bar_opacity`, `bar_padding` and theme border/shadow tokens, while
  `module_spacing` overrides module `margin-left` and `module_background =
  false` removes per-module background, border color and shadow.
- Updated README, `.ai/CONTEXT.md`, `.ai/ARCHITECTURE.md`, `.ai/DECISIONS.md`,
  `.ai/MAC_THEME_PLAN.md`, `.ai/ROADMAP.md` and this log. Mac did not opt into
  unified mode yet; that remains P1-2.
- Verified: `./scripts/check`, `./scripts/palette-check`,
  `./scripts/personalization validate`, `py_compile`, `git diff --check`;
  schema/enum/bounds/QML round-trip tests; Mac's existing Waybar CSS body is
  byte-identical and Ash's remains empty; a temporary unified probe theme
  applied, validated and rendered all six tokens into Waybar CSS, then
  `theme ash` restored the baseline byte-identically.

**Unfinished / notes:**
- User evaluation of P1-1 remains before P1-2. QML is still not checked in
  CI.

**Next:** wait for explicit user yes/no evaluation of P1-1, fix if asked,
then advance to P1-2 (unified Mac top bar).

## 2026-12-23 — Mac theme P0-3: Niri overview focus ring

**Goal:** reproduce the overview (`Mod+Tab`) focus-ring bug where the blue
border lags and appears only on the bottom and right edges, isolate the
interaction with radius/clip/blur/focus-ring, and fix it or document an
upstream limitation; then await explicit user evaluation before P1-1.

**Done:**
- Reproduced live with niri 26.04: the focused window's overview ring had
  exact accent pixels only on the right vertical and bottom horizontal edges;
  top and left were absent after settling.
- Isolated variants by loading temporary niri configs live
  (`/tmp/opencode/niri-*.kdl`): `geometry-corner-radius 0`, removing
  `clip-to-geometry true`, emulating no clip/radius, blur off, shadow off and
  removing the whole window rule all still produced the partial ring.
  `focus-ring width 2` and `3` restored all four edges. niri 26.04 has no
  separate overview focus-ring width setting; its overview config only covers
  zoom, backdrop, workspace shadow and previews.
- Cause: overview scales windows by about 0.5, so a 1 px ring becomes a
  sub-pixel stroke and loses its top/left edges. `niri_focus_ring_body` now
  emits `width 2` when `border_width == 1`; width 0 stays 0 and widths 2–4 are
  unchanged. Mac (`border_width = 1`) now renders a 2 px ring in normal and
  overview views; Ash already used 2 px.
- Updated README, `.ai/CONTEXT.md`, `.ai/ARCHITECTURE.md`,
  `.ai/DECISIONS.md`, `.ai/KNOWN_ISSUES.md`, `.ai/MAC_THEME_PLAN.md` and this
  log.
- Verified: `./scripts/check`, `./scripts/palette-check`,
  `./scripts/personalization validate`, `py_compile`, `git diff --check`;
  validation rejects the stale 1 px Mac block before re-render; live niri
  config reload and screenshots show all four ring edges in the overview and
  a 2 px border in normal view; Ash round trip matches the tracked baseline
  byte-identically.

**Unfinished / notes:**
- User visual evaluation of the 2 px Mac focus ring remains; P0-3 approval
  still required before P1-1. QML is still not checked in CI.

**Next:** wait for explicit user yes/no evaluation of P0-3, fix if asked,
then advance to P1-1 (Waybar token foundation).

## 2026-12-23 — Mac theme P0-2 follow-up: rounded Fuzzel selection

**Goal:** round the Fuzzel selected-row corners in the Mac theme (user
follow-up to P0-2); stop after verification and await evaluation.

**Done:**
- Root cause: `selection-radius` was emitted inside Fuzzel's `[main]` block,
  where Fuzzel 1.15 rejects it; the tracked config failed
  `fuzzel --check-config` and the selection stayed square.
- Moved `selection-radius` into `fuzzel_border_body` so the
  `theme-style:border` block renders `width`, `radius` and
  `selection-radius=<radius_small>` (Mac 7, Ash 0); removed the obsolete
  `theme-style:main` block and helper from `personalization_style.py` and
  the tracked Fuzzel config.
- Updated README, PALETTE.md, `.ai/CONTEXT.md`, `.ai/ARCHITECTURE.md`,
  `.ai/DECISIONS.md`, `.ai/KNOWN_ISSUES.md`, `.ai/MAC_THEME_PLAN.md` and
  this log.
- Verified: `./scripts/check`, `./scripts/palette-check`,
  `./scripts/personalization validate`, `py_compile`, `git diff --check`;
  live `theme ash` round trip matches the updated baseline (with
  `selection-radius=0` under `[border]`) and passes `fuzzel
  --check-config`; live Mac Fuzzel screenshot with the tracked config shows
  the selected row narrowing across the top and bottom 7 rows as expected.

**Unfinished / notes:**
- User evaluation of the rounded selection remains; P0-2 evaluation still
  pending. QML is still not checked in CI.

**Next:** wait for explicit user yes/no evaluation of this follow-up (and
P0-2), then advance to P0-3 (Niri overview focus ring) if approved.

## 2026-12-23 — Mac theme P0-2: Fuzzel selection contrast

**Goal:** make the Fuzzel selected row clearly visible with pointer hover and
keyboard selection in the Mac theme while keeping selection text readable and
Ash output unchanged, then wait for explicit user evaluation before P0-3.

**Done:**
- Added validated style token `selection_tint` (`selectionTint` in
  `Theme.qml`, real 0..0.5, default 0, Mac 0.45) and carried it through the
  style schema, `Theme.qml`, state payload and `PersonalizationService`
  live-style sync.
- Added `blend_hex` in `personalization_palette.py`; `apply_style` now writes
  Fuzzel's `selection` RGB as a sRGB blend of palette `bg-alt` toward
  `accent` using `selection_tint`, while keeping the existing
  opacity-derived selection alpha. At tint 0 the derived color equals
  `bg-alt`, so Ash stays byte-identical (`2a1d33ff`); Mac renders
  `selection=455f87e5` (about 2.6:1 against `bg`, `fg` ~5.9:1, selection
  `match` ~3.5:1).
- `scripts/palette-check` reads `selectionTint` from `Theme.qml` and checks
  the derived Fuzzel color instead of requiring plain `bg-alt`; style
  validation rejects stale selection RGB or alpha. Palette applies re-render
  style so the tint survives palette switches.
- Updated README, PALETTE.md usage text, `.ai/CONTEXT.md`,
  `.ai/ARCHITECTURE.md`, `.ai/DECISIONS.md`, `.ai/MAC_THEME_PLAN.md`,
  `.ai/ROADMAP.md`, `.ai/KNOWN_ISSUES.md` and this log.
- Verified: `./scripts/check`, `./scripts/palette-check`,
  `./scripts/personalization validate`, `py_compile`, `git diff --check`;
  isolated render/validation for Mac (`#455f87`) and Ash (`#2a1d33`),
  rejection of invalid `selection_tint` and stale color/alpha, palette
  changes preserving/re-rendering the tint, forced transactional rollback
  restoring all style files; live `theme mac`, valid preview copy of the
  generated Fuzzel config, and screenshot confirming the bright slate-blue
  selected row with readable text. Mouse hover and keyboard selection share
  Fuzzel's `selection` style.

**Unfinished / notes:**
- User visual evaluation of P0-2 remains.
- Local Fuzzel 1.15 still rejects the pre-existing `selection-radius` option
  placed in `[main]` (both baseline and Mac); the preview copy moved it to
  `[border]` to launch. Not fixed here.
- QML is still not checked in CI.

**Next:** wait for explicit user yes/no evaluation of P0-2, fix if asked,
then advance to P0-3 (Niri overview focus ring).

## 2026-12-22 — Mac theme P0-1b: UI font-size scaling

**Goal:** increase Mac UI typography by about 2 px via a validated style
token across the Control Center and native UI surfaces while keeping Ash
unchanged, then wait for explicit user evaluation before advancing to P0-2.

**Done:**
- Added `font_size_delta` (`fontSizeDelta`, int, default 0, range 0..8) to
  `STYLE_SPEC`/theme validation and rendering into `Theme.qml`; state,
  payload and `PersonalizationService` sync the live value, and theme
  cards receive the normalized style delta. Mac sets `font_size_delta = 2`.
- Wrapped Control Center text `font.pixelSize` expressions with
  `Theme.fontSize(base)`; the page title stays on `Theme.titleSize` and
  `ThemePreview` scales miniature labels by the previewed theme's delta.
  Fixed text containers scale where needed (theme card/description and
  `PushButton`) to avoid clipping.
- `personalization_style.py` updates native UI sizes: Waybar/nwg-bar/
  gtklock CSS in px, Fuzzel/mako/Waybar calendar in pt (0.75 × px), and
  VSCodium `workbench.experimental.fontSize = 13 + delta` (removed at 0).
  Validators check every target alongside style markers/alphas;
  `apply_style` writes VSCodium sizes inside the shared transaction, and
  `apply_theme`/`apply_font` pass the active delta. Palette/font changes
  preserve it.
- Verified: `scripts/check`, `palette-check`, `personalization validate`;
  isolated rendering/validation tests for Fuzzel `size15.5`, mako `12.5`,
  calendar `12.5pt`, gtklock/nwg-bar/Waybar +2 px, VSCodium 15/removal at
  0 and rejected invalid inputs; style-only delta 3/0 applies and
  `apply_font`/palette changes preserve the active delta; transactional
  rollback with forced validation failure; offscreen Quickshell layout
  harness at delta 2 across all Control Center pages and fixed cards (no
  clipped text or card overflow); live Mac↔Ash round trip restores
  tracked generated configs byte-identically (with `fontSizeDelta: 0` and
  helper in `Theme.qml`).

**Unfinished / notes:**
- User visual evaluation of the +2 px layout in the real Control Center
  and VSCodium window remains; restart VSCodium to pick up the new UI size.
- Local Fuzzel 1.15 rejects the pre-existing `selection-radius` option in
  `[main]` (both baseline and Mac); a copy without that line passes
  `--check-config` with `font=Inter:size15.5`. QML still has no CI check.

**Next:** wait for explicit user yes/no evaluation of P0-1b, fix if asked,
then advance to P0-2 (Fuzzel selection contrast).

## 2026-12-21 — Mac theme P0-1a: separate UI and monospace font roles

**Goal:** fix broken Mac terminal typography (proportional Inter in
Alacritty/editor fields) and make VSCodium UI text follow the Mac theme, while
keeping Ash's single-font behavior byte-identical.

**Done:**
- Added optional `mono_font` to theme manifests (defaults to `font`) and
  `mono_font` to state/payload (`monoFont` in JSON); Mac sets
  `mono_font = "JetBrainsMono Nerd Font Mono"` (from installed
  `ttf-jetbrains-mono-nerd`) and keeps `font = "Inter"`. Ash omits it so both
  roles are Departure Mono.
- `personalization_lib.py`: `fontconfig_text(ui, mono)` emits the original
  single-role prepend rule when roles match, or two prepend+strong rules when
  they differ (Mono/monospace patterns get mono; `qual="all"
  compare="not_contains" Mono` patterns get UI, so `Fira Code, monospace`
  routes to the mono family and explicit `Inter, monospace` stays Inter).
  `write_font_files(ui, mono, tx)` writes UI family to Theme.qml, Waybar/
  nwg-bar/gtklock CSS, Fuzzel, mako and the calendar C; Alacritty uses mono.
  `update_vscodium_settings` maps editor/chat/terminal/debug/notebook to the
  mono family and markdown/scm to UI, sets `workbench.experimental.fontFamily`
  to UI only when roles differ, and preserves JSON formatting. The old
  regex string substitution was replaced with parsed JSON rewriting.
- `sync_state` reads the UI family from `Theme.qml` and the mono family from
  Alacritty so state/payload follow applied configs. `apply_theme` requires
  and records both; `apply_font` applies the selected family to both roles.
  Theme active detection compares both roles.
- Updated README font/theme docs, `.ai/MAC_THEME_PLAN.md` (P0-1 split into
  P0-1a done and P0-1b UI size scaling next), CONTEXT, ARCHITECTURE,
  DECISIONS, KNOWN_ISSUES, ROADMAP.
- Verified: `./scripts/check`, `./scripts/palette-check`,
  `./scripts/personalization validate`, `git diff --check`; isolated
  Fontconfig `fc-match` matrix; VSCodium settings output; empty `mono_font`
  rejection and omitted fallback; live `theme mac` apply and `reset` round
  trip restored HEAD baseline byte-for-byte (including `fonts.conf` and
  VSCodium settings); manual `font Inter` collapse; invalid font rejected
  without file changes. No packages installed, no sudo, gtklock not run.

**Unfinished:**
- P0-1b: scale UI font sizes up (about +2 px) for the Mac theme; not started.
- VSCodium UI font change verified in generated settings and bundled 1.143
  source, not in a live editor window (restart/reload required).

**Next step:**
- Wait for user evaluation of P0-1a; if approved, implement P0-1b UI font
  size scaling as the next micro-point.

## 2026-12-21 — Fix theme/reset wallpaper and make the Mac wallpaper default

**Goal:** make Mac/Ash/reset from the Control Center reliably show the target
wallpaper without manual reselection, use the downloaded macOS-style
wallpaper as the default Mac theme wallpaper, and preserve Ash defaults and
existing QML/services architecture.

**Done:**
- Root cause: actions rewrote `Theme.qml` early in the backend transaction,
  so Quickshell's file watcher reloaded the shell mid-action; the old QML
  `Process` destructor killed the Python backend before it restarted
  `swaybg` and helpers. `PersonalizationService` now pauses
  `Quickshell.watchFiles` for actions that rewrite `Theme.qml` (`theme`,
  `palette`, `font`, `reset`), applies the returned state to live `Theme`
  properties, restores watching on exit or `FailedToStart` via
  `onRunningChanged`, and schedules a single `Quickshell.reload(false)` after
  successful completion; non-theme actions keep hot reload enabled.
- Moved `/home/ashley/Downloads/mac_os_wallpaper.jpeg` into
  `assets/Pictures/Wallpapers/mac-wallpaper.jpeg` and pointed
  `themes/mac/theme.toml` at it; kept `mac-graphite.png` as an alternative.
  Updated README, architecture/context/decisions/known issues/roadmap and
  third-party artwork wording.
- Verified live through the QML IPC path with the final wallpaper:
  Ash↔Mac and reset launched the target `swaybg` and restarted Waybar/mako,
  invalid theme showed an error and left Ash state intact, CLI round trips
  stayed byte-identical, and Control Center rendered cleanly. Removed the
  temporary debug IPC; final live state reset to clean Ash.

**Unfinished / limitations:**
- QML not checked in CI; `extra/quickshell` Qt 6.12.0-vs-6.12.1 warning
  remains; Bluetooth/Wi-Fi/multi-monitor/cursor limitations from 2026-12-20
  still apply.

**Next step:**
- Run final checks, commit on a topic branch, merge `--ff-only` into `main`,
  push, verify GitHub Actions CI green and delete the topic branch.

## 2026-12-20 — Built-in Mac theme and reusable style system

**Goal:** add a second built-in “Mac Theme” with graphite/white palette, soft
accent, dark layered translucent surfaces, frosted blur, rounded
windows/panels/buttons, diffuse shadows, thin low-contrast borders, Inter
typography in multiple weights, compact pill controls and monochrome icons,
while rebuilding styles through reusable tokens that keep Ash's square,
opaque, Departure Mono identity unchanged.

**Done:**
- Added `palettes/mac.toml` (neutral graphite surfaces, pearl text, soft blue
  accent, ANSI slots) and `themes/mac/theme.toml` (`[style]` tokens plus
  palette `mac`, font `Inter`, `mac-graphite.png`, Adwaita 24 px, fill).
- Added `scripts/personalization_style.py`: validates 31 style tokens,
  renders `BEGIN/END theme-style` marker blocks into niri, Alacritty, Fuzzel,
  mako, Waybar/nwg-bar/gtklock CSS, Waybar calendar C and `Theme.qml`, and
  validates generated files. Ash omits `[style]`; defaults equal Ash values
  (square corners, opaque surfaces, no blur/shadow/pill/monochrome) so Ash is
  byte-identical. Overlay default kept at 0.55 to match the original picker
  scrim; Mac sets 0.38. Added derived `Theme.accentText`.
- Wired `personalization_lib.py`/`personalization_palette.py`: palette,
  font and style writes are transactional and validated (`personalization
  validate`, `palette-check`, `fc-list`, style file checks) with byte-for-byte
  rollback. Applying a theme writes palette+font+style; palette applies
  re-render the active style with new palette colors; font applies preserve
  style; palette rewrites preserve alpha digits. `validate_builtin()` checks
  all presets and renders every theme style; `validate` also checks active
  style files; `scripts/check` includes `personalization_style.py` in AST
  checks.
- Bundled Inter 4.1 static `Regular`/`Medium`/`SemiBold`/`Bold` TTFs under
  `assets/.local/share/fonts/` with OFL license in
  `assets/.local/share/licenses/Inter/LICENSE.txt` (no new packages); added
  original `mac-graphite.png`. Font picker now lists installed monospace
  families plus bundled Inter (and the active font); font/theme applies
  restart running Waybar and mako (palette applies reload via `SIGUSR2` /
  `makoctl reload`), updating them immediately.
- QML: `Theme.qml` exposes 31 writable style tokens and derived
  surfaces/colors; `shell.qml` uses transparent `FloatingWindow` with rounded
  backdrop, rounded blur region, conditional mask and thin border overlay;
  `Sidebar` uses matching per-corner radii and surfaces; `ThemePreview`
  renders per-theme style; all pages/cards/buttons/toggles/sliders/rows/
  headings/modals (including `WallpaperPicker` with overlay scrim,
  `RectangularShadow`, rounded panel and entries) honor tokens. Ash defaults
  preserve the original square opaque layout.
- Updated README, PALETTE.md, `.ai/ARCHITECTURE.md`, `.ai/CONTEXT.md`,
  `.ai/DECISIONS.md`, `.ai/ROADMAP.md`, `.ai/KNOWN_ISSUES.md` and this log.
- Verified: isolated temp repo Mac→Ash round trip diffed byte-identical
  against pristine baseline; `scripts/personalization validate`,
  `scripts/palette-check`, `niri validate -c`, GTK CSS parse via GtkCssProvider
  (Waybar/nwg-bar/gtklock/calendar CSS), calendar C compile, waybar/gtklock
  module builds, `qmllint` no errors, `./scripts/check` pass. Live: `stow
  --restow assets`, `fc-cache -f`, `fc-list` showed four Inter faces; applied
  Mac live and captured screenshots confirming rounded/translucent Control
  Center, sidebar, theme previews, Personalization cards, pill controls and
  wallpaper picker (via temporary preview harness copies; no repo changes).
  Switched palette Ash↔Mac (Waybar/mako PIDs unchanged, style preserved);
  switched font Departure Mono↔Inter (Waybar/mako PIDs restarted, style/palette
  preserved); niri validate passed after each. Reset to Ash restored all
  tracked files byte-identically to baseline, restarted Waybar/mako/swaybg and
  screenshot confirmed original Ash square opaque look with square Waybar
  modules. QML log showed clean reloads and no runtime errors.

**Unfinished / limitations:**
- Wi-Fi untestable (no adapter in VM), multi-monitor dragging only mock-tested,
  Bluetooth blocked without `bluez`/`bluez-utils`, cursor switching tested
  only with Adwaita, no `grim`/`slurp` (screenshots via Quickshell
  `ScreencopyView` harness).
- Other open apps need restart to pick up new Fontconfig colors/fonts; the
  `extra/quickshell` Qt 6.12.0-vs-6.12.1 startup warning remains.
- QML is not checked in CI (no Quickshell in Arch container).

**Next step:**
- Run final `./scripts/check`, `palette-check`, `personalization validate`,
  `niri validate -c` and `git diff --check`, commit on `feat/mac-theme`, merge
  `--ff-only` into `main`, push, confirm GitHub Actions CI green, delete topic
  branch.

## 2026-12-18 — Control Center stays on Personalization after changes

**Goal:** stop Control Center from jumping to System after changing anything
in Personalization.

**Done:**
- Cause: palette, font and theme applies rewrite `Theme.qml`; Quickshell's
  file watcher reloads the whole configuration tree, and the new
  `ControlCenterContent` started with `currentIndex: 0` (System).
- `ControlCenterContent.qml`: added a `PersistentProperties` object
  (`reloadableId: "controlCenterNavigation"`) with `currentIndex` and exposed
  it as a property alias, so the section survives in-place reloads while a
  fresh process still starts on System.
- Updated README and `.ai/` documents (architecture, context, decisions, known
  issues, roadmap).
- Verified in an isolated QML harness: selecting Personalization, applying a
  font that rewrites `Theme.qml` and triggers reload, then logging
  `currentIndex` and Loader loads returns to section 5 instead of 0.
  `./scripts/check` and `git diff --check` pass; real Control Center window
  checked after reload.

**Unfinished:**
- None for this fix; page scroll position still resets on reload, which was
  not part of the reported bug.

**Next step:**
- Merge the fix, push, confirm CI green, then continue with the roadmap.

## 2026-12-18 — Waybar/mako font refresh fix

**Goal:** make the selected font take effect in Waybar (and the other
long-running Pango helpers) immediately after switching in Personalization.

**Done:**
- Reproduced the bug live: after `personalization font "JetBrainsMonoNL
  Nerd Font"`, Waybar's CSS and `fonts.conf` contained the new family but the
  running bar still rendered Departure Mono; killing/respawning Waybar showed
  JetBrains Mono, and mako notifications had the same stale font.
- Cause: Waybar (Pango/GTK) and mako load Fontconfig configuration once at
  process start. `SIGUSR2`/`makoctl reload` reload their CSS/config but not
  `fonts.conf`, whose old strong `prepend` rule kept winning.
- `scripts/personalization_lib.py`: `reload_desktop(refresh_fonts=True)` now
  restarts a running Waybar and mako (`pkill -TERM`, wait for exit, start via
  `niri msg action spawn -- <name>` with detached `Popen` fallback); palette
  applies still use `SIGUSR2`, `makoctl reload` and niri reload. Reset goes
  through the same theme path. Helpers that were not running are left alone.
- Updated the Personalization page help text, README, `.ai/ARCHITECTURE.md`,
  `.ai/CONTEXT.md`, `.ai/DECISIONS.md`, `.ai/KNOWN_ISSUES.md` and
  `.ai/ROADMAP.md`.
- Verified live: Departure Mono ↔ JetBrainsMonoNL Nerd Font switches restart
  Waybar and mako, change their PIDs, and the bar screenshot and a
  `notify-send` notification show the new font both ways; palette/reset path
  checked. `./scripts/check`, `niri validate`, `./scripts/palette-check`,
  `./scripts/personalization validate` and `git diff --check` pass.

**Unfinished:**
- Other open applications (Alacritty, VSCodium, etc.) still need their own
  restart to pick up a new Fontconfig rule, as documented.

**Next step:**
- Merge the fix, push, confirm CI green, then continue with the remaining
  roadmap items.

## 2026-12-17 — Control Center: Personalization page

**Goal:** add a working *Personalization* section for themes, shared palettes,
fonts, wallpapers with import/fit, cursors with previews and sizes, and reset
to Ash without bypassing the UI → service → backend boundary.

**Done:**
- `scripts/personalization` Python standard-library CLI with
  `personalization_lib.py` (state, discovery, apply, import, reset,
  `wallpaper-start`), `personalization_palette.py` (transactional palette and
  font rewrites, `PALETTE.md` sync) and `personalization_cursor.py` (Xcursor
  parser and PNG preview renderer). State is stored in
  `~/.config/ash/personalization.json`; user presets live in
  `~/.config/ash/{palettes,themes}/`, imported wallpapers in
  `~/.local/share/ash/wallpapers/`, cursor previews in
  `~/.cache/ash/cursors/`.
- Built-in presets: `palettes/ash.toml`, `themes/ash/theme.toml`; added
  `name`/`description` to `palette.toml`. Theme manifests set `name`,
  `description`, `palette`, `font`, `wallpaper`, `cursor`, `cursor_size` and
  optional `fit`.
- Palette and font applies rewrite all tracked configs (`palette.toml`,
  `PALETTE.md`, Alacritty, Fontconfig, Fuzzel, gtklock, mako, nwg-bar,
  Waybar, calendar, `Theme.qml`, VSCodium theme/settings) in a transaction;
  `scripts/palette-check`/`fc-list` validation failure rolls every file back.
  Cursor theme/size are written to `~/.config/ash/cursor.kdl` and loaded by
  niri through an optional include. Wallpaper startup and changes run
  `scripts/personalization wallpaper-start` / `swaybg`; post-apply reloads
  signal Waybar, mako, niri and GTK cursor settings.
- `PersonalizationService.qml` singleton and `PersonalizationPage.qml` with
  theme preview cards, palette swatches/names, monospace font list, wallpaper
  thumbnails and in-window `FolderListModel` import picker, five fit modes,
  cursor preview cards and sizes, reset to Ash, live `Theme.qml` updates and
  hot reload. UI pages only call service methods.
- Updated `configs/fontconfig/.config/fontconfig/fonts.conf` to keep the
  global `prepend` + `strong` behavior for the selected family (Departure
  Mono by default), niri cursor include/wallpaper startup, README, `scripts/check`
  (personalization validation, preset TOML, Python AST checks) and `.ai/` docs.
- Tested backend in a temp repo: apply/restore, import/dedupe, rollback and
  validation. Live-tested the page in `/tmp/opencode/cc-personalization` at
  1120×760 and in the real Control Center: theme/palette/font/wallpaper/fit/
  cursor-size/reset actions, picker navigation/selection/import, live theme
  updates and hot reload. Cleaned test fixtures and restored Ash defaults;
  `./scripts/check`, `niri validate`, `palette-check`,
  `personalization validate` and `git diff --check` pass.

**Unfinished / limitations:**
- Cursor switching was tested only with Adwaita (the VM has one cursor theme).
- Wi-Fi and multi-monitor display scenarios remain hardware-limited as before.
- QML is still not checked in CI (no Quickshell in the Arch container).
- `extra/quickshell` is built against Qt 6.12.0 while the system is on Qt
  6.12.1; the startup warning remains.

**Next step:**
- Merge this Personalization milestone, then continue with Bluetooth after
  installing BlueZ with permission, or the remaining placeholder pages.

## 2026-12-16 — repository fully translated to English

**Goal:** remove all Russian from `~/dotfiles` outside the OpenCode chat.

**Done:**
- Translated six `.ai` documents: `ARCHITECTURE.md`, `CONTEXT.md`,
  `DECISIONS.md`, `KNOWN_ISSUES.md`, `ROADMAP.md` and `SESSION_LOG.md`.
- Translated `PALETTE.md` and the section headings in `scripts/palette-check`
  together, so the checker still parses the tables.
- Translated comments in the Alacritty, Fontconfig, Fuzzel, gtklock, nwg-bar,
  Waybar and niri configs and in the Waybar calendar, plus the gtklock module
  comment.
- Translated the package profile comments under `packages/` and the
  `palette.toml` comments.
- `grep` finds no Cyrillic in text files and no non-ASCII file names;
  `./scripts/check`, `niri validate` and `git diff --check` pass.

**Remaining:**
- No known Russian text remains in the repository.

**Next step:**
- Continue with Personalization or Bluetooth (after installing BlueZ).

## 2026-12-16 — Control Center: square controls

**Goal:** make the Control Center match the system theme, where windows,
menus and bars have sharp corners.

**Done:**
- Set `Theme.radius` and `Theme.radiusSmall` to 0 and removed every
  hard-coded non-zero radius from toggle switches, radio buttons, volume
  sliders, monitor tiles, network badges, the sidebar and the password
  prompt.
- Kept sizes, colors, spacing and behavior unchanged; only the corner
  geometry changed.
- Verified System, Display, Sound, Network and a placeholder page at
  1120×760.

**Remaining:**
- Multi-monitor dragging and the identify overlay cannot be re-tested on
  this VM because it exposes only `Virtual-1`.

**Next step:**
- Continue with Personalization or Bluetooth (after installing BlueZ).

## 2026-12-16 — Control Center: English-only UI

**Goal:** remove every Russian string from the Control Center and switch all
new project work to English.

**Done:**
- Translated all user-facing text in the sidebar, pages, shared components
  and services, including placeholder pages, network states, error messages,
  uptime units, refresh-rate units and display transform names.
- Replaced Russian section names, button labels, hints and overlay text with
  English equivalents; layout, theme and behavior are unchanged.
- Verified System, Display, Sound, Network and a placeholder page in a
  1120×760 harness, plus the identify overlay on the physical monitor.
- `grep` finds no Cyrillic under `configs/quickshell`.
- From this entry on, UI strings, code comments, commit messages and project
  documentation are written in English.

**Remaining:**
- Older `.ai` entries and unrelated dotfiles configs may still contain
  Russian; the Control Center itself is clean.

**Next step:**
- Continue with Personalization or Bluetooth (after installing BlueZ).

## 2026-12-16 — Control Center: display numbers on physical monitors

**Goal:** bring *Identify* to Windows behavior: large numbers on the monitors
themselves, not just on the diagram.

**Done:**
- `DisplayService` keeps an `identifying` state and resets it after
  2.2 seconds; the page button and the diagram highlight use it.
- New `ui/DisplayIdentifyOverlay.qml` creates a full-screen `PanelWindow`
  with a large number and output name on each physical monitor.
- The overlay does not take focus, ignores layout exceptions and disappears
  with the service flag.
- Tested on the real `Virtual-1`: the number and label rendered in the center
  of the monitor, and the configuration loads without errors.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md` and `KNOWN_ISSUES.md` updated.

**Unfinished / limitations:**
- A simultaneous overlay on several monitors has not been tested on real
  hardware: the VM has one output.

**Next step:**
- Test the overlay on a machine with several monitors, then move on to
  *Personalization* or Bluetooth after installing BlueZ.

## 2026-12-15 — Control Center: interactive screen arrangement

**Goal:** add a Windows-like monitor diagram to the *Display* page: dragging,
selection, numbers, identification and explicit application of positions.

**Done:**
- `DisplayService` now exposes the logical `x`, `y`, `width`, `height` of
  each output and applies positions via `niri msg output <OUTPUT>
  position set <X> <Y>`.
- Positions are applied in a batch: the service keeps a command queue, sends
  them sequentially and re-reads outputs only after the last one. A niri error
  stops the queue, persists after refresh and is shown on the page.
- New `ui/DisplayLayoutCard.qml`: the diagram is always visible on top.
  Monitors are drawn at a shared scale, dragged with the button held and snap
  to the edges of other outputs. *Identify* and *Apply* buttons; the latter is
  enabled only when there are changes.
- Monitor selection by click: accent border on the diagram, hover highlight,
  number and settings of the selected monitor below. Previously all cards were
  output in a row.
- New `ui/PushButton.qml` for regular and primary buttons.
- Tested live: `applyPositions` changes the position of `Virtual-1` (`0,0` →
  `160,120` → `0,0`), the queue does not break scale changes, and a niri error
  remains visible after refresh. The two-monitor diagram, selection, dragging
  via `setDraft` and identification were tested on a mockup; `setDraft` +
  `apply` were applied to the real output and restored.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md`, `DECISIONS.md`,
  `KNOWN_ISSUES.md` and `ROADMAP.md` updated.
- `./scripts/check`, `niri validate` and `git diff --check` pass.

**Unfinished / limitations:**
- The VM has one real output: mouse dragging and the multi-monitor scenario
  were tested only programmatically/on a mockup.
- Position changes, like mode changes, are temporary and are not saved to
  `config.kdl`.
- QML is still not checked in CI.
- Bluetooth remains a placeholder: BlueZ is not installed.

**Next step:**
- Test the diagram on a machine with several monitors, then move on to
  *Personalization* or Bluetooth after installing BlueZ.

## 2026-12-15 — Control Center: *Display* page

**Goal:** make the fourth working Control Center section on top of niri JSON
IPC without calling `niri msg` from the UI.

**Done:**
- `services/DisplayService.qml` (singleton): obtains outputs via
  `niri msg --json outputs`, parses modes, the current mode, logical size,
  scale, orientation and VRR; applies changes via `niri msg output`.
- Resolutions are grouped by `width × height`; the refresh rate is selected
  from the modes of the current resolution; when the resolution changes, the
  current refresh rate is kept if available.
- `ui/DisplayPage.qml`, `ui/DisplayOutputCard.qml` and `ui/ChoiceList.qml`:
  a card per monitor, expandable lists of resolution, refresh rate, scale and
  orientation, a VRR toggle and monitor details. The resolution list scrolls
  inside the card.
- `DisplayService.refresh()` is called at window startup and after each
  settings application; niri errors are shown on the page.
- The page is wired for index 1; the section subtitle and features were
  updated.
- Tested live: scale `1 → 1.25 → 1`, orientation `normal → 90 → normal` and
  resolution `1920x955 → 1920x1080 → 1920x955`, the original state restored.
  The niri error message and page loading in the real window were checked.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md`, `DECISIONS.md`,
  `KNOWN_ISSUES.md` and `ROADMAP.md` updated.
- `./scripts/check`, `niri validate` and `git diff --check` pass.

**Unfinished / limitations:**
- The VM has one output, `Virtual-1`, without VRR and physical size; several
  monitors and VRR have not been tested.
- Display changes are temporary: niri does not save them to `config.kdl`.
- QML is still not checked in CI.
- Bluetooth remains a placeholder: BlueZ is not installed.

**Next step:**
- Personalization or Bluetooth after installing BlueZ with the user's
  permission.

## 2026-12-14 — Control Center: *Network* page

**Goal:** make the third working Control Center section on Quickshell's native
NetworkManager API without calling `nmcli` from the UI.

**Done:**
- `services/NetworkService.qml` (singleton): connection state and connectivity
  check, Ethernet devices, profile, speed and MAC, Wi-Fi enable, sorted network
  list, connect/disconnect and PSK entry.
- `NetworkService.warmUp()` is called from `ControlCenterContent`: the
  NetworkManager backend is created lazily; without warm-up the page is empty
  for the first seconds.
- Wi-Fi scans only while the page is open (`scanRequested`).
- `ui/NetworkPage.qml`: *Network status*, *Wired network* and *Wi-Fi networks*
  cards; new components `NetworkRow`, `ActionRow`, `TextButton` and
  `PasswordPrompt`.
- The password for new WPA-PSK/WPA2-PSK/SAE networks is requested immediately,
  and for saved ones after `NoSecrets` or `WifiClientDisconnected` (that is how
  NetworkManager reports a wrong PSK); the form appears under the selected row.
  Open networks connect without a password; WEP and Enterprise require a ready
  profile.
- The *Check* button shows "Checking…" during the request: the result may not
  change, and without an indicator the click looked like a no-op.
- Fixed a delegate bug: `required property var modelData` inside `NetworkRow`
  was not initialized; the delegate's `modelData` is now used.
- The page is wired for index 4; the subtitle and features were updated (VPN
  removed — `Quickshell.Networking` does not provide it).
- Tested live: status, Ethernet profile, speed, MAC, disconnect and connect of
  `enp0s3`, *Check*, disabled Wi-Fi when no adapter is present. Wi-Fi rows and
  the password form were tested with test data: sorting, security labels,
  signal level, "saved", "profile required" and the inline password.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md`, `DECISIONS.md`,
  `KNOWN_ISSUES.md` and `ROADMAP.md` updated.
- `./scripts/check`, `niri validate` and `git diff --check` pass.
- Commit `4f459db feat(control-center): add network page with NetworkManager
  service`.

**Unfinished / limitations:**
- Wi-Fi has not been tested on a real adapter: the VM does not have one.
- `Quickshell.Networking` does not expose IP, DNS or VPN; the page shows only
  the available API fields.
- QML is still not checked in CI.
- Bluetooth remains a placeholder: BlueZ is not installed.

**Next step:**
- Bluetooth after installing BlueZ with the user's permission, then Display on
  top of niri IPC.

## 2026-12-14 — Control Center: *Sound* page

**Goal:** make the second working Control Center section on Quickshell's native
PipeWire API without calling `wpctl`/`pactl` from the UI.

**Done:**
- `services/AudioService.qml` (singleton): default sink/source, output/input
  device lists, volume, mute and default device selection via
  `Pipewire.preferredDefaultAudioSink/Source`.
- Current default nodes are held in `PwObjectTracker`: without binding,
  `PwNode` stays `ready=false` and `audio.volume/muted/volumes` are empty.
- `ui/SoundPage.qml`: *Audio output*, *Output devices*, *Audio input* and
  *Input devices* cards; `ControlCenterContent` loads it for index 2.
- New components `VolumeControl`, `ToggleSwitch`, `DeviceRow`;
  `services/qmldir` registers `AudioService`.
- The first slider version on `QtQuick.Controls.Slider` did not drag inside a
  `Flickable`: a click changed volume, but drag was intercepted by scrolling.
  `VolumeControl` was replaced with a custom slider with
  `MouseArea.preventStealing: true`.
- Tested live on the VM: both sliders drag smoothly after the fix, mute,
  device lists and the "selected" mark work; values match `wpctl` (output
  60–61%, microphone 100%).
- `stow --restow quickshell` was needed for new files: stow creates links to
  files, not to the directory as a whole.
- README, `.ai/ARCHITECTURE.md`, `CONTEXT.md`, `DECISIONS.md`,
  `KNOWN_ISSUES.md` and `ROADMAP.md` updated.
- `./scripts/check`, `niri validate` and `git diff --check` pass.
- Commit `b79d893 feat(control-center): add sound page with PipeWire service`.

**Unfinished / limitations:**
- The VM has one sink/source each: switching the default between several
  devices has not been tested live.
- QML is still not checked in CI.
- Bluetooth remains a placeholder: BlueZ is not installed.

**Next step:**
- `NetworkService` and the *Network* page on `Quickshell.Networking`, then
  Bluetooth (after installing BlueZ with permission) and Display on top of
  niri IPC.

## 2026-12-13 — Control Center: skeleton and *System* page

**Goal:** start the Control Center on Quickshell + QML: window, navigation
across all sections, Ash theme and the first vertical slice without risky
system changes.

**Done:**
- `packages/profiles/desktop.txt`: added `quickshell`; the package is also in
  the `packages/packages.txt` snapshot and the README (contents, stow,
  dependencies).
- `configs/quickshell/.config/quickshell/control-center/`: `shell.qml`,
  `theme/Theme.qml` (colors from `palette.toml`, Departure Mono), `ui/`
  (Sidebar, NavItem, PageHeader, SettingsCard, InfoRow, Divider, SystemPage,
  PlaceholderPage, ControlCenterContent), `services/SystemService.qml`.
- `SystemService` reads `/etc/os-release`, `/proc` and `niri --version`,
  calculates uptime. The *System* page shows device, OS and session; the other
  11 sections are placeholders with planned services and features.
- Sidebar: 12 sections with icons, active item and hover highlight.
- `configs/niri/.../config.kdl`: `Mod+Shift+S` runs `scripts/control-center`;
  `Esc` closes the window.
- `scripts/control-center`: looks for the `Ash Control Center` window via
  `niri msg --json windows`, focuses an existing one or launches
  `qs -c control-center`.
- `scripts/check`: added `sh -n scripts/control-center`;
  `scripts/palette-check`: `Theme.qml` added to the checked files.
- README: "Control Center" section with UI/Service/System architecture,
  launch, Esc and focusing the existing window.
- Tested live on the VM: window, navigation, data, hover, "OS version" =
  `rolling`, Esc, pressing `Mod+Shift+S` again without duplicates;
  `./scripts/check`, `niri validate` and `git diff --check` pass.
- `quickshell` 0.3.2 installed from `extra` with the user's permission;
  Qt 6.12.1 pulled in.
- Commits: `7ea1b9a feat(control-center): add Quickshell settings shell with
  system page`; the memory entry as a separate commit.

**Unfinished / limitations:**
- `extra/quickshell` is built against Qt 6.12.0 while the system is on
  Qt 6.12.1: a crash warning is printed at launch. A package rebuild or
  `quickshell-git` is needed.
- QML is not checked in CI: Quickshell is absent from the Arch container.
- BlueZ/`bluez-utils` are not installed, the Bluetooth section remains a
  placeholder.
- Only the *System* page is implemented.

**Next step:**
- `AudioService` on `Quickshell.Services.Pipewire`: output devices, volume,
  mute and microphone. Then NetworkService, BluetoothService and
  DisplayService on top of niri IPC.

## 2026-12-13 — installer output translated to English

**Goal:** remove broken glyphs in the TTY: the default console font has no
Cyrillic, so Russian installer headings were rendered corrupted.

**Done:**
- `install.sh`, `scripts/check`, `scripts/palette-check` and
  `modules/ash-theme/install-theme`: all user messages and help translated to
  English; comments in the installer too.
- `scripts/check`: the "Installer output" step forbids non-ASCII in
  `install.sh`, `scripts/check` and `install-theme` so the regression cannot
  pass CI.
- `show_plan` explicitly states that optional packages (including VSCodium)
  are not included and suggests `--with optional`.
- When `codium` is absent, the message suggests optional; for VirtualBox, a
  hint about View → Auto-resize Guest Display and a warning if `vboxservice`
  is not active were added.
- README: notes why installer output is English.
- Tested `bash -n install.sh`, `./scripts/check`, dry-run `vm`, `--help` and
  error messages; `git diff --check` clean.
- Commit `2faed65 fix(install): output English and clarify VM setup`.

**Unfinished:**
- A real installation after the translation has not been repeated; the logic
  is unchanged except for the new hints.

**Next step:**
- On the next VM run, verify there are no broken characters in the TTY and
  check auto-resize with Auto-resize Guest Display enabled.

## 2026-12-13 — installer and package profiles

**Goal:** automate dotfiles installation and split dependencies into profiles
without tying the installer to the current machine snapshot.

**Done:**
- `packages/profiles/`: `core`, `desktop`, `vm`, `laptop`, `optional`,
  `optional-aur`, `aur`; `desktop`/`vm`/`laptop` compose from `core`; `auto`
  selects `vm` only in VirtualBox (`oracle`), otherwise `desktop`.
- `install.sh`: idempotent stages
  `packages`/`aur`/`stow`/`shell`/`fonts`/`modules`/`theme`/`verify`,
  `--dry-run`, `--skip`, `--with optional`, `--backup-conflicts`,
  `--uninstall`, `--verify-only`, `--yes`, logs and lock in
  `~/.local/state/dotfiles/`.
- stow: `--no-folding --restow`, conflicts stop the installation by default;
  backup saves files to the state directory. `--adopt` is not used.
- `--uninstall` removes links, the gtklock module and the `Ash` theme, but not
  packages or the login shell. The module is installed only with a compatible
  gtklock version; the theme only if `codium` is found.
- README: structure, quick start, profiles, package contents, checks, update;
  `packages/optional-packages.txt` synchronized with the profiles.
- `scripts/check` validates `bash -n install.sh`.
- `fish_variables` excluded from stow via
  `configs/fish/.stow-local-ignore`; the existing link on the current machine
  was replaced with a regular file.
- Tested `bash -n`, `--help`, dry-run `core`/`vm`/`laptop`/`optional`, dry-run
  without `stow` and without the AUR helper, repeat installation in a temp
  HOME, `--uninstall`, a conflict without backup and with
  `--backup-conflicts`, `--verify-only`, invalid arguments, `scripts/check`,
  `niri validate`, stow dry-run and `git diff --check`. Packages, `sudo`,
  `chsh`, the module and the theme were not installed in the tests.
- Commits `e54a0ed feat: add installer with package profiles` and
  `3018c2b feat(niri): bind Mod+B to Firefox`; documentation updated in a
  separate commit.

**Unfinished:**
- No run on a clean Arch VM with real `pacman`/AUR, `chsh`, gtklock module and
  `Ash` theme installation.
- CI still validates only installer syntax, without a dry-run smoke test.

**Next step:**
- Run `./install.sh` on a clean VM or a separate user, record discrepancies
  and fix the README/script.

## 2026-12-12 — unified check and CI

**Goal:** automate checks and keep discrepancies out of `main`.

**Done:**
- `scripts/check`: palette, TOML/JSON, sh/bash/fish/Python syntax, building
  `modules/gtklock` and `modules/waybar` with artifact cleanup.
- `.github/workflows/check.yml`: the same checks in `archlinux:latest` on push
  to `main`, pull request and manual run; no secrets.
- README: "Structure" and "Checks" sections, dependency list for the script.
- Tested a successful run, a repeat run and negative scenarios (broken
  palette, JSON, shell); no artifacts remain after the check.
- Commit `6af4737 feat: add unified check script and CI` merged into `main`
  and pushed.

**Unfinished:**
- Runtime checks (`niri validate`, `fuzzel --check`, MIME) and the stow
  dry-run are not part of CI — a graphical session or a separate approach is
  needed.

**Next step:**
- Design `install.sh` or extend checks to runtime/stow.

## 2026-12-12 — memory moved to git

**Goal:** make `.ai/` part of the repository.

**Done:**
- `.ai/` removed from `.gitignore`; memory files added to git.
- The decision is recorded in `DECISIONS.md`; `CONTEXT.md`, `ROADMAP.md` and
  `KNOWN_ISSUES.md` updated.

**Next step:**
- Add `scripts/check` and GitHub Actions.

## 2026-12-12 — dependencies aligned with the environment

**Goal:** remove references to missing programs from the configs without
installing new packages.

**Done:**
- `configs/mimeapps/.config/mimeapps.list`: `zen.desktop` → `firefox.desktop`;
  `gio mime` confirms Firefox for `https` and `text/html`.
- `configs/fuzzel/.config/fuzzel/fuzzel.ini`: `Papirus-Dark` → `Adwaita`
  (the theme inherits `hicolor`, `fuzzel --check` passes).
- `configs/niri/.config/niri/config.kdl`: removed the
  `XF86MonBrightnessUp/Down` binds; the current VM has no
  `/sys/class/backlight` and no `brightnessctl`.
- `configs/waybar/.config/waybar/config.jsonc` and `style.css`: removed the
  `power-profiles-daemon` module and its CSS selector.
- `README.md`: dependency list and the "What is not stored" section updated.
- Tested `niri validate`, JSON, `fuzzel --check`, `palette-check` and stow
  dry-run; Waybar reloaded via `SIGUSR2` and remained running.
- Commit `5ea1b38 fix: align configs with installed dependencies` merged into
  `main` and pushed.

**Unfinished:**
- No unified check script or CI; checks are still run manually.

**Next step:**
- Add `scripts/check` (palette, JSON/TOML, shell, module builds) or GitHub
  Actions right away, then move on to designing `install.sh`.

## 2026-12-12 — project memory initialization

**Goal:** restore context after a break and create `.ai/`.

**Done:**
- Audited the repository: structure, configs, scripts, modules, package lists,
  git log, running processes, stow links, program versions.
- Created `.ai/CONTEXT.md`, `ARCHITECTURE.md`, `DECISIONS.md`, `ROADMAP.md`,
  `SESSION_LOG.md`, `KNOWN_ISSUES.md`.
- `.ai/` added to `.gitignore`; memory files remain local and do not enter git
  (the user's choice). Commit `f7ff395 chore: ignore local .ai memory` merged
  into `main` and pushed.
- Cross-checked records against the code: `palette-check` passes, modules
  build, the installed gtklock module matches the build, the `Ash` theme is
  installed.
- Recorded discrepancies: missing `brightnessctl`, `power-profiles-daemon`,
  `papirus-icon-theme`, `zen-browser`; no CI and no `install.sh`.

**Unfinished:**
- Not decided what to do with the missing dependencies: install them or
  change the configs.
- No automated check combining the palette, JSON/TOML and the build.

**Next step:**
- Agree on the plan from `.ai/ROADMAP.md` with the user; first align
  dependencies and configs (install what is missing or replace references),
  then automate checks.

## History before memory (reconstructed from git log)

- **2026-12-07:** first commit; niri, waybar, fish, alacritty; shared palette,
  ANSI colors, focus ring.
- **2026-12-08:** Waybar rework, volume slider, Departure Mono.
- **2026-12-09:** font in all applications; switch from swaylock to gtklock;
  gtklock theme; user/layout module; nwg-bar via niri IPC.
- **2026-12-10:** nwg-bar in the palette; Waybar calendar; wallpapers and font
  in `assets`; `--no-folding`; niri cleanup.
- **2026-12-11:** `PALETTE.md` and `palette-check`; VSCodium theme `Ash`;
  removed bash config; MIT; fish/niri documentation; dependency categories.
- **2026-12-12:** repository restructuring; package lists; separate gtklock
  build; calendar centering fix; `palette.toml` as the source.
