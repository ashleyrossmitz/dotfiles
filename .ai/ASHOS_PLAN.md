# AshOS improvement plan

Updated: 2026-12-25
Source: user's Obsidian notes for AshOS tasks and the Ash theme reference
(`AshOS` and `Ash Theme`, captured 2026-12-23).

## Goal

Deliver the cross-theme and Ash-theme requests from the notes: fix the urgent
Control Center duplication, add a theme-aware wallpaper switcher and live
wallpapers, show the keyboard layout in Waybar, build the `Mod+Shift+S`
scissors-style screenshot tool, add animations and a small Chibi Lain
companion to Ash, and clean up/optimize the system for low-end hardware.

Keep the repository's layered architecture, transactional personalization
writes and rollback, English-only content, and the Ash identity: the palette
from the user's Ash Theme reference, sharp geometry and minimalism.

## Captured requirements

### Urgent fix

- Switching themes opens many Control Center windows.

### Wallpapers and themes

- Add live wallpapers.
- `Mod+W` opens a wallpaper switcher similar to RyokuOS.
- The switcher adapts to the active theme.
- Each theme has its own wallpaper catalog; wallpapers can be pinned to a
  theme.

### Waybar

- Show the active keyboard layout.

### Screenshot tool

- `Mod+Shift+S` opens a scissors-style screenshot application.
- Select an area with the mouse.
- `Ctrl+C` or a button in the bottom interface copies the image to the
  clipboard.
- Save to the default `~/Pictures/Screenshots/` folder or choose another
  folder.
- Add screenshot animation feedback (coordinated with the Ash animation
  work).

### Ash animations

- Add interface animations to the Ash theme: window/page transitions,
  controls, launcher/bar feedback, screenshot animation and other restrained
  motion.
- Optionally add a small Chibi Lain that sits on the Waybar or on a window.
- Preserve Ash's palette, sharp angles and minimalism; do not turn Ash into a
  Mac clone.
- Animations must remain cheap enough for low-end hardware and have a
  disable/reduced-motion path.

### Optimization and cleanup

- Optimize the whole setup and remove dead weight so it stays pleasant on
  low-end hardware ("toaster" target): startup time, idle CPU/RAM, process
  count, lazy services, unused files/assets/scripts/configs and graceful
  fallbacks.

### Ash Theme reference

- Colors listed in the user's Ash Theme note remain the identity reference
  (warm parchment on dark plum, sharp angles, minimalism). New features add
  behavior without replacing that palette or geometry language.

## Priorities and order

| ID | Priority | Item | Acceptance / notes |
| --- | --- | --- | --- |
| A0-1 | P0 | Fix multiple Control Center windows on theme switch | Reproduce live from Personalization while switching Mac to Ash, Ash to Mac and reset; fix the Quickshell reload/launcher lifecycle at the root; exactly one Control Center window and process remain, the selected section survives, no orphan process, transactional rollback stays intact. Tracked in `.ai/KNOWN_ISSUES.md`. |
| A1-1 | P1 | Waybar keyboard layout | Show the active niri keyboard layout (compact `US`/`RU` indicator with readable state) in Waybar for both separated and unified bars; update immediately on layout switch via niri JSON/event data, styled by the active theme; add the needed backend/script and checks. |
| A1-2 | P1 | Theme-aware wallpaper menu on `Mod+W` | `Mod+W` opens a visual wallpaper menu with thumbnails, active-theme catalog, per-theme pinned/selected wallpaper and fit controls; applying a wallpaper goes through the transactional Personalization backend; reassign the current `Mod+W` tabbed-column binding to a free key and update docs/hotkey overlay; works with existing static wallpapers and needs no new packages. |
| A1-3 | P1 | Live wallpapers | Add animated/video/GIF wallpaper playback (formats and engine chosen after a dependency/permission review) integrated with the A1-2 catalog, pins and menu; pause/limit resource use when locked, hidden or disabled; provide a static fallback and clear error when the engine is unavailable; state remains transactional and documented. |
| A1-4 | P1 | Scissors-style screenshot tool on `Mod+Shift+S` | Open a selection overlay, drag a region with the mouse, show a bottom toolbar, copy on `Ctrl+C` or button click, save to `~/Pictures/Screenshots/` or a chosen in-app folder, cancel with Escape; choose the capture/clipboard backend after a spike (niri screenshot IPC/portal + Quickshell, or approved package); keep existing Print bindings; include the screenshot animation hook. |
| A2-1 | P2 | Ash interface animations | Add validated animation tokens and restrained motion to Ash's Control Center, Waybar/launcher feedback, screenshot result and other selected surfaces; use the existing `Theme` foundation rather than per-theme QML trees; preserve sharp Ash geometry/palette; provide disable/reduced-motion behavior; treat the resulting Ash baseline change as deliberate and verified. |
| A2-2 | P2 | Chibi Lain companion | Add a small, lightweight Chibi Lain that can sit on the Waybar or a window with idle animation; original/user-provided asset with clear license, optional and easy to disable, never steals input or disrupts tiling; measure idle cost and keep a static fallback. |
| A2-3 | P2 | Optimization and cleanup | Audit services, QML pages, scripts, assets, profiles and generated duplication; measure startup/idle CPU/RAM and process count on this VM; remove dead files/code, avoid unnecessary warm-ups and background work, keep animations/live wallpapers lazy; verify all checks and low-end behavior. No package removals, installs or sudo without permission. |

