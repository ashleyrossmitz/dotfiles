# AshOS improvement plan

Updated: 2027-01-01
Source: user's Obsidian notes for AshOS tasks and the Ash theme reference
(`AshOS` and `Ash Theme`, captured 2026-12-23).

Current statuses, priorities and the global task order are tracked in
`.ai/ROADMAP.md` (`Current Snapshot`, `Active plan order`). This document
defines the AshOS task requirements, acceptance criteria, technical
constraints and local dependencies.

## Goal

Deliver the cross-theme and Ash-theme requests from the notes: add a
theme-aware wallpaper switcher and live wallpapers, show the keyboard layout
in Waybar, build the `Mod+Shift+S`
scissors-style screenshot tool, add animations and a small Chibi Lain
companion to Ash, and clean up/optimize the system for low-end hardware.

Keep the repository's layered architecture, transactional personalization
writes and rollback, English-only content, and the Ash identity: the palette
from the user's Ash Theme reference, sharp geometry and minimalism.

## Captured requirements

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

## Tasks and acceptance criteria

| ID | Task | Requirements and acceptance criteria |
| --- | --- | --- |
| A1-1 | Waybar keyboard layout | Show the active niri keyboard layout (compact `US`/`RU` indicator with readable state) in Waybar for both separated and unified bars; update immediately on layout switch via niri JSON/event data, styled by the active theme; add the needed backend/script and checks. |
| A1-2 | Theme-aware wallpaper menu on `Mod+W` | `Mod+W` opens a visual wallpaper menu with thumbnails, active-theme catalog, per-theme pinned/selected wallpaper and fit controls; applying a wallpaper goes through the transactional Personalization backend; reassign the current `Mod+W` tabbed-column binding to a free key and update docs/hotkey overlay; works with existing static wallpapers and needs no new packages. |
| A1-3 | Live wallpapers | Add animated/video/GIF wallpaper playback (formats and engine chosen after a dependency/permission review) integrated with the A1-2 catalog, pins and menu; pause/limit resource use when locked, hidden or disabled; provide a static fallback and clear error when the engine is unavailable; state remains transactional and documented. |
| A1-4 | Scissors-style screenshot tool on `Mod+Shift+S` | Open a selection overlay, drag a region with the mouse, show a bottom toolbar, copy on `Ctrl+C` or button click, save to `~/Pictures/Screenshots/` or a chosen in-app folder, cancel with Escape; choose the capture/clipboard backend after a spike (niri screenshot IPC/portal + Quickshell, or approved package); keep existing Print bindings; include the screenshot animation hook. |
| A2-1 | Ash interface animations | Add validated animation tokens and restrained motion to Ash's Control Center, Waybar/launcher feedback, screenshot result and other selected surfaces; use the existing `Theme` foundation rather than per-theme QML trees; preserve sharp Ash geometry/palette; provide disable/reduced-motion behavior; treat the resulting Ash baseline change as deliberate and verified. |
| A2-2 | Chibi Lain companion | Add a small, lightweight Chibi Lain that can sit on the Waybar or a window with idle animation; original/user-provided asset with clear license, optional and easy to disable, never steals input or disrupts tiling; measure idle cost and keep a static fallback. |
| A2-3 | Optimization and cleanup | Audit services, QML pages, scripts, assets, profiles and generated duplication; measure startup/idle CPU/RAM and process count on this VM; remove dead files/code, avoid unnecessary warm-ups and background work, keep animations/live wallpapers lazy; verify all checks and low-end behavior. No package removals, installs or sudo without permission. |

## Local dependencies and open choices

- **A1-1:** use niri's JSON layout data instead of parsing human-readable text
  where possible; decide whether the indicator also replaces the lock-screen
  parser's text parsing later.
- **A1-2:** the existing `Mod+W` binding is
  `toggle-column-tabbed-display`; choose a non-conflicting replacement.
  Theme catalogs and pins need a state schema extension validated by
  `scripts/personalization validate` and rollback tests.
- **A1-3 depends on A1-2:** live wallpapers integrate with the A1-2 catalog,
  pins and menu. Live playback likely needs a compositor-friendly engine; do
  not install packages without explicit permission. Keep static wallpapers
  fully functional when the live engine is absent.
- **A1-4:** niri 26.04 already has `niri msg action screenshot`/`screenshot-screen`
  (clipboard + disk path) and Quickshell is available, but no `grim`, `slurp`,
  `wl-copy` or `swappy` is installed. Run a small backend spike before coding
  the overlay; adding a package needs permission.
- **A2-2:** choose an original or user-provided Chibi Lain asset; record its
  license/source and do not download an unlicensed third-party asset.
- **Performance:** live wallpapers and animations are optional heavy paths.
  Every task defines its cost and fallback; A2-3 is the dedicated measured
  optimization pass.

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
