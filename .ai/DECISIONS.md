# Decision log (ADR)

Entries are only appended; old ones are not edited. Format: date, decision,
why, rejected options. Entries before 2026-12-12 were reconstructed from
`git log` and the current code; exact discussions were not preserved.

## 2026-12-07 — Base stack: niri + waybar + stow

**Decision:** niri as the Wayland compositor, waybar as the panel, fish as the
shell, alacritty as the terminal, configs via GNU Stow.
**Why:** a minimal stack without a display manager; configs remain ordinary
files and are versioned in git.
**Alternatives:** not recorded in history.

## 2026-12-07 — Shared palette and terminal ANSI colors

**Decision:** introduce a shared palette, configure Alacritty ANSI slots, the
niri focus ring color and terminal transparency.
**Why:** a consistent look instead of scattered colors in every config.
**Alternatives:** not recorded in history.

## 2026-12-09 — Departure Mono globally via Fontconfig

**Decision:** include the font in `assets`, add a Fontconfig `prepend` +
`binding="strong"` rule for all patterns, remove duplicate GTK settings.
**Why:** the font should be the same in all applications, including GTK,
Electron and browsers; original families remain a fallback for missing glyphs.
GTK still reads the family from Fontconfig and the size from system settings.
**Rejected:** repeating the family in every application and in GTK CSS —
duplication and conflicts with widget fonts.

## 2026-12-09 — gtklock instead of swaylock, local module

**Decision:** use gtklock with a palette-based theme and a local C module that
shows the user and the niri layout; the module is installed to
`/usr/lib/gtklock` and loaded by name.
**Why:** a themed lock screen with useful information was needed; the system
path makes the config portable between users.
**Rejected:** swaylock (the previous option), keeping the module in the home
directory with an absolute path in the config.

## 2026-12-10 — stow with `--no-folding`

**Decision:** always deploy packages with `--no-folding`.
**Why:** on a clean system folding can replace `~/.local` or `~/Pictures` with
symlinks into the repository; `--no-folding` creates links only to files.
**Rejected:** plain stow without the flag — risk of breaking the `~`
structure.

## 2026-12-10 — Font and wallpapers in a separate `assets` package

**Decision:** keep Departure Mono, the OFL license and wallpapers in `assets`,
deploy with a separate stow command.
**Why:** a fresh checkout does not require manual downloads; the third-party
font license sits next to the font; wallpapers do not mix with configs.
**Rejected:** downloading the font and wallpapers manually during
installation.

## 2026-12-10 — Structure the niri config and remove hardcoding

**Decision:** split `config.kdl` into INPUT, LAYOUT, STARTUP, WINDOW RULES,
KEYBINDINGS sections; build the wallpaper path via `$HOME`.
**Why:** the config is readable and portable between machines; there is no
`/home/<user>/...` path.
**Rejected:** keeping the template boilerplate and the absolute path.

## 2026-12-10 — Waybar calendar as a separate binary

**Decision:** clicking the clock runs `scripts/calendar-popup`, which builds
the GTK 3 / gtk-layer-shell binary into the cache if needed and runs it.
**Why:** no permanent process is needed; the binary does not enter git; it is
built only when the source changes.
**Rejected:** keeping the calendar in Python/a script or committing the
binary — not recorded in history.

## 2026-12-11 — Palette and synchronization check

**Decision:** keep colors in a shared file, use them in native configs and add
`scripts/palette-check` that looks for discrepancies.
**Why:** configs remain readable and do not require a generator; the check
catches forgotten hex values and wrong roles.
**Rejected:** generating configs from templates at this stage — unnecessary
complexity for the current project size.

## 2026-12-11 — VSCodium theme `Ash` as a local extension

**Decision:** keep the theme in `modules/ash-theme/theme`, build a VSIX with
the `install-theme` script and install via `codium --install-extension`.
**Why:** no marketplace is needed; the theme is versioned with the dotfiles
and checked by the palette.
**Rejected:** manual VSIX installation or a theme only in user settings.

## 2026-12-11 — fish starts niri-session, no display manager

**Decision:** on TTY1, a fish login session with empty `WAYLAND_DISPLAY` and
`NIRI_AUTOSTART` runs `exec niri-session`.
**Why:** minimal startup without greetd/lightdm; the systemd user service
receives the environment and D-Bus.
**Rejected:** a separate display manager — not used in the current
configuration.

## 2026-12-12 — Split the repository into layers

**Decision:** `configs/` — stow packages, `assets/` — a separate stow package,
`modules/` — extension sources, `scripts/` — utilities, `packages/` —
dependency lists.
**Why:** configs, code, themes and installation do not mix; stow does not
install sources or scripts.
**Rejected:** a flat structure where everything sits together and stow tries
to deploy extra files.

## 2026-12-12 — Package lists from pacman

**Decision:** generate `packages/packages.txt` via `pacman -Qqen`,
`aur-packages.txt` via `pacman -Qqem`, maintain `optional-packages.txt`
manually.
**Why:** the lists reflect what is actually explicitly installed; environment
recovery does not depend on memory.
**Rejected:** a single manual list — quickly drifts from the system.

## 2026-12-12 — Separate building and installing the gtklock module

**Decision:** `make` builds the module as a user, `make install` only installs
the already built file; `make uninstall` was added.
**Why:** compiling as root is undesirable; installation is predictable.
**Rejected:** a single target that builds and installs via sudo.

## 2026-12-12 — `palette.toml` as source, `PALETTE.md` as documentation

**Decision:** store color values in TOML (`[colors]`, `[ansi.<slot>]`), keep
Markdown as the description; `palette-check` reads TOML and compares the
documentation tables.
**Why:** programs can read the palette via `tomllib` without parsing Markdown;
the documentation stays human-friendly and is checked for discrepancies.
**Rejected:** Markdown as the only source — fragile parsing and mixing data
with documentation.

## 2026-12-12 — Replace missing dependencies with installed ones

**Decision:** do not install new packages; bring the configs in line with the
current environment:
- `mimeapps.list`: `zen.desktop` → `firefox.desktop`;
- Fuzzel: `Papirus-Dark` → `Adwaita` (inherits `hicolor`);
- Niri: remove the `XF86MonBrightness*` binds (no `brightnessctl` and no
  `/sys/class/backlight`);
- Waybar: remove the `power-profiles-daemon` module.
**Why:** configs must reference programs that are actually available; this VM
has no backlight, and Firefox is already installed and covers browsing.
**Rejected:** install `brightnessctl`, `power-profiles-daemon`,
`papirus-icon-theme` and Zen Browser (option 1) — can return if suitable
hardware appears or Zen is specifically required.

## 2026-12-12 — `.ai/` is stored locally

**Decision:** create `.ai/` for agent memory, add `.ai/` to `.gitignore` and
do not commit it.
**Why:** by the user's choice, the memory should not enter the public
repository; it is needed for local sessions.
**Rejected:** versioning `.ai/` in git — then the memory would be available on
other machines but would become part of the public repository.
**Status:** superseded by the decision below.

## 2026-12-12 — Version `.ai/` in git

**Decision:** remove `.ai/` from `.gitignore`, add the memory files to git and
commit them together with project changes.
**Why:** the user decided that the memory should travel with the repository
and be available on other machines; there are no secrets in `.ai/`.
**Rejected:** local storage (the previous decision) — memory is lost on clone
and on another machine.

## 2026-12-12 — `install.sh` is not created yet

**Decision:** do not add an installer while the README documents the manual
procedure (stow, chsh, fc-cache, module builds).
**Why:** dependencies, profiles and checks need to stabilize first; a
premature installer would lock in current assumptions.
**Rejected:** create the installer now — deferred to a separate task.
**Status:** superseded by the 2026-12-13 decision below.

## 2026-12-12 — Unified `scripts/check` and GitHub Actions

**Decision:** collect palette, TOML/JSON, syntax and module build checks in
`scripts/check`; run the same script in GitHub Actions on `archlinux:latest`
on pushes to `main` and pull requests.
**Why:** one command for local work and CI eliminates divergence between
checks; the Arch container matches the target system and contains the same GTK
packages.
**Rejected:** keeping separate commands and running them manually — easy to
forget; an Ubuntu runner with `apt` — a different set of packages and
versions.

## 2026-12-13 — Package profiles and `auto` for VirtualBox

**Decision:** the installer reads `packages/profiles/*.txt`, not the
`packages.txt`/`aur-packages.txt` snapshots. Profiles compose: `desktop` =
`core` + `desktop`, `vm`/`laptop` = `desktop` + their own profile; `optional`
and `optional-aur` are enabled via `--with optional`. `auto` selects `vm` only
when `systemd-detect-virt` = `oracle` (VirtualBox), otherwise `desktop`.
**Why:** snapshots reflect a specific machine, including the kernel,
bootloader and firmware; profiles describe an intentional set and travel
between machines. `vm.txt` contains `virtualbox-guest-utils`, so it cannot be
applied automatically to KVM/QEMU.
**Rejected:** installing packages from `packages.txt` — pulls in
hardware-dependent packages; `auto` = any VM — wrong guest packages; always
selecting `desktop` — loses guest additions on the current VM.