## Dependencies and open choices

- **A0-1:** root causes confirmed: a compositor close left a hidden
  Quickshell process whose watcher reload resurrected its window, and
  concurrent launchers raced before the first window mapped. Fixed in
  `shell.qml` and `scripts/control-center`; see `.ai/DECISIONS.md`.
- **A1-1:** use niri's JSON layout data instead of parsing human-readable text
  where possible; decide whether the indicator also replaces the lock-screen
  parser's text parsing later.
- **A1-2:** the existing `Mod+W` binding is
  `toggle-column-tabbed-display`; choose a non-conflicting replacement.
  Theme catalogs and pins need a state schema extension validated by
  `scripts/personalization validate` and rollback tests.
- **A1-3:** live playback likely needs a compositor-friendly engine; do not
  install packages without explicit permission. Keep static wallpapers fully
  functional when the live engine is absent.
- **A1-4:** niri 26.04 already has `niri msg action screenshot`/`screenshot-screen`
  (clipboard + disk path) and Quickshell is available, but no `grim`, `slurp`,
  `wl-copy` or `swappy` is installed. Run a small backend spike before coding
  the overlay; adding a package needs permission.
- **A2-2:** choose an original or user-provided Chibi Lain asset; record its
  license/source and do not download an unlicensed third-party asset.
- **Performance:** live wallpapers and animations are optional heavy paths.
  Every task defines its cost and fallback; A2-3 is the final measured pass.

## Constraints

- All repository content stays in English.
- Keep transactional personalization writes, validation and byte-for-byte
  rollback. New features that intentionally change the tracked Ash baseline
  update the baseline and checks deliberately instead of silently drifting.
- QML pages only display state and call services; no `nmcli`, `pactl`,
  `wpctl`, `niri msg` or shell commands in page code.
- Do not duplicate QML components per theme; extend `Theme.qml`/services.
- Do not install packages or use `sudo` without permission; do not run
  `gtklock`; do not remove installed packages without permission.
- Do not break existing Mac plan guarantees while adding cross-theme features.

## Progress

- [x] A0-1 Fix multiple Control Center windows on theme switch
- [ ] A1-1 Waybar keyboard layout
- [ ] A1-2 Theme-aware wallpaper menu on `Mod+W`
- [ ] A1-3 Live wallpapers
- [ ] A1-4 Scissors-style screenshot tool on `Mod+Shift+S`
- [ ] A2-1 Ash interface animations
- [ ] A2-2 Chibi Lain companion
- [ ] A2-3 Optimization and cleanup

### Work log

- 2026-12-24: plan created from the user's AshOS and Ash Theme notes; captured
  the urgent Control Center bug, wallpaper/live-wallpaper requirements,
  Waybar keyboard layout, screenshot utility, Ash animations/Chibi Lain and
  low-end optimization. Cross-plan order recorded in `.ai/ROADMAP.md`; no
  implementation started yet.
- 2026-12-25: A0-1 fixed. Root causes confirmed in an isolated harness and
  from session/journal evidence: closing via the compositor left a hidden
  `qs` process whose watcher reload re-showed its old `FloatingWindow` on the
  next `Theme.qml` write, and concurrent launcher invocations before the first
  window mapped spawned multiple processes. `shell.qml` now quits on
  `FloatingWindow.closed`; `scripts/control-center` serializes check-and-launch
  with a per-user runtime `flock` inherited by `qs` and waits/focuses an
  existing window. Verified in the harness and live via Personalization
  Mac<->Ash and reset with one process/window/PID/window ID, section 5
  preserved across reloads, single lock holder, compositor close exiting,
  immediate/concurrent/workspace launches, clean Ash restore and all checks;
  waiting for user evaluation before the next plan point.
