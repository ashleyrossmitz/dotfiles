# Roadmap

Updated: 2027-01-02

## Current Snapshot

- Updated: 2027-01-02.
- State: A0-1, Mac P1-4 through P1-8 and P2-1 through P2-2 are done; cross-theme P1 features, remaining P2 refinements and cleanup remain.
- Active next task: **A1-1** Waybar active keyboard-layout indicator.
- After A1-1: **A1-2** → **A1-3** → **A1-4**.
- Priority changed 2027-01-01: P2-2 → P2-1 → A1-1 → A1-2 → A1-3 → A1-4 (supersedes 2026-12-24).
- Details: Active plan order below; task requirements in `.ai/MAC_THEME_PLAN.md` and `.ai/ASHOS_PLAN.md`; known constraints in `.ai/KNOWN_ISSUES.md`.

## Done

- [x] 2026-12-07: base stack niri + waybar + fish + alacritty, configs via stow.
- [x] 2026-12-08–09: Waybar panel, volume slider, Departure Mono.
- [x] 2026-12-09: gtklock with a palette-based theme and a user/layout module.
- [x] 2026-12-10: nwg-bar in the palette, Waybar calendar, wallpapers and font in `assets`.
- [x] 2026-12-11: `palette-check`, VSCodium theme `Ash`, MIT license, documentation.
- [x] 2026-12-12: `configs/` + `assets/` + `modules/` + `scripts/` + `packages/`
  structure; package lists; separate build/install for gtklock.
- [x] 2026-12-12: calendar centered on the clock; `palette.toml` as the
  machine-readable source, `PALETTE.md` as documentation.
- [x] 2026-12-12: `.ai/` memory versioned in git.
- [x] 2026-12-12: dependencies matched to the environment: Firefox instead of
  Zen, Adwaita instead of Papirus, removed brightness binds and the power
  profile module.
- [x] 2026-12-12: single `scripts/check` (palette, TOML/JSON, syntax, module
  builds) and GitHub Actions on an Arch container without secrets.
- [x] 2026-12-13: `core`/`desktop`/`vm`/`laptop` and
  `optional`/`optional-aur`/`aur` profiles; `install.sh` with dry-run, stages,
  conflict backup, uninstall and verify-only; README and memory updated.
- [x] 2026-12-13: `fish_variables` excluded from stow, the local link replaced
  with a regular file; `scripts/check` validates the installer syntax.
- [x] 2026-12-13: Control Center on Quickshell + QML: skeleton, 12 sections,
  *System* page, Ash theme, Esc and launcher without duplicates.
- [x] 2026-12-14: Control Center: *Sound* page on `AudioService` over
  `Quickshell.Services.Pipewire` — output/input devices, volume, mute and
  default device selection.
- [x] 2026-12-14: Control Center: *Network* page on `NetworkService` over
  `Quickshell.Networking` — connection state, Ethernet, Wi-Fi adapter,
  network list, password entry and connectivity check. The wired part was
  tested live; Wi-Fi awaits a machine with an adapter.
- [x] 2026-12-15: Control Center: *Display* page on `DisplayService` via
  niri JSON IPC — interactive layout diagram with dragging and *Apply*,
  monitor selection, numbers and *Identify*, resolution and refresh rate,
  scale, orientation and VRR. Tested live on one virtual monitor and on a
  two-monitor mockup; changes are temporary.
- [x] 2026-12-16: Control Center: English-only UI and square controls; repo
  fully translated to English; interactive monitor arrangement and physical
  identify overlay.
- [x] 2026-12-17: Control Center: *Personalization* page on
  `PersonalizationService` and `scripts/personalization` — theme cards with
  previews, shared palettes with swatches, monospace font switching,
  wallpapers with thumbnails/import picker/fit modes, cursor previews/sizes
  and Ash reset. Transactional palette/font applies with `palette-check`
  rollback, cursor include for niri, wallpaper autostart, live `Theme.qml`
  updates and hot reload. Tested live in harness and real Control Center.
- [x] 2026-12-18: font/theme applies restart running Waybar and mako so they
  reload Fontconfig and the selected font appears immediately; palette
  applies still reload via signals. Verified live both ways.
- [x] 2026-12-18: Control Center preserves the selected section across the
  hot reload triggered by Personalization changes via `PersistentProperties`,
  so applying any theme/palette/font stays on Personalization. Verified in a
  QML reload harness.