## 2026-12-13 — Idempotent `install.sh` with stages and conflict backup

**Decision:** add `install.sh` with the stages `packages`, `aur`, `stow`,
`shell`, `fonts`, `modules`, `theme`, `verify`; `--dry-run`, `--skip`,
`--backup-conflicts`, `--uninstall`, `--verify-only`, `--yes`. stow runs with
`--no-folding --restow`; conflicts stop the installation by default, backups
go to `~/.local/state/dotfiles/backups/`. The script refuses to run as root,
calls `sudo` only for pacman and module installation, writes a log and holds a
lock. `--uninstall` does not remove packages or change the shell.
**Why:** a repeated run after `git pull` should be safe; stages allow fixing
individual parts; the backup provides a way out without `stow --adopt`.
**Rejected:** `stow --adopt` — moves user files into the repository; a single
monolithic script without `--dry-run`/`--skip` — hard to test and dangerous on
a live system.

## 2026-12-13 — AUR helper is a prerequisite, not an installer task

**Decision:** `yay` or `paru` must be installed in advance; `install.sh` checks
the helper and uses it for `waybar-git` (required for `desktop`) and
`vscodium-bin` (only with `--with optional`). In dry-run a missing helper is a
warning; in a real run it is an error.
**Why:** building an AUR helper requires `base-devel`, network access and
separate trust in the PKGBUILD; the installer should not silently build a tool
that then runs as the user.
**Rejected:** automatically building `yay` via `makepkg` — extra
responsibility and complexity; installing `waybar` instead of `waybar-git` —
the config is designed for the git version.

## 2026-12-13 — `fish_variables` is not deployed via stow

**Decision:** add `configs/fish/.stow-local-ignore` with `fish_variables` and
do not commit that file. On the current machine the existing link was replaced
with a regular file preserving its contents.
**Why:** `fish_variables` is machine state for fish; with a symlink fish would
write it into the repository, and a fresh clone has no such file, so behavior
would differ. Ignoring it makes the installation consistent.
**Rejected:** keep the symlink — state leaks into the working tree and falls
under `git clean`; commit the file — machine variables in a public repository.

## 2026-12-13 — Installer output in English only

**Decision:** all user messages of `install.sh`, `scripts/check`,
`scripts/palette-check` and `modules/ash-theme/install-theme` are in English;
`scripts/check` forbids non-ASCII in `install.sh`, `scripts/check` and
`install-theme`.
**Why:** the built-in VGA font that the TTY uses by default has no Cyrillic,
and Russian headings were rendered corrupted; English ASCII reads the same
before niri starts and in the terminal.
**Rejected:** install a Cyrillic console font and configure `/etc/vconsole.conf`
— that is a system setting outside the dotfiles, and the installer
intentionally does not touch boot or system files; translate only part of the
messages — the problem would remain.

## 2026-12-13 — Control Center on Quickshell + QML, singleton services

**Decision:** write the Control Center in Quickshell 0.3 + QML. Split the code
into a UI Layer (`ui/`), a Service Layer (`services/`) and a System Layer.
Services are QML singletons in the Quickshell process: native
`Quickshell.Networking`, `Quickshell.Services.Pipewire` and
`Quickshell.Bluetooth` for system integrations, `DisplayService` over niri JSON
IPC, `SystemService` reads `/etc/os-release` and `/proc`. The UI does not call
`nmcli`, `pactl`, `wpctl` or `niri msg` and does not parse their output.
**Why:** native Quickshell modules already talk to NetworkManager, PipeWire and
BlueZ over D-Bus; separate daemons would add IPC and debugging without benefit
for the MVP. The "UI → service → system" boundary is preserved, and services
can later be moved to D-Bus without changing pages.
**Rejected:** separate D-Bus daemons at the first stage — too much code; system
commands directly in QML pages — violates the boundary and duplicates logic.

## 2026-12-13 — Control Center: single instance and closing with Esc

**Decision:** `Mod+S` runs `scripts/control-center`. The script looks for
the `Ash Control Center` window via `niri msg --json windows`, focuses it, and
launches `qs -c control-center` if it is absent. `Esc` calls `Qt.quit()`.
**Why:** `qs -n` left stale runtime records after exit and blocked a new window
("An instance is already running"); without `-n` duplicates are possible, so
checking the window via niri IPC is more reliable than the Quickshell flag.
Terminating the process on `Esc` does not keep an invisible window and
guarantees fresh data on the next open.
**Rejected:** `qs -n` — stale state; hiding the window instead of quitting —
would require separate IPC to show it again.

## 2026-12-14 — Control Center: audio via the native PipeWire API

**Decision:** audio in the Control Center works through
`Quickshell.Services.Pipewire` in `AudioService`; the page only displays service
properties and calls its methods. The device list is filtered by audio nodes
without streams, the default output/input comes from
`Pipewire.defaultAudioSink/Source`, device selection goes through
`Pipewire.preferredDefaultAudioSink/Source`, volume and mute through
`node.audio`. Current default nodes are held in `PwObjectTracker`.
**Why:** the native service already receives PipeWire state and changes it
without spawning processes or parsing text output. `PwObjectTracker` is
required: without binding, `PwNode` stays `ready=false` and
`audio.volume/muted/volumes` are empty, even though the node name and
description are available. Volume is limited to 0–100%, as in the niri binds
(`wpctl ... -l 1.0`).
**Rejected:** calling `wpctl`/`pactl` from QML or the service — violates the
UI → service → system boundary and depends on a text format; a separate D-Bus
daemon for audio — an extra process at this stage.

## 2026-12-14 — Control Center: network via `Quickshell.Networking`

**Decision:** `NetworkService` works through `Quickshell.Networking`: devices
and networks come from `Networking.devices`, Ethernet connects and disconnects
via `Network.connect()/disconnect()`, Wi-Fi is enabled via
`Networking.wifiEnabled`, the network list via `WifiDevice.scannerEnabled`.
The password is requested immediately for new WPA-PSK/WPA2-PSK/SAE networks,
and for saved ones after `connectionFailed` with `NoSecrets` or
`WifiClientDisconnected` (a wrong password arrives as a supplicant
disconnect), after which it is passed to `WifiNetwork.connectWithPsk()`; open
and saved networks connect via `connect()`. The page does not import
NetworkManager and does not parse `nmcli`. `ControlCenterContent` calls
`NetworkService.warmUp()` at startup because the NetworkManager backend is
created lazily on the first access to the singleton, and without warming up the
page is empty for the first few seconds. Scanning is enabled for the lifetime
of the page and disabled when leaving it.
**Why:** the native module already talks to NetworkManager over D-Bus; lazy
initialization explains the empty device list on first open, and constant
Wi-Fi scanning without an open page wastes radio and battery. Requesting the
password immediately for new networks avoids a guaranteed failed attempt
without secrets; for saved networks the password is requested only after an
error, so working profiles are not asked again. `WifiClientDisconnected` was
added because NetworkManager reports a wrong PSK exactly that way.
**Rejected:** `nmcli` calls from the UI or service — fragile text format and a
layer violation; a separate D-Bus daemon — an extra process; constant Wi-Fi
scanning — background wakeups; automatically enabling
`Networking.connectivityCheckEnabled` when *Check* is pressed — silently
changes a system setting. The connectivity check may return the same result,
so the button shows "Checking…" during the request.

## 2026-12-15 — Control Center: display via niri IPC

**Decision:** `DisplayService` obtains monitors and modes with
`niri msg --json outputs`, parses the JSON in the QML service and applies
resolution, refresh rate, scale, orientation and VRR via `niri msg output`.
The *Display* page does not call `niri msg`; it calls service methods.
Resolutions are grouped by `width × height`; the refresh rate is selected from
the modes of the current resolution; when the resolution changes, the current
refresh rate is kept if available, otherwise the recommended mode is used.
The resolution list scrolls inside the card with a height limit. Changes are
temporary and last until niri restarts or the configuration is reloaded — this
is stated explicitly on the page.
**Why:** niri IPC is the only available source of monitor and mode data; it
already provides everything needed, including the recommended mode and VRR.
Temporary changes are safe: they do not rewrite `config.kdl` and cannot break
the config on error. Grouping by resolution mirrors the familiar
"resolution → refresh rate" choice and does not show dozens of duplicates.
**Rejected:** editing `config.kdl` from QML — risk of corrupting the config and
complex idempotent writing; `niri msg` calls from the UI — layer violation;
`wlr-randr` — an extra dependency when niri manages outputs itself; persistent
application of settings — niri provides no such API other than the config.

## 2026-12-15 — Control Center: interactive monitor arrangement

