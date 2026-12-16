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

**Decision:** `Mod+Shift+S` runs `scripts/control-center`. The script looks for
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