- [x] 2026-12-20: built-in Mac theme plus reusable style-token system
  (`scripts/personalization_style.py`, style markers in configs and
  `Theme.qml`, style-aware components and per-theme previews, rounded
  translucent window/sidebar/picker, pill controls, monochrome icon path,
  shadows/blur, overlay token default 0.55). Bundled OFL Inter 4.1 static
  weights as the SF Pro-style Mac typeface; font picker includes bundled
  Inter. Ash defaults reproduce the original square opaque look exactly.
  Verified live: Mac theme apply, font/palette switches, reset round trip
  byte-identical, helper reloads, QML hot reload, GTK CSS/calendar C/builds
  and style validation.
- [x] 2026-12-21: fix theme/reset wallpaper not appearing until manual
  reselection — pause Quickshell's file watcher during actions that rewrite
  `Theme.qml`, restore it on completion/failure and reload once after backend
  effects finish, so hot reload cannot kill the backend before `swaybg`
  restarts. Move the downloaded Mac wallpaper into
  `assets/Pictures/Wallpapers/mac-wallpaper.jpeg` and make it the default Mac
  theme wallpaper while keeping `mac-graphite.png` as an alternative.
  Verified live via the QML IPC path and CLI round trip.
- [x] 2026-12-21: split interface and monospace font roles (`mono_font`
  optional in theme manifests; Mac uses Inter for UI and JetBrainsMono Nerd
  Font Mono for terminals/editors/code); Fontconfig routes Mono/monospace
  patterns to the mono family and UI patterns to Inter; VSCodium UI mapping
  via `workbench.experimental.fontFamily` plus markdown/scm UI and
  editor/chat/terminal/debug/notebook mono; state syncs both roles; Ash
  single-role output remains byte-identical. Verified via static checks,
  isolated Fontconfig/VSCodium tests, live theme apply and reset round trip.
- [x] 2026-12-22: Mac theme UI font-size scaling: validated
  `font_size_delta` style token (`fontSizeDelta`, default 0, Mac 2) drives
  Control Center `Theme.fontSize(base)` text, previews, and scaled
  card/button heights, plus Waybar/nwg-bar/gtklock CSS px, Fuzzel/mako/
  calendar pt (0.75 × px) and VSCodium `workbench.experimental.fontSize`
  (13 + delta, omitted at 0). Verified static checks, isolated rendering/
  validation, transactional rollback, live Mac↔Ash round trip and
  offscreen Quickshell page/card layout harness at delta 2; Ash baseline
  remains byte-identical.
- [x] 2026-12-23: Mac theme Fuzzel selection contrast: validated
  `selection_tint` style token (`selectionTint`, real 0..0.5, default 0, Mac
  0.45) blends palette `bg-alt` toward `accent`; Mac selects rows with
  `455f87e5` while `fg`/`match` stay readable, palette changes preserve the
  tint, `palette-check` and style validation verify the derived color, and
  Ash at 0 keeps `2a1d33ff` byte-identically. Verified static checks,
  isolated rendering/rollback and live Fuzzel screenshot.
- [x] 2026-12-23: Waybar token foundation: validated `bar_style` string enum
  (`separated`/`unified`), `bar_radius`, `bar_opacity`, `bar_padding`,
  `module_spacing` and `module_background` style tokens in manifests,
  `Theme.qml`, state payload and QML live sync; renderer keeps Ash's
  separated look byte-identical and supports a unified `window#waybar` panel
  plus transparent modules. Verified static checks and isolated
  rendering/validation tests.
- [x] 2026-12-23: unified Mac top bar: Mac enables `bar_style = "unified"`
  (radius 12, opacity 0.76, padding 8, spacing 8, transparent modules);
  Waybar layout is generated transactionally into `layout.jsonc` (Ash keeps
  its separated layout; Mac uses workspaces left, clock centre, tray/volume/
  network/Control Center right), with a `custom/control-center` module and
  validated CSS/rollback. Verified isolated style tests, GTK CSS parsing,
  live Mac/Ash screenshots and static checks.
- [x] 2026-12-23: Mac top bar spacing follow-up: added validated `bar_margin`
  token (default 0, Mac 16) emitted through the generated Waybar layout so
  the bar floats 16 px from the top/left/right edges like niri's window gaps,
  and halved unified module horizontal padding from `bar_padding` (Mac 4 px)
  to tighten module spacing. Verified live geometry/screenshots, GTK CSS
  parsing, isolated layout/QML/rollback tests and Ash baseline restore.