**Decision:** the output diagram is always visible above the *Display* page
settings. Monitors are drawn in logical coordinates from
`niri msg --json outputs` with a shared scale; dragging changes only the draft
position, and the *Apply* button sequentially sends
`niri msg output <OUTPUT> position set <X> <Y>` for changed outputs. Dragging
snaps to the edges of other monitors within 12 screen pixels. Clicking a
monitor selects it: the selected one is outlined with an accent border, its
settings are shown below, and its number matches the diagram. The *Identify*
button shows large numbers on each monitor for 2.2 seconds: the service keeps
an `identifying` flag, and `DisplayIdentifyOverlay` creates full-screen
`PanelWindow`s on the output screens without taking focus.
**Why:** a Windows-like diagram makes the relative position of outputs clear
without guessing from coordinates. An explicit *Apply* button protects against
accidental moves and sends all positions in one action instead of dozens of
commands during dragging. Settings only for the selected monitor avoid
duplicated cards and mirror the familiar Windows flow.
**Rejected:** applying the position immediately on mouse release — no control
over the moment of change and extra layout rebuilds; opening the diagram in a
separate window or behind a button — contradicts the requirement for an
always-visible diagram; forbidding monitor overlap in the UI — niri decides how
to handle intersections, and a strict check would complicate dragging.

## 2026-12-16 — Control Center: English-only UI

**Decision:** all Control Center user-facing text and all new documentation,
code comments and commit messages are English. The UI no longer contains
Russian strings; technical names and commands were already English.
**Why:** one language for the interface and the project records avoids mixed
terminology and makes the UI consistent with the README and installer output.
**Rejected:** keeping Russian UI labels with English technical terms — the
result was inconsistent and hard to scan; translating only part of the
service strings — error and empty states would remain Russian.

## 2026-12-16 — Repository language: English everywhere except chat

**Decision:** every repository artifact — UI strings, code comments, commit
messages, README, `.ai` documentation, palette documentation and other files —
is written in English. Conversation in the OpenCode chat stays Russian.
**Why:** the user clarified that English applies everywhere outside this chat;
a single repository language keeps the docs, UI and history consistent.
**Rejected:** English only in the Control Center while historical docs stayed
Russian — mixed-language records are harder to search and maintain.

## 2026-12-16 — Control Center: square controls

**Decision:** all Control Center corners are sharp: `Theme.radius` and
`Theme.radiusSmall` are 0, and components do not hard-code non-zero radii.
**Why:** the Ash system theme is square (`fuzzel`, `gtklock`, `nwg-bar` use
`border-radius: 0`); matching it makes the Control Center feel native.
**Rejected:** keeping 12/8 px card and button radii or rounding only large
surfaces — the interface would still look different from the rest of the
system.

## 2026-12-17 — Personalization: Python backend with transactional applies

**Decision:** the *Personalization* page is a normal Control Center page backed
by `scripts/personalization` (Python standard library) and the modules
`personalization_lib.py`, `personalization_palette.py` and
`personalization_cursor.py`. `PersonalizationService` is a QML singleton that
calls the CLI through `Process`; pages only display state and call service
methods. State is stored in `~/.config/ash/personalization.json`. Built-in
presets come from `palettes/*.toml` and `themes/<id>/theme.toml` in the repo;
user presets in `~/.config/ash/palettes/` and `~/.config/ash/themes/` override
by id. Palette and font changes rewrite all tracked config files (and
`Theme.qml`) in one transaction; any error or `scripts/palette-check` failure
restores every touched file byte-for-byte.
**Why:** keeping filesystem mutation and system tools out of QML matches the
existing UI → service → system boundary and makes multi-file changes testable
outside Quickshell. One transaction prevents a half-rewritten palette or
inconsistent Fontconfig state. User preset directories allow custom themes
without editing the repository.
**Rejected:** rewriting configs in QML/JavaScript — duplicates the backend
boundary and is hard to test; generating configs from the palette instead of
native files — conflicts with the documented native-config rule; separate
long-running daemon — unnecessary for infrequent actions.

## 2026-12-17 — Theme manifests and the Ash reset target

**Decision:** themes are TOML manifests with `name`, `description`, `palette`,
`font`, `wallpaper`, `cursor`, `cursor_size` and optional `fit`. Applying a
theme runs palette, font, cursor include, wallpaper and fit together. The
`Ash` theme (`themes/ash/theme.toml`) and `ash` palette
(`palettes/ash.toml`) are the reset target: warm parchment/dusty rose on dark
plum, Departure Mono, the lain wallpaper, Adwaita cursor, 24 px and fill fit.
Reset keeps imported wallpapers and user presets on disk. Wallpaper fit modes
are `fill`, `fit`, `stretch`, `center` and `tile`; cursor size presets are 24,
32 and 48 px, any valid size 8–128 is accepted by the backend.
**Why:** a complete theme is what a user expects to switch in one click, and
reset must always return to the recognizable Ash identity. Keeping custom
files untouched avoids data loss.
**Rejected:** reset deleting custom presets or imported wallpapers — destroys
user work; per-property theme files — a single manifest is easier to validate.

## 2026-12-17 — Wallpaper startup, import and the in-window picker

**Decision:** niri autostart runs `$HOME/dotfiles/scripts/personalization
wallpaper-start`, which reads the saved state and `exec`s `swaybg` with the
selected image and fit mode. Wallpaper changes restart `swaybg` from the
backend. Importing copies PNG/JPEG/WebP/BMP/GIF files into
`~/.local/share/ash/wallpapers/` (deduplicating identical files and suffixing
name collisions) and applies the result. The import picker is a QML overlay
inside the Control Center using `Qt.labs.folderlistmodel` (`FolderListModel`)
with Up/Pictures/Wallpapers/Home navigation, type filtering, a selected-image
preview and double-click / Use wallpaper confirmation.
**Why:** wallpaper startup must reflect saved state without duplicating path
logic in `config.kdl`; copying imports makes wallpapers survive moves of the
source file. `QtQuick.Dialogs.FileDialog` was verified not to function under
Quickshell/niri in this environment, while the in-window picker works
reliably, needs no extra packages and stays consistent with the theme.
**Rejected:** `zenity` or portal file dialogs — extra dependency or broken in
this session; absolute wallpaper paths in `config.kdl` — machine state and
breaks Asset stow layout.

## 2026-12-17 — Cursor theme via optional niri include and rendered previews

**Decision:** cursor theme and size are written to
`~/.config/ash/cursor.kdl` as a `cursor { xcursor-theme "..."; xcursor-size N; }`
block, loaded by niri through `include optional=true
"~/.config/ash/cursor.kdl"`. The backend reloads niri config and sets the GTK
cursor via `gsettings`. Cursor previews are parsed directly from Xcursor files
by `personalization_cursor.py`, choosing the largest default arrow image,
compositing it over a checkerboard and caching a PNG in
`~/.cache/ash/cursors/`.
**Why:** an optional include keeps niri valid even when the file is absent,
and avoids rewriting `config.kdl`. Rendering previews from Xcursor data needs
only the Python standard library (no Pillow or ImageMagick), works for every
installed theme and shows light and dark cursors clearly.
**Rejected:** rewriting the main niri config from QML — risky and hard to keep
idempotent; external image tools — not installed; skipping previews — fails
the requirement to preview the cursor selection.

## 2026-12-17 — Font switching keeps the global Fontconfig override

**Decision:** font switching rewrites the selected family in the tracked
configs, `Theme.qml` and the Fontconfig prepend rule, then validates the
family with `fc-list`. The Fontconfig rule stays a global `prepend` with
`binding="strong"` and its comments are font-agnostic. Departure Mono remains
the default and the reset target.
**Why:** the repository's core guarantee is one font across applications even
when an app requests another family; making the rule generic preserves that
while allowing the user to choose any monospace family shown in the UI.
**Rejected:** removing the global rule so apps choose fonts independently —
breaks the consistent Ash look; per-app font overrides without Fontconfig —
leaves GTK/browser/Electron surfaces unchanged.

## 2026-12-17 — Live theme updates and hot reload

**Decision:** `Theme.qml` color properties and `fontFamily` are writable
properties instead of `readonly`; `PersonalizationService` updates them from
the JSON action result. Because palette/font apply also rewrites `Theme.qml`
on disk, Quickshell's file watcher reloads the running configuration; the
same Control Center window survives the reload and keeps its state.
**Why:** updates appear immediately without restarting the Control Center,
and `Theme.qml` remains the checked repository source of truth for the active
palette. Keeping the window avoids losing the user's current page and focus.
**Rejected:** closing/relaunching the Control Center after every apply —
disruptive and unnecessary with writable properties plus hot reload.

## 2026-12-17 — Built-in preset validation without runtime dependencies

**Decision:** `scripts/personalization validate` validates built-in palette
TOML and theme manifests (required keys, fit values, cursor size range,
references to built-in palettes and wallpapers). It does not require installed
fonts or cursor themes. `scripts/check` runs it and additionally parses
`palettes/*.toml`, `themes/*/theme.toml` and the personalization Python
modules.
**Why:** CI runs in a minimal Arch container without fonts or cursor themes;
validation must still catch malformed presets and broken references there.
**Rejected:** making `validate` call `fc-list`/cursor discovery — would fail
in CI for environmental reasons rather than repository errors; checking only
in the live Control Center — regressions would reach `main`.

## 2026-12-18 — Keep the selected Control Center section across hot reload

**Decision:** `ControlCenterContent` stores `currentIndex` in a
`PersistentProperties` object with `reloadableId: "controlCenterNavigation"`
and exposes it through a property alias. `PersistentProperties` implements
Quickshell's reload protocol and restores the property when the configuration
reloads.
**Why:** rewriting `Theme.qml` during a Personalization apply triggers
Quickshell's file watcher and reloads the whole configuration tree. Without
persistent state the new tree started at index 0 (System), so every change in
Personalization kicked the user out of that page. The window itself already
survived reload, and the section now does too; a fresh Quickshell process still
starts on System.
**Rejected:** disabling `watchFiles` — loses QML hot reload and dev feedback;
writing section state to a user config file — unnecessary for an in-process
reload and would make fresh launches restore an old page.

## 2026-12-18 — Restart Pango helpers to reload Fontconfig

**Decision:** font and theme applies (including reset) restart a running
Waybar and mako after writing configs: stop them with `pkill -TERM`, wait for
exit, then start `waybar`/`mako` through `niri msg action spawn -- <name>`
with a detached `Popen` fallback. Palette applies keep using Waybar
`SIGUSR2`, `makoctl reload` and niri config reload. Helpers that were not
running are not started.
**Why:** Pango and Fontconfig load `fonts.conf` once per process. Reloading
CSS or mako config in an existing process kept the old `prepend` +
`binding="strong"` family, so the bar and notifications stayed on the previous
font after switching in Personalization. A restart makes the new rule take
effect immediately while preserving the global Fontconfig guarantee.
**Rejected:** removing the global Fontconfig override or weakening its binding
— breaks the consistent Ash look; only sending reload signals — does not
refresh Fontconfig in running Pango processes; asking the user to restart the
bar/notifications manually — leaves a core UI surface on the wrong font.

## 2026-12-20 — Built-in Mac theme and reusable style tokens

**Decision:** add a second built-in theme, `Mac`, selected the same way as
every other theme (`themes/mac/theme.toml` + `palettes/mac.toml`), and back
it with a reusable style-token system rather than Mac-specific QML branches.
Theme manifests gain an optional `[style]` table (31 tokens covering radii,
border widths, shadows, blur, surface/window/terminal/overlay opacity,
section spacing, padding, row height, sidebar width, animation durations,
title size, pill controls, monochrome icons, notification geometry and
calendar padding). Ash omits `[style]`; the schema defaults are the original
Ash values (square corners, opaque surfaces, no shadow/blur, no pill
controls, no monochrome icons), so Ash renders byte-identically to the
previous look. `scripts/personalization_style.py` validates and renders
tokens into `BEGIN/END theme-style` marker blocks in native configs (niri,
Alacritty, Fuzzel, mako, Waybar/nwg-bar/gtklock CSS, Waybar calendar,
`Theme.qml`). Palette applies re-render the active style with the new colors;
font applies preserve the style; theme applies write palette, font and style
together; reset applies Ash.
**Why:** the Mac look needs coordinated changes across every surface
(rounded window/panels/buttons, translucent layered surfaces, blurred
backdrop, diffuse shadows, thin low-contrast borders, compact pill controls,
monochrome icons, Inter typography, spacing and subtle animations).
Duplicating conditional logic in every QML component and config would be
fragile and would make future themes harder; marker blocks keep configs
native and readable while remaining validated and transactional. Style
defaults equal to Ash preserve the project identity and reset target exactly.
**Rejected:** hard-coded Mac flags/branches in QML and configs — duplicated
state and divergent behavior; generating entire config files from Python —
loses native readability and manual editing; changing the overlay default
from the original 0.55 scrim value — WallpaperPicker already used black at
0.55 opacity, so keeping 0.55 preserves the Ash look while Mac overrides to
0.38. `Theme.accentText` (`fg` for pill themes, `bg` for Ash) keeps both
accent-button palettes legible. `shell.qml` uses a transparent window with a
rounded backdrop, blur region, mask and thin border overlay when
`windowRadius > 0`; `Sidebar` uses matching per-corner radii.

## 2026-12-20 — Bundle Inter as the SF Pro-style Mac typeface

**Decision:** bundle Inter 4.1 static faces (`Regular`, `Medium`,
`SemiBold`, `Bold`) under `assets/.local/share/fonts/` with the SIL OFL 1.1
license in `assets/.local/share/licenses/Inter/LICENSE.txt`; install via the
existing `assets` stow package and `fc-cache -f`. The Mac theme selects
family `Inter` with multiple weights; Personalization lists installed
monospace families plus the bundled Inter family and the active font.
**Why:** the Mac theme calls for SF Pro-style typography; Inter is an
OFL-licensed close substitute and bundling static weights avoids a download
or extra package at install time while covering regular, medium, semibold
and bold UI text. Keeping it in `assets` reuses the existing stow package,
font cache refresh and Fontconfig precedence; applying a font/theme still
restarts running Waybar and mako so they re-read the font immediately.
**Rejected:** downloading SF Pro or Inter at install time — network
dependency and licensing ambiguity; adding a system package for Inter —
requires a package not present everywhere and adds dependencies; variable
font only — static weights are more predictable across Pango, Qt and
terminal/editor renderers.

## 2026-12-21 — Pause QML file watching during theme applies

**Decision:** `PersonalizationService.runAction()` pauses Quickshell's file
watcher (`Quickshell.watchFiles = false`) before actions that rewrite
`Theme.qml` (theme, palette, font and reset), restores it when the action
process exits or fails to start, applies the JSON result to the live writable
`Theme` properties, and schedules one `Quickshell.reload(false)` after a
successful action. Non-theme actions leave watching enabled. The pause is per
action, not a global disable of QML hot reload for external edits.
**Why:** rewriting `Theme.qml` in the first part of an apply triggered a
Quickshell hot reload while the QML `Process` running the Python backend was
still active; destroying the old tree killed the backend before it restarted
`swaybg` and the helpers, leaving the old wallpaper visible and risking a
half-applied transaction. Pausing the watcher keeps the transaction and the
post-commit `swaybg`/Waybar/mako restarts alive; the explicit reload after
success refreshes Quickshell's file-scanner baseline and restores hot reload.
Restoring the watcher on error preserves the backend's rollback and error
message.
**Rejected:** permanently disabling watching — loses normal QML hot reload;
launching a detached backend with a result-file polling protocol — extra
state and race handling; relying on hot reload mid-transaction or moving
post-commit effects into another detached helper — still leaves partial-state
reload races and duplicates process lifecycle logic.

## 2026-12-21 — Downloaded Mac wallpaper as the Mac theme default

**Decision:** move the downloaded macOS-style artwork into
`assets/Pictures/Wallpapers/mac-wallpaper.jpeg` and point
`themes/mac/theme.toml` at it, keeping `mac-graphite.png` in the set as an
alternative wallpaper. Document `mac-wallpaper.jpeg` as third-party artwork
under its copyright holder's terms rather than original project artwork.
**Why:** the Mac look should use the requested downloaded wallpaper by
default while preserving the earlier original wallpaper as a selectable
option and keeping all wallpaper references repo-relative and validated by
`scripts/personalization validate`.

## 2026-12-21 — Separate interface and monospace font roles

**Decision:** theme manifests gain an optional `mono_font` (defaulting to
`font`), and state/payload carry both `font` and `mono_font`. `font` drives
interface surfaces (Waybar, Fuzzel, nwg-bar, gtklock, mako, the calendar
popup, `Theme.qml`, VSCodium markdown/scm/workbench) and non-Mono Fontconfig
patterns. `mono_font` drives Alacritty, VSCodium editor/chat/terminal/debug/
notebook fields and Fontconfig `Mono`/`monospace` patterns. Mac sets
`font = "Inter"` and `mono_font = "JetBrainsMono Nerd Font Mono"`; Ash omits
it so both roles stay Departure Mono. When the roles are equal, Fontconfig
keeps the single prepend rule and VSCodium omits
`workbench.experimental.fontFamily`, so Ash output stays byte-identical to
the previous baseline. When they differ, Fontconfig prepends the mono family
for patterns mentioning `Mono` and prepends the UI family for patterns with no
`Mono` family (`qual="all" compare="not_contains"`), both with
`mode="prepend"` so original families remain fallback glyph sources. VSCodium
also receives `workbench.experimental.fontFamily = font`, which feeds
`--vscode-workbench-font-family` in the bundled VSCodium 1.143. Manual font
selection applies one family to both roles; only theme manifests keep them
separate. `sync_state` reads the interface role from `Theme.qml` and the mono
role from Alacritty.
**Why:** Unity of Ash stays intact with a single global font, while the Mac
theme needs proportional Inter in UI chrome and a monospace Nerd Font in
terminals/editors/code to fix uneven spacing and overlapping glyphs and to
make VSCodium's UI follow the theme.
**Rejected:** applying Inter globally in Mac — breaks terminal monospace
layout; applying a monospace family to Mac UI — wrong look for chrome;
duplicating per-theme config trees — conflicts with the token/marker
architecture and Ash byte-identical reset; only setting Alacritty/VSCodium
explicit fonts without Fontconfig routing — GTK/Electron/Qt apps would still
fall back to incorrect fonts.