- [x] 2026-12-24: Mac theme official Apple dark-mode palette: replaced the
  hand-tuned Mac colors with Apple system colors (`systemGray6`/`5`/`4`
  surfaces, `systemGray3` border, `label`, `systemGray`, `systemBlue`,
  `systemCyan`, system status colors and system ANSI) with documented
  derivations for `bg-alt`, `bg-gradient`, `fg-muted`, `fg-subtle`,
  `accent-dim` and bright ANSI; added WCAG contrast rules enforced on
  built-in presets and the active palette (with rollback) and documented
  thresholds/provenance in `PALETTE.md`. Verified live Mac/Ash round trip,
  contrast ratios, Fuzzel selection readability and static checks; Ash
  baseline remains byte-identical.
- [x] 2026-12-25: A0-1 duplicate Control Center windows fixed at the root:
  `FloatingWindow.onClosed` now calls `Qt.quit()` so a compositor close exits
  the process instead of leaving a hidden orphan for watcher reload to
  resurrect, and `scripts/control-center` serializes check-and-launch with a
  per-user runtime `flock` inherited by `qs` so concurrent Mod+S/bar clicks
  wait for and focus one window. Verified in the harness and live via
  Personalization Mac↔Ash and reset (one PID/window ID, section preserved,
  single lock holder), compositor close, immediate/concurrent/workspace
  launches, clean Ash restore and all checks.
- [x] 2026-12-25: Mac P1-4 frosted glass, Fuzzel transparency and radius
  hierarchy: added validated style tokens `fuzzel_transparent` (default
  false, Mac true) and `highlight_opacity` (default 0, Mac 0.08); Mac
  strengthens translucency and shadows and sets `window_radius = 18` above
  card `radius = 12`; Fuzzel renders `background=1c1c1e73`,
  `prompt=ffffffff`, `match=64d2ffff`, `selection=48484ae6`,
  `border=48484ad9` with launcher layer blur `saturation 0.65` (follow-up
  2026-12-26 balancing saturation/palette after live screenshot comparisons);
  subtle top highlights render in CSS and via
  `GlassHighlight.qml`/`ThemePreview.qml`; unified Waybar gets a niri layer
  rule and layer blur uses `xray false` so Fuzzel shows the live window
  underneath. Verified static checks, GTK CSS parsing, isolated
  rollback/corrupt-alpha/corrupt-prompt rejection, live Mac/Ash screenshots
  and byte-identical Ash baseline restore.
- [x] 2026-12-26: Mac P1-5 numbered workspaces (follow-up pagination):
  the unified layout uses the local `cffi/workspaces#mac` Waybar CFFI pager
  built from `modules/waybar/waybar-workspaces.c` into
  `~/.cache/waybar-workspaces/`; it shows at most four numbered workspaces,
  slides the window with the focused workspace and collapses hidden sides
  into dots, with click/scroll navigation and equal 30×30 px targets in
  `niri-workspace`/`focused`/`active`/`urgent`/`empty`/`current_output`
  states. Separated Ash layout, dot-glyph config and style stay
  byte-identical. Verified live screenshots for workspaces 1/5/24 out of 24,
  C fake-Niri harness for pagination/click/scroll/output filtering/worker
  refresh, isolated Ash byte-identical/corrupt-layout rollback tests, live
  Mac↔Ash reset, GTK CSS parsing and static checks.
- [x] 2026-12-26: Mac P1-6 Waybar power menu: the unified generated layout
  appends the existing `custom/power` module after `custom/control-center`;
  its shared `on-click: nwg-bar` and unchanged four-action template (Lock,
  Logout, Reboot, Shutdown) reuse all existing power actions, and the Mac
  `nwg-bar` theme marker renders the matching rounded translucent menu.
  Unified CSS zeroes the power module's separated-bar right margin for
  symmetric panel insets. Ash's separated layout, style and nwg-bar baseline
  stay byte-identical. Verified live bar and menu screenshots, GTK CSS
  parsing, isolated Ash byte-identical/corrupt-layout rollback tests and
  static checks.