## 2026-12-22 — UI font-size delta as a validated style token

**Decision:** add `font_size_delta` (`fontSizeDelta` in `Theme.qml`, int,
default 0, range 0..8) to the style schema and set it to 2 in the Mac theme.
Control Center text sizes go through `Theme.fontSize(base)` (rounds base and
adds the active delta); the page title keeps `Theme.titleSize`, and
`ThemePreview` scales miniature labels by the previewed theme's
`fontSizeDelta`. Fixed text containers and `PushButton` grow with the delta
to avoid clipping. Native renderers add the same delta in `Theme`-owned
writes: Waybar/nwg-bar/gtklock CSS in pixels, Fuzzel/mako/Waybar calendar in
points (0.75 × pixels), and VSCodium
`workbench.experimental.fontSize = 13 + delta` (key removed at 0). Style
blocks are still emitted only when tokens differ from Ash defaults, so at
delta 0 every generated file stays byte-identical to the previous Ash
baseline. `apply_style` owns the native size writes inside the shared
transaction; theme and font applies pass the active delta and palette/font
changes preserve it.
**Why:** the Mac reference asks for slightly larger interface text; one
validated token drives the Control Center, bar, launcher, notifications,
lock screen, calendar and editor UI consistently, including live reloads and
theme cards, without per-theme code paths or breaking the Ash reset.
**Rejected:** hard-coding larger sizes in Mac-only QML/CSS branches —
bypasses validation and drifts between surfaces; changing Qt/Wayland global
scale or font DPI — also enlarges terminals/code and changes tiling
geometry; scaling only QML — leaves native app chrome and VSCodium
inconsistent with the Control Center.

## 2026-12-23 — Fuzzel selection contrast via tinted style token

**Decision:** add `selection_tint` (`selectionTint` in `Theme.qml`, real,
default 0, range 0..0.5) to the style schema and set it to 0.45 in the Mac
theme. `apply_style` derives Fuzzel's `selection` RGB by mixing palette
`bg-alt` toward palette `accent` in sRGB and keeps the existing
opacity-derived selection alpha; the token is exposed in `Theme.qml`, the
state payload and `PersonalizationService`. `scripts/palette-check` reads
`selectionTint` from `Theme.qml` and verifies the blend, style validation
checks RGB and alpha, and palette applies re-render the style so the tint
survives palette changes. At 0 the derived color is `bg-alt`, so the Ash
baseline stays byte-identical.
**Why:** the Mac selected row used `bg-alt` (`#242426`) over the frosted
panel, roughly 1.1:1 contrast and almost invisible. A 45% accent blend gives
`#455f87` (~2.6:1 against `bg`), clearly distinguishing the selected row for
both pointer hover and keyboard selection while keeping selection text
readable (`fg` ~5.9:1, selection `match` ~3.5:1) and staying restrained and
palette-driven. The 0..0.5 cap avoids unreadable foreground combinations.
**Rejected:** full accent background with light text — `fg` on `#6ea8fe` is
about 2.2:1 and would require inversing selection text colors; fixed
Mac-only hex in Fuzzel — bypasses palette synchronization and breaks when
palettes or the future official macOS palette change; changing Mac `bg-alt`
— would lighten unrelated VSCodium, Niri and GTK surfaces; increasing
selection alpha alone — the base color itself remains too close to the
panel.

## 2026-12-23 — Niri focus ring minimum width 2 px

**Decision:** `niri_focus_ring_body` raises an enabled 1 px focus ring to
2 px; `border_width = 0` stays 0 and widths 2–4 pass through unchanged. The
shared `border_width` token stays at 1 for the Mac theme so CSS surfaces keep
their thin borders while the niri window ring remains visible.
**Why:** niri 26.04's overview scales windows by roughly 0.5, so a 1 px ring
is drawn as a sub-pixel stroke and loses its top and left edges (only bottom
and right edges were visible). Live tests ruled out `geometry-corner-radius`,
`clip-to-geometry`, blur, shadow and the window rule; width 2 or 3 restores
all four edges, and niri 26.04 has no separate overview ring-width option.
**Rejected:** bumping Mac `border_width` to 2 — would thicken Waybar, Fuzzel,
mako, nwg-bar and gtklock borders beyond the restrained Mac look; adding a
dedicated focus-ring token just for Mac — one extra token would still have to
be at least 2 for the overview, while the renderer floor fixes every theme
using a thin ring and leaves Ash byte-identical; removing the ring in the
overview — not configurable in niri 26.04 and loses focus indication.

## 2026-12-23 — Fuzzel `selection-radius` belongs in `[border]`

**Decision:** emit `selection-radius=<radius_small>` in Fuzzel's
`theme-style:border` block together with `width` and `radius`, and drop the
obsolete `theme-style:main` block from the tracked config. `radius_small`
remains the single source (Mac 7, Ash 0), so the selected row's corners match
the theme's inner radius and Ash stays square. The renderer still writes the
Fuzzel selection color/alpha and the style validator still checks the border
block.
**Why:** Fuzzel 1.15 places `selection-radius` in `[border]`; emitting it in
`[main]` made `fuzzel --check-config` fail and left the selection square even
though Fuzzel had rounded the panel itself. Moving the key fixes validation
and makes the Mac selection visibly rounded without adding a new token.
**Rejected:** keeping the key in `[main]` and relying on preview copies —
the tracked config stayed invalid; hard-coding a Mac-only radius — drifts
from `radius_small` and breaks the Ash square baseline; removing
`selection-radius` entirely — loses the Mac rounding.


## 2026-12-23 — Explicit Waybar composition tokens

**Decision:** add six Waybar style tokens with Ash-compatible defaults:
`bar_style` (`barStyle`, string enum `separated`/`unified`, default
`separated`), `bar_radius` (`barRadius`, int 0..40, default 0),
`bar_opacity` (`barOpacity`, real 0.25..1.0, default 1.0), `bar_padding`
(`barPadding`, int 0..32, default 0), `module_spacing` (`moduleSpacing`, int
0..32, default 8) and `module_background` (`moduleBackground`, bool, default
true). The style schema now supports validated string enums, serialized as
quoted QML strings and parsed back from `Theme.qml`, exposed in the state
payload and synced by `PersonalizationService`. `waybar_style_body` keeps the
existing separated module CSS when all bar tokens are at defaults; unified
mode emits a `window#waybar` panel from `bar_radius`, `bar_opacity`,
`bar_padding` and the theme border/shadow tokens, while `module_spacing`
overrides the modules' `margin-left` and `module_background = false` makes
module cards transparent without border or shadow. Mac keeps the defaults for
now; P1-2 will opt it into the unified panel and layout.
**Why:** the previous renderer always styled separate module rectangles, so
the planned unified macOS menu bar could not be expressed without Mac-only
CSS branches. Explicit bar tokens decouple Waybar composition from card
tokens and keep Ash's familiar separated square bar byte-identical.
**Rejected:** reusing `radius`/`surface_opacity` for the bar panel — couples
the top bar to card geometry and opacity; hard-coding a Mac-only unified CSS
block — bypasses theme tokens, validation and future presets; encoding
`bar_style` as a number or boolean — a validated string enum keeps manifests
and `Theme.qml` self-documenting.

## 2026-12-23 — Unified Mac top bar with a generated Waybar layout

**Decision:** Mac opts into the P1-1 composition tokens (`bar_style =
"unified"`, `bar_radius = 12`, `bar_opacity = 0.76`, `bar_padding = 8`,
`module_spacing = 8`, `module_background = false`). `config.jsonc` includes
`layout.jsonc`; `apply_style` writes that layout transactionally from
`bar_style`, and style validation rejects a stale file. `separated` keeps
Ash's original layout (workspaces, CPU, memory and tray left, clock centre,
network, volume and power right); `unified` uses workspaces left, clock
centre and tray, sound, network and Control Center right. The bar adds a
`custom/control-center` module that runs the existing
`scripts/control-center` launcher. Unified CSS paints one rounded translucent
`window#waybar` panel, applies `bar_padding` to `window#waybar > box`,
zeroes module top/bottom margins, emits `module_spacing` as module
`margin-left` with zero left margins for workspaces, tray and clock, and
makes module backgrounds, borders and shadows transparent.
**Why:** Waybar layout is static JSON, so switching between Ash's separated
modules and the macOS menu bar composition requires a theme-dependent file;
including a generated file keeps the shared config readable and lets the
existing style transaction, validation and rollback cover it. GTK/Waybar
did not grow the layer surface for padding on `window#waybar`, so the padding
must sit on the inner box to achieve the requested thicker bar. The existing
Control Center launcher already handles focus-or-launch, so the module only
needs an icon and `on-click`.
**Rejected:** putting theme-specific layout in a `bar_style` CSS branch —
CSS cannot change Waybar module membership; editing `config.jsonc` per theme
— would lose the static shared module definitions and break the Ash baseline;
adding a separate layout token — the six P1-1 tokens already describe the
composition and `bar_style = unified` owns the Mac layout; keeping CPU,
memory and power in the unified bar — conflicts with the requested macOS
layout; padding `window#waybar` — did not thicken the bar in live Waybar.

## 2026-12-23 — Floating Mac bar margins and tighter module padding

**Decision:** add `bar_margin` (`barMargin`, int 0..48, default 0) to the
style schema and set Mac to 16. `waybar_layout_body` emits it as Waybar's
layout-level `"margin": "16 16 0 16"` (top/right/left, zero bottom) before
the module lists when non-zero; at 0 the generated layout is unchanged for
Ash. Unified CSS now sets module horizontal padding to half `bar_padding`
(Mac 4 px), replacing the inherited 10 px so adjacent right-side modules are
separated by 8 px spacing plus 8 px padding instead of about 32 px, while
`window#waybar > box` keeps `bar_padding` and the panel retains its edges.
`PersonalizationService` syncs `barMargin` with the other style properties.
**Why:** a bar touching the top/left/right screen edges next to windows with
16 px gaps looked misaligned at every edge. Waybar's own layout margin is
supported by gtk-layer-shell and is included in the exclusive zone, so
windows still keep a 16 px gap below the bar and all four outer gaps match
niri's default window gaps. The inherited per-module horizontal padding made
the right cluster look loose; halving `bar_padding` keeps the inset in
proportion to the bar's inner padding and module spacing.
**Rejected:** hard-coding margin 16 in the unified layout — bypasses style
validation and makes other themes unable to float the bar; trying to set
margins through CSS — CSS padding on `window#waybar` did not grow the layer
surface and GTK CSS margins do not position the layer surface; shrinking the
bar or moving the centred clock to remove the wide gaps between the left,
centre and right zones — conflicts with the agreed unified full-width
left/centre/right composition.

## 2026-12-24 — Official Apple dark-mode palette and contrast validation

**Decision:** `palettes/mac.toml` uses Apple's dark-mode system colors:
`systemGray6` (`#1c1c1e`) as `bg`, `systemGray5` (`#2c2c2e`) as `bg-card`,
`systemGray4` (`#3a3a3c`) as `bg-raised`, `systemGray3` (`#48484a`) as
`border`, `systemBackground` (`#000000`) as `bg-gradient`, `label`
(`#ffffff`) as `fg`, `systemGray` (`#8e8e93`) as `fg-subtle`, `systemBlue`
(`#0a84ff`) as `accent`, `systemCyan` (`#64d2ff`) as `match`,
`systemYellow` (`#ffd60a`) as `warning` and `systemRed` (`#ff453a`) as
`error`. Derived tokens are documented in the file: `bg-alt` is a 50/50
sRGB mix of `systemGray6` and `systemGray5` (`#242426`); `fg-muted` flattens
`secondaryLabel` (dark `#ebebf5` at 60% alpha) over `bg-raised`
(`#a4a4ab`); `accent-dim` is `systemBlue` mixed 25% toward `bg` (`#0e6ac7`).
ANSI normal slots use system colors (`black` `systemGray5`, `red`
`systemRed`, `green` `systemGreen`, `yellow` `systemYellow`, `blue`
`systemBlue`, `magenta` `systemPurple`, `cyan` `systemTeal`, `white`
`systemGray4` light); bright ANSI variants mix the system colors 25% toward
white, except `black` (`systemGray2`) and `white` (`label`); `cyan` bright is
`systemTeal` mixed 25% toward white (`#70d6e8`).
Added WCAG relative-luminance contrast rules in
`scripts/personalization_palette.py`: `fg` >= 7:1, `fg-muted` >= 4.5:1 and
`fg-subtle`, `accent`, `warning`, `error` >= 3:1 on all four opaque
surfaces, plus `accent` >= 4.5:1 on `bg`. `scripts/personalization validate`
enforces them for every built-in palette; `scripts/palette-check` enforces
them for the active palette, so applying a low-contrast palette fails
validation and rolls back. `PALETTE.md` documents the thresholds, the Apple
mapping and the derivations.
**Why:** the previous Mac palette was hand-tuned and felt slightly off from
macOS. Official system colors give the expected systemBlue accent, neutral
systemGray steps and readable status colors. Apple's secondary and tertiary
labels are alpha colors while configs need opaque hex values: flattening
`secondaryLabel` over the lightest common surface (`bg-raised`) yields
`#a4a4ab` with a 4.58:1 floor, and using opaque `systemGray` instead of
`tertiaryLabel` keeps subtle text above 3:1. With `selection_tint = 0.45`,
the new Fuzzel selection is `#184f88`, where `fg` is 8.36:1 and `match` is
4.86:1.
**Rejected:** flattening `tertiaryLabel` directly (about `#5a5a5e` on `bg`,
below 3:1) — fails contrast; darkening `systemBlue` or changing status
colors — breaks the official Apple palette; reusing `systemGray` for
`fg-muted` — fails 4.5:1 on `bg-card`/`bg-raised`; deriving bright ANSI from
light-mode system colors — most are darker, not brighter, than the dark-mode
colors; using `systemCyan` (`#64d2ff`) for ANSI cyan bright — collides with
`match`, so value-based palette replacement maps it to Ash `match` on reset
and breaks the byte-identical Ash restore; documenting contrast without
enforcement — drifts on future palette edits.

## 2026-12-24 — Plan refresh from the user's AshOS and additional Mac notes

**Decision:** split the new requests into two plans. `.ai/ASHOS_PLAN.md`
holds the cross-theme and Ash-theme work: the urgent duplicate Control Center
window bug (A0-1), Waybar keyboard layout (A1-1), theme-aware wallpaper menu
with catalogs/pins (A1-2), live wallpapers (A1-3), scissors screenshot tool
(A1-4), Ash animations (A2-1), Chibi Lain companion (A2-2) and cleanup/
low-end optimization (A2-3). `.ai/MAC_THEME_PLAN.md` keeps the existing Mac
work and adds the additional note items: Fuzzel full transparency inside
P1-4, numbered/balanced workspaces (P1-5), power button/menu (P1-6),
notifications polish (P1-7), calendar alignment/theme (P1-8), gear
quick-settings popover (P2-3) and macOS-style volume control (P2-4). P2-2
dynamic window/brand identity moves ahead of P2-1 Control Center refinement
because the sidebar/card work consumes those identity/presentation tokens.
**Order:** A0-1 first, then Mac P1-4 through P1-8, then AshOS A1-1 through
A1-4, then P2 identity/Control Center/popover/volume, then Ash animations and
Chibi Lain, then the cleanup/optimization pass, and finally the optional P3
Mac experiments. Rationale: the duplicate-window bug blocks theme-switching
verification; Mac P1 fixes the current style surfaces (transparency, Fuzzel,
bar/calendar/notifications) before popovers and Control Center reuse them;
the wallpaper menu/catalog state is the foundation for live wallpapers;
screenshot and shell features precede decorative animations; performance
budgets apply to every task and the dedicated cleanup pass runs after the
main features; optional experiments stay last.
**Notes:** live wallpapers (A1-3) and the screenshot backend (A1-4) each
need a small dependency/feasibility spike and no package install without
permission; static wallpapers and normal screenshot shortcuts must keep
working without the new engine. Adding Ash animations/features deliberately
changes the tracked Ash baseline, so update validation/docs deliberately
rather than keeping the old byte-identical baseline for those specific
changes; Mac-only additions still must leave Ash unchanged. `Mod+W` currently
toggles tabbed columns and needs a documented replacement binding for the
wallpaper menu.
**Rejected:** implementing everything in one pass — risks tangled
transactions and blocks evaluation; addressing animations/live wallpapers
before A0-1 — theme switching stays unreliable; merging live playback and
the wallpaper menu into one atomic step — the menu/catalog state can be
delivered and validated first; ignoring the Ash Theme reference and copying
Mac geometry — breaks Ash identity; adding unlicensed Chibi Lain artwork or
installing video/clipboard packages without permission — conflicts with
repository rules.

## 2026-12-25 — Control Center close lifecycle and serialized launcher

**Decision:** add `onClosed: Qt.quit()` to the Control Center
`FloatingWindow`, so closing it through the compositor terminates the
Quickshell process; and serialize `scripts/control-center`'s check-and-launch
decision with a per-user `flock` in
`${XDG_RUNTIME_DIR:-/tmp}/ash-control-center-$(id -u).lock`. The lock fd is
inherited across `exec qs -c control-center` and stays open for the Quickshell
lifetime; concurrent invocations wait for the first window to appear and
focus it. `Esc` continues to call `Qt.quit()` and soft reload still reuses the
same window and `PersistentProperties` section.
**Why:** two independent bugs caused duplicate windows. Closing via the
compositor (for example `niri msg action close-window`) only hid the
`FloatingWindow` proxy and emitted `closed()`; the old `qs` process stayed
alive with an active watcher, so a later `Theme.qml` rewrite reloaded that
process, created a visible `FloatingWindow` proxy and re-showed its hidden
`QQuickWindow` alongside the new process's window. Separately, concurrent
`Mod+S`/Waybar launches before the first window mapped each saw no window and
started another `qs` process. Quitting on close removes the hidden orphan
that could be resurrected; the inherited flock closes the launcher race
without depending on `qs -n`, whose stale runtime records previously blocked
relaunching. The kernel releases the flock automatically on exit or crash.
**Rejected:** `qs -n` — leaves stale instance directories and blocks relaunch;
hiding or closing extra windows after a reload — hides the symptom instead of
fixing the lifecycle; disabling file watching or reload — loses hot reload
and conflicts with transactional theme updates; a PID file or holding the
lock only during launch — stale PIDs and a race before the first window maps;
permanent lock cleanup — unnecessary because the lock fd closes with the
process.