- [x] 2026-12-27: Mac P1-7 notifications polish: added validated style
  tokens for Mako card width/height, icon size/radius, smaller body style,
  low-border palette role and critical background opacity; the marker block
  emits geometry/format overrides only when non-default and `apply_style`,
  validation and `palette-check` manage the urgency lines outside the marker
  block, so palette switching re-renders them. Mac uses 360 px cards, 180 px
  max height, 40 px rounded icons, padding 14, neutral low border/muted text,
  critical `bg-card` at 0.86 opacity (`2c2c2edb`) and Inter 12.5 pt with a
  bold title and smaller body, keeping 16 px top/right insets aligned below
  the floating bar. Ash defaults keep marker bytes and urgency lines
  byte-identical. Verified live low/normal/critical notifications, isolated
  apply/palette-switch/rollback/corrupt-input tests and static checks.
- [x] 2026-12-27: Mac P1-7 follow-up: removed the niri notification layer and
  popup blur plus the layer shadow (no blurred/glassy backdrop outside Mako's
  transparent margins; only card pixels change against the baseline) and
  added a validated `notification_opacity` token (default 1.0, Mac 0.6 →
  `#1c1c1e99`) independent of `surface_opacity`, with `palette-check`
  validating the main Mako background alpha from `Theme.qml`. Ash marker bytes
  stay byte-identical. Verified live low/normal/critical notifications over
  sharp wallpaper with zero changed pixels outside cards, isolated
  apply/palette/rollback/corrupt-input tests and static checks.
- [x] 2027-01-01: Mac P1-8 calendar alignment and theme: added a validated
  `calendar_gap` token (default 4, Mac 8) and removed the static
  `TOP_MARGIN`/`CLOCK_OFFSET` macros and CSS from `calendar-popup.c`; the
  `calendar-layout` marker derives `CALENDAR_TOP_MARGIN` from `calendar_gap`
  and `CALENDAR_CLOCK_OFFSET` from `module_spacing` for separated bars (Ash
  8) or 0 for unified bars (Mac), while the `theme-style` block always
  renders the complete calendar CSS (frame, transparent calendar/view,
  header, buttons/hover, day-name highlight, active/selected/indeterminate
  dates, padding and font size) from tokens and palette roles. Ash defaults
  preserve its square opaque look, `6px 4px` / `2px 3px` padding and
  byte-identical reset; Mac uses 8 px gap, 12 px padding (`8px 6px` / `3px
  4px`), rounded translucent frame/header and accent day names/selected
  pill. Verified live geometry/style on the Mac desktop, isolated harness
  (Ash baseline/reset, invalid/stale/corrupt rejection, derivation, rollback,
  palette/font switches), GTK CSS parsing, C compile and static checks.
- [x] 2027-01-02: P2-2 dynamic Control Center window/brand identity verified:
  `brand_name`/`brand_mark`/`window_title` style tokens default to Ash
  (`Ash`/`A`/`Ash Control Center`), Mac overrides them with
  `Mac`/`M`/`Mac Control Center`, `Theme.qml` drives the shell title, Sidebar
  brand and theme preview, PersonalizationService syncs them live, invalid or
  incomplete values are rejected with rollback, the launcher matches the
  window by the ` Control Center` title suffix, and no per-theme QML trees
  exist.
- [x] 2027-01-02: Mac P2-1 Control Center refinement: added validated
  `control_center_style` (`classic` default, `refined` Mac); the Mac variant
  uses a lighter borderless sidebar without brand/heading/footer blocks,
  borderless grouped cards with row separators, clearer page/section/row
  typography, unified pill controls and subtle window/page entrance
  animations, while keeping the shared QML tree and all services/behavior.
  Ash remains on the unchanged classic presentation. Verified static checks,
  token validation, live Mac System/Sound/Display/Personalization
  screenshots, animated page switching via a QML harness, and Ash before/after
  comparison.

## In progress

- [ ] Keep `.ai/` up to date every session.
- [ ] Keep `packages/*.txt` in sync with `pacman -Qqen` / `pacman -Qqem`.
- [ ] Verify clean installation with `install.sh` on a clean Arch VM and fix
  discrepancies; see `.ai/KNOWN_ISSUES.md`.
- [ ] Control Center: Bluetooth and the remaining placeholder sections
  (Desktop, Input Devices, Notifications, Applications, Updates, About);
  Bluetooth is blocked on BlueZ availability (see `.ai/KNOWN_ISSUES.md`).
- [ ] Control Center: verify multi-monitor Display behavior (mouse dragging,
  output overlap, VRR) on real hardware; see `.ai/KNOWN_ISSUES.md`.

## Active plan order