## 2026-12-25 — Frosted Mac glass, transparent Fuzzel and radius hierarchy

**Decision:** add two validated style tokens: `fuzzel_transparent` (bool,
default false, Mac true) and `highlight_opacity` (real 0..0.5, default 0,
Mac 0.08). Mac's style becomes `window_radius = 18` with card `radius = 12`
and `radius_small = 7`, stronger translucency (`surface_opacity = 0.66`,
`window_opacity = 0.72`, `terminal_opacity = 0.82`, `overlay_opacity = 0.32`,
`bar_opacity = 0.62`) and shadows (`shadow_blur = 32.0`,
`shadow_opacity = 0.4`, `shadow_offset = 8.0`). When `fuzzel_transparent` is
true, Fuzzel renders background alpha `0.0`, selection alpha
`min(1.0, max(0.82, surface_opacity + 0.20))` (Mac `db`/0.86) and border
alpha `0.85` with blur (Mac `d9`) or `1.0` without; otherwise the previous
alphas stay unchanged. `highlight_opacity` prepends `inset 0 1px 0 rgba(255,
255, 255, alpha)` to Waybar/nwg-bar/gtklock/calendar CSS box-shadows and
drives the new `GlassHighlight.qml` on the Control Center window, cards and
wallpaper picker; `ThemePreview` draws the same top line from the previewed
token. Unified Waybar layer rules now carry `bar_radius`, shadow and blur,
and layer-rule `background-effect` blocks emit `xray false` while window
rules keep niri's default xray blur.
**Why:** stronger translucency and a larger outer radius against inner cards
give the Mac shell visible depth without changing Ash's defaults. A fully
transparent Fuzzel background would make selection and border hard to read at
old alphas, so transparent mode raises their alpha independently. In niri,
xray blur is enabled by default with any background effect and samples only
the wallpaper; with Fuzzel transparent that looked like a static panel
instead of the live window underneath. Setting `xray false` on layer surfaces
blurs the actual content below (verified over Alacritty and wallpaper) while
windows can keep the cheaper wallpaper-only xray path. A CSS inset shadow
plus a small QML component avoids duplicating highlight geometry per theme
and renders nothing at the Ash default.
**Rejected:** hard-coding Fuzzel alpha 0 only in the Mac config without a
token — breaks palette/style transactions and other presets; making all
Fuzzel alphas opaque — hides the frosted effect and changes Ash; lowering
`radius` to keep the old 10/12 relation — shrinks cards instead of honoring
the macOS outer radius hierarchy; leaving xray enabled for layer blur — the
blur samples the wallpaper only and Fuzzel still looked static; adding
highlight rectangles to every page instead of a reusable component — creates
QML drift; putting a fixed white overlay in Theme colors — would affect Ash
unless gated by a token.

## 2026-12-26 — Balance transparent Fuzzel saturation, prompt and selection

**Decision:** supersede the Fuzzel alpha/color details of the 2026-12-25
P1-4 record. In `fuzzel_transparent` mode, render a 45% alpha palette `bg`
veil (`background=1c1c1e73` on Mac), use palette `fg` for the prompt
(`prompt=ffffffff`) and palette `match` for hit highlighting
(`match=64d2ffff`), use neutral palette `border` for selection at 90% alpha
(`selection=48484ae6`), and keep border at 85% with blur
(`border=48484ad9`). Non-transparent mode keeps the previous `surface_opacity`,
`selection_tint` blend and accent prompt/match byte-identically for Ash.
The niri launcher layer rule adds `saturation 0.65` inside its
`background-effect` block. Style validation and `palette-check` read
`fuzzelTransparent` from `Theme.qml` and validate the active mode's color and
alpha roles (Ash defaults still validate the old roles).
**Why:** live evaluation showed a fully clear background let vivid wallpaper
dominate and looked oversaturated/high-contrast (niri's default blur
saturation 1.5 compounded it), while blue accent prompt and blue-tinted
selection disappeared over blue/purple wallpaper. Screenshot comparisons
across background alpha, blur saturation, selection and prompt variants
selected a light graphite veil plus neutral border selection, white prompt
and cyan hits: measured background saturation dropped from ~77 to ~21 in the
same crop, and prompt/selection stay readable over both wallpaper and
Alacritty while the live blurred content remains visible. `xray false` still
provides live content, and the veil suppresses only excess vibrancy.
**Rejected:** leaving background alpha 0 — vivid wallpaper contrast stayed
too high and selection/prompt melded into blue regions; using opaque
background — hides the live glass effect and loses P1-4's goal; keeping
blue-tinted selection at higher alpha — still blends into blue wallpaper;
using plain accent for prompt — low contrast on purple/blue wallpaper;
lowering global niri blur saturation — affects windows and other layer
surfaces instead of just Fuzzel; hard-coding Mac hex colors in Fuzzel —
breaks palette validation and theme switching.

## 2026-12-26 — Mac numbered workspaces via a Waybar module instance

**Decision:** in `bar_style = unified`, the generated Waybar `layout.jsonc`
lists `niri/workspaces#mac` instead of `niri/workspaces` and configures that
instance with `"format": "{index}"`. The original dot-glyph
`niri/workspaces` config stays in static `config.jsonc` for Ash's separated
layout. Unified CSS sizes workspace buttons with `min-width: 0`,
`min-height: 30px`, `padding: 0 10px` and `font-feature-settings: "tnum"` so
every single digit occupies the same 30×30 px target (matching the 30 px bar
content height, `radius_small` corners and `accent`/`bg` active pill while
staying centered).
**Why:** Waybar's include rule gives the including `config.jsonc` precedence
over duplicate keys in `layout.jsonc`, so overriding `niri/workspaces` there
would be ignored; the documented `#instance` suffix creates a second
workspaces module whose config is unique to the generated unified layout and
leaves Ash's config/layout bytes untouched. `{index}` guarantees numeric
labels even for named workspaces. Inter's default digits are proportional
(`1` is narrower than `2`), and GTK packs the label at the start of the
button content, so a plain `min-width: 30px` produced left-aligned, unequal
buttons; tabular figures plus symmetric padding with zero min-width give
equal width and optical centering.
**Rejected:** switching `config.jsonc` globally to `{value}`/`{index}` —
changes Ash's dot glyphs; putting `niri/workspaces` in `layout.jsonc` —
masked by include precedence; adding a custom script workspace module —
extra IPC/process and no active/focused button classes; naming workspaces
in niri config — static and not what "numbered workspaces" asks; using
`min-width: 30px` alone — left-aligned unequal digits.

## 2026-12-26 — Paginated Mac workspace pager via Waybar CFFI

**Decision:** supersede the module-instance part of the P1-5 record above.
In `bar_style = unified`, the generated `layout.jsonc` lists
`cffi/workspaces#mac` with an absolute `module_path` under
`$XDG_CACHE_HOME/waybar-workspaces/waybar-workspaces.so` and scroll actions
mapping `on-scroll-*` to `scroll-up`/`scroll-down`. The binary is built from
`modules/waybar/waybar-workspaces.c` by `scripts/waybar-workspaces`; the
installer modules stage and every unified theme/palette/font apply ensure it
exists before Waybar starts or reloads. The module uses Waybar CFFI ABI v2,
GTK 3 and a worker thread talking to niri's `$NIRI_SOCKET` (`Workspaces` +
`EventStream`), renders at most four numbered buttons with `start =
clamp(focused_index - 3, 0, count - 4)`, adds one `workspace-dot` label per
hidden side, filters workspaces by the bar output recovered from the bar
window CSS class, and keeps the built-in-like button classes (`niri-workspace`,
`focused`, `active`, `urgent`, `empty`, `current_output`). Click sends
`FocusWorkspace` by id; scroll sends `FocusWorkspaceUp`/`FocusWorkspaceDown`.
Unified CSS uses `min-width: 30px`, `min-height: 30px`, `padding: 0`,
tabular figures and a `#workspaces .workspace-dot` rule; Ash's separated
layout, static dot-glyph `niri/workspaces` config and style stay
byte-identical.
**Why:** built-in Waybar `niri/workspaces` has no page/window limit and no
overflow dots, and `config.jsonc` precedence forced a unique module instance;
the requested four-number carousel with hidden-side dots cannot be expressed
with its format/icons config. A local CFFI module keeps everything in one
GTK process, talks directly to niri without extra packages or json-glib, and
reuses Waybar's AModule scroll/action plumbing. The cache path is literal
because Waybar `dlopen`s `module_path`; the installer and personalization
apply build it before Waybar can load the generated layout.
**Rejected:** built-in `niri/workspaces` with format/icons — cannot limit or
paginate; custom `exec`/script module — extra process, no clickable per-button
workspace targets or native classes; showing all 24 numbered workspaces —
overflowed the requested four-number strip; patching Waybar — out of scope;
storing the `.so` in the repository or requiring it in `configs/` — generated
artifact belongs in cache and must not be tracked; adding json-glib/python
runtime dependencies — unavailable in CI and unnecessary for the small niri
workspace schema.

## 2026-12-26 — Mac unified bar power button reuses nwg-bar

**Decision:** supersede the "keeping power in unified bar" rejection from the
P1-2 decision. The unified Mac layout appends the existing `custom/power`
module after `custom/control-center`, reusing its shared `config.jsonc`
definition (`format: "⏻"`, `on-click: nwg-bar`) and the unchanged
`configs/nwg-bar/.config/nwg-bar/bar.json` four-action template (Lock →
`gtklock`, Logout → `niri msg action quit`, Reboot → `systemctl reboot`,
Shutdown → `systemctl poweroff`). Unified CSS adds
`#custom-power { margin-right: 0; }` to cancel the separated bar's 10 px
outer margin so both unified panel edges keep the same inside inset. No new style tokens or
nwg-bar renderer changes are needed: the existing Mac `nwg-bar` marker block
already renders the palette's `bar_*` roles and style tokens into the
rounded translucent card, 16 px Inter labels, subtle hover and accent
focus/active buttons. Ash's separated layout, CSS and nwg-bar baseline stay
byte-identical.
**Why:** the repository already had a working themed `nwg-bar` power menu
for Ash with exactly the four requested actions; wiring the same Waybar
module into the unified layout satisfies P1-6 without duplicating commands,
maintaining a second menu process or drifting from the theme token system.
The extra right margin only existed to pad the separated bar's outer edge;
the unified panel already has `window#waybar > box` padding, so leaving it
would make the right inset visibly larger than the left.
**Rejected:** writing a custom Waybar/QML power menu — duplicates existing
actions and bypasses the established nwg-bar theme block; duplicating
`bar.json` commands under a new module instance — unnecessary duplication;
passing `nwg-bar` CLI margins/position from the shared Waybar module config —
would also alter Ash's separated bar; changing nwg-bar geometry or adding new
style tokens — existing token-driven Mac marker already matches the bar and
P1-6 does not ask for a new presentation model.

## 2026-12-27 — Mac notification presentation via Mako tokens

**Decision:** add seven validated style tokens for Mako notifications:
`notification_width` (int 200–640, default 300, Mac 360),
`notification_height` (int 60–480 max card height, default 100, Mac 180),
`notification_icon_size` (int 16–128, default 64, Mac 40),
`notification_icon_radius` (int 0–32, default 0, Mac 8),
`notification_body_style` (enum `same`/`smaller`, default `same`, Mac
`smaller`), `notification_low_border_role` (enum `accent-dim`/`border`,
default `accent-dim`, Mac `border`) and `notification_critical_opacity`
(real 0.25–1.0, default 1.0, Mac 0.86). `mako_style_body` emits `width`,
`height`, `max-icon-size`, `icon-border-radius` and the bold-title/smaller-body
`format` only when non-default. The `[urgency=low] border-color` and
`[urgency=critical] background-color` lines stay outside the marker block and
are rewritten by `apply_style` and checked by style validation and
`palette-check` (reading `notificationLowBorderRole` and
`notificationCriticalOpacity` from `Theme.qml`), so palette switches re-render
them. Mac keeps `margin = 10`, `outer_margin = 6` and `font_size_delta = 2`,
raising padding to 14: the 16 px top/right card inset aligns with the floating
bar, 360 px width and 180 px max height fit wrapped bodies, 40 px rounded
icons align with the title, and the critical surface stays readable at
`#2c2c2edb` with its red border. Ash defaults reproduce the original marker
bytes and rewrite the urgency lines to their original values byte-identically.
**Why:** Mako's 300 px/100 px defaults and 64 px icons clipped multi-line
text, the blue `accent-dim` low-urgency border drew too much attention, and
the opaque critical card broke the frosted Mac language. Tokens keep the
behavior in the established schema/Theme.qml/payload/live-sync path,
transactional validation and palette-aware rendering instead of hard-coding
Mac values; matching Mako defaults at Ash values preserves the reset target.
**Rejected:** hard-coding Mac geometry or colors in Mako's static config —
bypasses transactional style/palette updates and preset switching; moving the
urgency sections into the marker block or regenerating the whole Mako file —
changes Ash's baseline structure unnecessarily; adding a separate body font
size token or fixed Pango point size — a relative `smaller` span keeps the
title/body hierarchy with `font_size_delta`; adding `icon-path`/symbolic icon
theme lookup in this task — separate lookup behavior (the live check used
explicit AdwaitaLegacy PNG paths to verify alignment).

## 2026-12-27 — Sharp notification cards without layer blur or shadow

**Decision:** omit niri's layer and popup `background-effect` blocks and the
layer `shadow` block for the `^notifications$` layer rule
(`niri_layer_rule(..., layer_blur=False, layer_shadow=False)`), keeping only
the card/popup radius metadata; other layer surfaces (Waybar, launcher,
gtk-layer-shell) keep their blur and shadow. Add a validated
`notification_opacity` token (real 0.25–1.0, default 1.0, Mac 0.6) that
drives Mako's main `background-color` via `alpha_hex(bg, ...)`, independent
of `surface_opacity`. `palette-check` reads `notificationOpacity` from
`Theme.qml` and checks the raw main background hex/alpha in addition to the
low/critical urgency roles; `PersonalizationService.qml` syncs the token
live. Mac uses `notification_opacity = 0.6` (`#1c1c1e99`, 60% opaque).
**Why:** Mako's layer surface includes its transparent `margin` around each
card, so niri's layer blur painted a visible blurred halo/rectangle outside
the card (a blue ring on the wallpaper), and niri's softness-32 layer shadow
was applied to that larger surface as well, leaving a dark glassy backdrop
around cards even after blur was removed. Removing both lets only
the actual Mako card pixels differ from the background. A dedicated opacity
token keeps the card readable at 60% opacity over bright content without
changing the bar, launcher, lock screen or Control Center surfaces that
share `surface_opacity`; the 1.0 default preserves Ash's opaque baseline
bytes.
**Rejected:** lowering `surface_opacity` globally — would make Waybar,
Fuzzel, nwg-bar, gtklock and calendar surfaces more transparent than intended;
keeping layer blur/shadow with `xray true` or removing only the card
background — still produces a blurred/glassy backdrop around the frame;
adding a separate `icon-path` or shadow token — out of scope for this visual
fix. Live comparison against the no-notification baseline confirmed zero
changed pixels outside the three card rectangles.

## 2027-01-01 — Mac calendar placement and CSS rendered from style tokens

**Decision:** add a validated `calendar_gap` style token (int 0..32, default
4, Mac 8; QML `calendarGap`) and replace the static `TOP_MARGIN`/`CLOCK_OFFSET`
macros and hard-coded calendar CSS in `modules/waybar/calendar-popup.c` with
two marker-rendered blocks. The new `calendar-layout` block emits
`CALENDAR_TOP_MARGIN` from `calendar_gap` and `CALENDAR_CLOCK_OFFSET` equal to
`module_spacing` for separated bars (Ash 8) or 0 for unified bars (Mac),
matching the centered `#clock`'s `margin-left`. The `theme-style` block always
emits the complete calendar CSS (frame surface/border/radius/shadow,
transparent calendar/view backgrounds, palette text/accent roles, font size,
padding, header surface/border/radius/padding, buttons and hover, day-name
highlight, active/selected/indeterminate dates and day-number padding) from
style tokens and palette roles. Derived header/day padding reproduces Ash's
`6px 4px` / `2px 3px` at `calendar_padding = 8`, hover stays `@cal_bg_alt` at
default `hover_opacity`, and Ash's frame stays square/opaque at default
tokens; Mac's padding 12/gap 8, radius 12/7, blur, shadow and 0.07 hover
produce its rounded translucent frame/header with accent-blue bold day names
and selected pill. Because Ash calendar CSS is now generated, the committed
Ash baseline for `calendar-popup.c` and `Theme.qml` (new `calendarGap: 4`
default) contains the rendered Ash bytes so reset remains byte-identical.
**Why:** alignment and visuals previously lived as stale hard-coded constants
and CSS only partly overridden by tokens; the unified Mac bar has no clock
margin and needs a larger gap plus rounded frosted styling, while Ash's 4 px
gap, 8 px offset and square opaque look must remain unchanged. Token rendering
keeps palette switches, custom themes, validation and transactional rollback
working across the calendar like every other config.
**Rejected:** leaving static CSS overrides — Ash defaults were unthemed and
stale rules could drift; hard-coding Mac offsets or special-casing 8 px —
breaks custom `module_spacing`/bar layouts; adding per-theme C sources —
violates the single token-driven renderer; leaving Ash CSS outside the marker
block — palette switches would leave stale colors and reset bytes would not
be generated consistently.