Refreshed 2027-01-01 from the user's confirmed priority change, superseding
the 2026-12-24 order taken from the user's Obsidian notes. Detailed
requirements and acceptance live in `.ai/MAC_THEME_PLAN.md` and
`.ai/ASHOS_PLAN.md`. A0-1 and Mac P1-4 were completed on 2026-12-25, Mac P1-5
and P1-6 on 2026-12-26, Mac P1-7 on 2026-12-27, Mac P1-8 on 2027-01-01, and
P2-2 and P2-1 on 2027-01-02. The next task is A1-1, followed by A1-2 → A1-3 →
A1-4, P2-3, P2-4, A2-1 → A2-2 → A2-3 and optional P3 experiments. Every task
must keep its own performance budget and validation/rollback guarantees.

1. **A0-1** Fix multiple Control Center windows opening on theme switch —
   done 2026-12-25.
2. **P1-4** Mac frosted glass, Fuzzel live transparency and radius hierarchy —
   done 2026-12-25; Fuzzel balanced 2026-12-26.
3. **P1-5** Mac numbered and balanced workspaces — done 2026-12-26.
4. **P1-6** Mac Waybar power button and power menu — done 2026-12-26.
5. **P1-7** Mac notifications presentation polish — done 2026-12-27.
6. **P1-8** Mac calendar alignment and theme styling — done 2027-01-01.
7. **P2-2** Dynamic Control Center window/brand identity — done 2027-01-02.
8. **P2-1** Mac Control Center refinement — done 2027-01-02.
9. **A1-1** Waybar active keyboard-layout indicator.
10. **A1-2** Theme-aware wallpaper menu on `Mod+W` with per-theme catalogs and
    pinned wallpapers.
11. **A1-3** Live wallpapers integrated with the wallpaper system.
12. **A1-4** Scissors-style screenshot utility on `Mod+Shift+S`.
13. **P2-3** Mac gear quick-settings popover and separate full Control Center
    action.
14. **P2-4** macOS-style volume control.
15. **A2-1** Ash interface animations, including screenshot feedback.
16. **A2-2** Chibi Lain companion for Ash.
17. **A2-3** Cleanup and low-end optimization pass.
18. **P3-1** Spotlight-style Fuzzel.
19. **P3-2** Window decoration consistency.
20. **P3-3** Notification Center.
21. **P3-4** Remaining anchored system popovers.
22. **P3-5** Dock or tiling analog.
23. **P3-6** Palette variants (Graphite, Sonoma, Sequoia).

## Next

The active feature sequence is *Active plan order* above. Long-term
distribution and maintenance items:

1. **Expand checks.** Add runtime checks (`niri validate`, `fuzzel --check`,
   MIME), stow dry-run and an `install.sh --dry-run` smoke test to CI once
   there is a stable way to run them without a graphical session.

2. **Grow the profiles.** Add laptop hardware packages when the hardware is
   available; do not mix them into `desktop`.

3. **Grow the Control Center.** `AudioService`, `NetworkService`,
   `DisplayService` and `PersonalizationService` are implemented; expand the
   remaining placeholder pages. BluetoothService is a long-term direction
   that depends on BlueZ availability (see `.ai/KNOWN_ISSUES.md`). Add QML
   checks to CI once a container with Quickshell exists. Hardware-dependent
   validation for Wi-Fi, multi-monitor Display and additional cursor themes
   is tracked in `.ai/KNOWN_ISSUES.md`.

4. **Extend personalization presets.** Add built-in themes/palettes as data
   under `themes/` and `palettes/` when asked; consider per-monitor wallpapers
   or scheduled theme switching only if asked.

## Path to an OS/distribution

Future ideas; do not implement without a direct request.

- [x] Install profiles: base, desktop, VM, laptop.
- [x] Installer on `pacman`/AUR and stow with profile selection.
- [ ] Clean-VM install test and CI smoke test.
- [ ] Separate hardware files (drivers, resolution, 3D, power).
- [x] Theme manager: read `palette.toml`, apply to configs and themes.
- [ ] First-time user setup (name, locale, layout, wallpaper).
- [ ] Dotfiles update and rollback mechanism.
- [ ] ISO build and VM testing.
- [ ] Documentation for distribution users, not just the author.

## Future ideas

- [ ] On-screen OSD for volume and brightness.
- [ ] Screenshot utility that saves to `~/Pictures/Screenshots` (planned as
  A1-4 in `.ai/ASHOS_PLAN.md`).
- [ ] Bootstrap script for a new user without `sudo` operations.
- [ ] Secrets review: what may be stored, what only in `~/.ssh`/keyring.
- [ ] Backups and restore of user data.
