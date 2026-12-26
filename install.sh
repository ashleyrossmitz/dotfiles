#!/usr/bin/env bash
# Idempotent dotfiles installer: package profiles, stow, shell,
# fonts, Waybar/gtklock modules, and VSCodium theme.
set -Eeuo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
readonly ROOT

PROFILE=auto
RESOLVED_PROFILE=
DRY_RUN=false
YES=false
BACKUP_CONFLICTS=false
UNINSTALL=false
VERIFY_ONLY=false
WITH_OPTIONAL=false
AUR_HELPER=auto
AUR_HELPER_BIN=
declare -A SKIP=()
SKIP_STAGES=(packages aur stow shell fonts modules theme verify)

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"
LOG=
STOW_PACKAGES=()
OFFICIAL=()
AUR=()
STOW_DRY_OUTPUT=

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

  --profile auto|core|desktop|vm|laptop
                         package profile (default auto:
                         vm on VirtualBox, desktop otherwise)
  --dry-run              show the plan without changing anything
  --yes, -y              do not ask questions
  --skip stages          skip comma-separated stages:
                         packages,aur,stow,shell,fonts,modules,theme,verify
  --with optional        add optional packages
  --aur-helper auto|yay|paru
                         AUR helper to use
  --backup-conflicts     back up conflicting files before stow
  --uninstall            remove stow links, module, and theme
  --verify-only          only verify the installation
  -h, --help             show this help

Examples:
  ./install.sh --dry-run
  ./install.sh --profile vm
  ./install.sh --skip packages,aur
  ./install.sh --uninstall

Run as a regular user. The script invokes sudo only
for pacman and gtklock module installation/removal. The AUR helper is
run directly and must be installed in advance.
EOF
}

info() {
    printf '%s\n' "$*"
}

step() {
    printf '\n==> %s\n' "$*"
}

warn() {
    printf 'warning: %s\n' "$*" >&2
}

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

die_code() {
    local code=$1
    shift
    printf 'error: %s\n' "$*" >&2
    exit "$code"
}

run() {
    printf '+ '
    printf '%q ' "$@"
    printf '\n'
    if $DRY_RUN; then
        return 0
    fi
    "$@"
}

skip_stage() {
    [[ -n ${SKIP[$1]:-} ]]
}

confirm() {
    $YES && return 0
    [[ -t 0 ]] || die "--yes is required for non-interactive runs"
    local answer
    read -r -p "$1 [y/N] " answer
    [[ $answer =~ ^[Yy]$ ]]
}

require_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "command not found: $1"
}

profile_file() {
    printf '%s/packages/profiles/%s.txt' "$ROOT" "$1"
}

read_list() {
    local file=$1
    [[ -f $file ]] || die "profile file not found: $file"
    sed -e 's/#.*//' "$file" | awk 'NF { print $1 }'
}

load_stow_packages() {
    mapfile -t STOW_PACKAGES < <(
        find "$ROOT/configs" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' |
            LC_ALL=C sort
    )
    ((${#STOW_PACKAGES[@]})) || die "no stow packages found in configs"
}

resolve_profile() {
    case $PROFILE in
        auto)
            if command -v systemd-detect-virt >/dev/null 2>&1 &&
                [[ $(systemd-detect-virt 2>/dev/null || true) == oracle ]]; then
                RESOLVED_PROFILE=vm
            else
                RESOLVED_PROFILE=desktop
            fi
            ;;
        core|desktop|vm|laptop)
            RESOLVED_PROFILE=$PROFILE
            ;;
        *)
            die "unknown profile: $PROFILE"
            ;;
    esac
}

load_profiles() {
    local core desktop vm laptop optional optional_aur
    core=$(profile_file core)
    desktop=$(profile_file desktop)
    vm=$(profile_file vm)
    laptop=$(profile_file laptop)
    optional=$(profile_file optional)
    optional_aur=$(profile_file optional-aur)

    local -a files=()
    local -a aur_files=()
    case $RESOLVED_PROFILE in
        core)
            files=("$core")
            ;;
        desktop)
            files=("$core" "$desktop")
            aur_files=("$(profile_file aur)")
            ;;
        vm)
            files=("$core" "$desktop" "$vm")
            aur_files=("$(profile_file aur)")
            ;;
        laptop)
            files=("$core" "$desktop" "$laptop")
            aur_files=("$(profile_file aur)")
            ;;
        *)
            die "unknown profile: $RESOLVED_PROFILE"
            ;;
    esac

    if $WITH_OPTIONAL; then
        files+=("$optional")
        aur_files+=("$optional_aur")
    fi

    local file
    for file in "${files[@]}" "${aur_files[@]}"; do
        [[ -f $file ]] || die "profile file not found: $file"
    done

    mapfile -t OFFICIAL < <(
        for file in "${files[@]}"; do
            read_list "$file"
        done | LC_ALL=C sort -u
    )
    mapfile -t AUR < <(
        for file in "${aur_files[@]}"; do
            read_list "$file"
        done | LC_ALL=C sort -u
    )

    local pkg
    for pkg in "${OFFICIAL[@]}" "${AUR[@]}"; do
        [[ $pkg =~ ^[A-Za-z0-9@._+-]+$ ]] || die "invalid package name: $pkg"
    done
}

check_aur_helper() {
    ((${#AUR[@]})) || return 0
    skip_stage aur && return 0

    case $AUR_HELPER in
        auto)
            local helper
            for helper in yay paru; do
                if command -v "$helper" >/dev/null 2>&1; then
                    AUR_HELPER_BIN=$helper
                    break
                fi
            done
            ;;
        yay|paru)
            if command -v "$AUR_HELPER" >/dev/null 2>&1; then
                AUR_HELPER_BIN=$AUR_HELPER
            fi
            ;;
        *)
            die "unknown AUR helper: $AUR_HELPER"
            ;;
    esac

    [[ -n $AUR_HELPER_BIN ]] && return 0
    if $DRY_RUN; then
        warn "AUR helper not found; install yay or paru"
        return 0
    fi
    die "AUR packages require yay or paru; install a helper or run with --skip aur"
}

require_after_packages() {
    if ! skip_stage stow; then
        require_cmd stow
    fi
    if ! $UNINSTALL && ! skip_stage shell; then
        require_cmd chsh
        require_cmd getent
    fi
    if ! skip_stage fonts; then
        require_cmd fc-cache
        require_cmd fc-match
    fi
    if ! skip_stage modules; then
        require_cmd make
        if ! $UNINSTALL; then
            require_cmd cc
            require_cmd pkg-config
        fi
        if ! $VERIFY_ONLY; then
            require_cmd sudo
        fi
    fi
}

setup_state() {
    if $DRY_RUN || $VERIFY_ONLY; then
        return 0
    fi
    mkdir -p "$STATE_DIR"
    exec 9>"$STATE_DIR/install.lock"
    flock -n 9 || die "another install.sh instance is already running"
}

setup_log() {
    local kind=$1
    if $DRY_RUN; then
        return 0
    fi
    LOG="$STATE_DIR/${kind}-$(date +%Y%m%d-%H%M%S)-$$.log"
    exec > >(tee -a "$LOG") 2>&1
    info "Log: $LOG"
}

preflight() {
    [[ $EUID -ne 0 ]] ||
        die "do not run install.sh as root: use a regular user; sudo will ask for a password"
    [[ -n ${HOME:-} && $HOME != / ]] || die "HOME is unset or equals /"
    [[ $ROOT != "$HOME" ]] || die "the repository must not be the home directory"
    [[ -f /etc/os-release ]] || die "/etc/os-release not found"

    # shellcheck disable=SC1091
    . /etc/os-release
    case " ${ID:-} ${ID_LIKE:-} " in
        *" arch "*)
            ;;
        *)
            die "only Arch Linux is supported"
            ;;
    esac

    require_cmd find
    require_cmd sort
    require_cmd sed
    require_cmd awk
    require_cmd mkdir
    require_cmd mv
    require_cmd date
    require_cmd cmp
    require_cmd tee

    if ! $DRY_RUN && ! $VERIFY_ONLY; then
        require_cmd flock
    fi
    if ! $UNINSTALL && ! $VERIFY_ONLY && ! $DRY_RUN; then
        if ! skip_stage packages; then
            require_cmd pacman
            require_cmd sudo
        fi
    fi

    if ! skip_stage stow; then
        load_stow_packages
    fi

    if $DRY_RUN; then
        :
    elif $UNINSTALL || $VERIFY_ONLY || skip_stage packages; then
        require_after_packages
    fi

    if ! $DRY_RUN && ! $VERIFY_ONLY; then
        setup_state
    fi
}

print_packages() {
    local label=$1
    shift
    if (($#)); then
        info "$label (${#}):"
        printf '  %s\n' "$@"
    else
        info "$label: none"
    fi
}

show_plan() {
    info "Profile: $RESOLVED_PROFILE"
    print_packages "Official packages" "${OFFICIAL[@]}"
    if skip_stage aur; then
        info "AUR packages: skipped"
    else
        print_packages "AUR packages" "${AUR[@]}"
    fi
    if $WITH_OPTIONAL; then
        info "Optional packages: enabled"
    else
        info "Optional packages: not included (use --with optional, e.g. VSCodium)"
    fi
    ! skip_stage stow && info "stow: configs/* + assets -> $HOME"
    ! skip_stage shell && info "shell: /usr/bin/fish"
    ! skip_stage fonts && info "fonts: fc-cache -f"
    ! skip_stage modules && info "modules: Waybar workspaces (cached) + gtklock"
    ! skip_stage theme && info "theme: Ash (if codium is installed)"
    ! skip_stage verify && info "checks: ./scripts/check"
    if $DRY_RUN; then
        info "DRY-RUN: no changes will be made"
    fi
}

install_packages() {
    if ! skip_stage packages && ((${#OFFICIAL[@]})); then
        step "Official packages"
        local -a flags=(--needed)
        $YES && flags+=(--noconfirm)
        if ! run sudo pacman -S "${flags[@]}" "${OFFICIAL[@]}"; then
            die_code 3 "failed to install official packages"
        fi
    fi

    if ! skip_stage aur && ((${#AUR[@]})); then
        step "AUR packages"
        if [[ -z $AUR_HELPER_BIN ]]; then
            if $DRY_RUN; then
                warn "AUR helper not found - AUR packages will not be installed"
                return 0
            fi
            die "AUR helper not found"
        fi
        local -a flags=(-S --needed)
        $YES && flags+=(--noconfirm)
        if ! run "$AUR_HELPER_BIN" "${flags[@]}" "${AUR[@]}"; then
            die_code 3 "failed to install AUR packages"
        fi
    fi
}

check_stow() {
    local status=0
    local out1 out2
    out1=$(LC_ALL=C stow -d "$ROOT/configs" --no-folding -n -v -t "$HOME" "${STOW_PACKAGES[@]}" 2>&1) || status=$?
    out2=$(LC_ALL=C stow -d "$ROOT" --no-folding -n -v -t "$HOME" assets 2>&1) || status=$?
    STOW_DRY_OUTPUT="$out1
$out2"
    printf '%s\n' "$STOW_DRY_OUTPUT"
    return "$status"
}

backup_conflicts() {
    local backup_dir="$STATE_DIR/backups/$(date +%Y%m%d-%H%M%S)-$$"
    local line rel src
    local moved=0
    local -A seen=()

    while IFS= read -r line; do
        rel=
        if [[ $line =~ over\ existing\ target\ (.*)\ since ]]; then
            rel=${BASH_REMATCH[1]}
        elif [[ $line =~ existing\ target\ is\ not\ owned\ by\ stow:\ (.*)$ ]]; then
            rel=${BASH_REMATCH[1]}
        fi
        [[ -n $rel ]] || continue
        rel=${rel%"${rel##*[![:space:]]}"}
        [[ $rel != /* && $rel != "." ]] || continue
        case "/$rel/" in
            */../*)
                continue
                ;;
        esac
        [[ -z ${seen[$rel]:-} ]] || continue
        seen[$rel]=1

        src="$HOME/$rel"
        if [[ -e $src || -L $src ]]; then
            mkdir -p "$backup_dir/$(dirname -- "$rel")"
            mv -- "$src" "$backup_dir/$rel"
            info "backup: $rel -> $backup_dir/$rel"
            moved=$((moved + 1))
        fi
    done <<< "$STOW_DRY_OUTPUT"

    ((moved > 0)) ||
        die_code 2 "could not parse stow conflicts; resolve them manually"
    info "Saved $moved conflict(s) to $backup_dir"

    if ! check_stow; then
        die_code 2 "stow conflicts remain after backup"
    fi
}

deploy_dotfiles() {
    skip_stage stow && return 0

    step "Stow check"
    if command -v stow >/dev/null 2>&1; then
        if ! check_stow; then
            if $BACKUP_CONFLICTS && ! $DRY_RUN; then
                backup_conflicts
            else
                die_code 2 "stow conflicts; move the files or run with --backup-conflicts"
            fi
        fi
    elif $DRY_RUN; then
        info "stow is not installed - conflict check skipped"
    else
        die "command not found: stow"
    fi

    step "Deploying configs"
    if ! run stow -d "$ROOT/configs" --no-folding --restow -v -t "$HOME" "${STOW_PACKAGES[@]}"; then
        die_code 2 "stow failed to deploy configs"
    fi
    if ! run stow -d "$ROOT" --no-folding --restow -v -t "$HOME" assets; then
        die_code 2 "stow failed to deploy assets"
    fi
}

set_login_shell() {
    skip_stage shell && return 0
    local user current
    user=$(id -un)
    current=$(getent passwd "$user" | cut -d: -f7)
    if [[ $current == /usr/bin/fish ]]; then
        info "fish is already the login shell"
        return 0
    fi

    step "Login shell"
    if ! run chsh -s /usr/bin/fish; then
        warn "failed to change shell; run chsh -s /usr/bin/fish manually"
    fi
}

update_fonts() {
    skip_stage fonts && return 0
    step "Font cache"
    if ! run fc-cache -f; then
        warn "fc-cache failed"
        return 0
    fi
    if ! $DRY_RUN; then
        local match
        match=$(fc-match 'Departure Mono' 2>/dev/null || true)
        if [[ $match != *"Departure Mono"* ]]; then
            warn "Departure Mono not found via fc-match: $match"
        fi
    fi
}

install_modules() {
    skip_stage modules && return 0
    step "Waybar workspaces module"
    if ! run "$ROOT/scripts/waybar-workspaces"; then
        die_code 4 "failed to build Waybar workspaces module"
    fi

    step "gtklock module"
    local built="$ROOT/modules/gtklock/gtklock-info.so"
    local installed="/usr/lib/gtklock/gtklock-info.so"

    if ! command -v gtklock >/dev/null 2>&1; then
        warn "gtklock is not installed; module installation skipped"
        return 0
    fi

    local version
    version=$(gtklock --version 2>/dev/null | head -n1 || true)
    if [[ ! $version =~ ([0-9]+)\.([0-9]+) ]]; then
        warn "could not determine gtklock version; module installation skipped"
        return 0
    fi
    if [[ ${BASH_REMATCH[1]} != 5 || ${BASH_REMATCH[2]} != 0 ]]; then
        warn "gtklock $version is incompatible with module API 5.0; installation skipped"
        return 0
    fi

    if ! run make -C "$ROOT/modules/gtklock"; then
        die_code 4 "failed to build gtklock module"
    fi

    if $DRY_RUN; then
        run sudo make -C "$ROOT/modules/gtklock" install
        return 0
    fi

    if [[ -f $installed ]] && cmp -s "$built" "$installed"; then
        info "gtklock-info.so is already installed"
        return 0
    fi

    if ! run sudo make -C "$ROOT/modules/gtklock" install; then
        die_code 4 "failed to install gtklock module"
    fi
}

install_theme() {
    skip_stage theme && return 0
    if ! command -v codium >/dev/null 2>&1; then
        info "codium not found - Ash theme skipped (use --with optional for vscodium-bin)"
        return 0
    fi

    step "VSCodium theme"
    local desired installed
    desired=$(
        sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
            "$ROOT/modules/ash-theme/theme/package.json" | head -n1
    )
    installed=$(
        codium --list-extensions --show-versions 2>/dev/null |
            sed -n 's/^local\.ash-theme@//p' | head -n1
    )
    if [[ -n $desired && $installed == "$desired" ]]; then
        info "Ash theme $desired is already installed"
        return 0
    fi

    if ! run "$ROOT/modules/ash-theme/install-theme"; then
        warn "failed to install Ash theme"
    fi
}

verify_install() {
    skip_stage verify && return 0
    step "Checks"

    if [[ -x "$ROOT/scripts/check" ]]; then
        if ! run "$ROOT/scripts/check"; then
            die "checks failed"
        fi
    else
        warn "scripts/check not found or not executable"
    fi

    if command -v niri >/dev/null 2>&1; then
        if ! run niri validate -c "$ROOT/configs/niri/.config/niri/config.kdl"; then
            warn "niri validate failed"
        fi
    fi

    if ! $DRY_RUN && ! skip_stage stow; then
        if ! check_stow; then
            warn "stow conflicts remain after installation"
        fi
    fi

    if ! $DRY_RUN; then
        if ! skip_stage shell; then
            local shell
            shell=$(getent passwd "$(id -un)" | cut -d: -f7)
            [[ $shell == /usr/bin/fish ]] || warn "login shell is not fish: $shell"
        fi
        if ! skip_stage stow && [[ -e "$HOME/.config/niri/config.kdl" ]] &&
            [[ ! -L "$HOME/.config/niri/config.kdl" ]]; then
            warn "~/.config/niri/config.kdl is not a symlink"
        fi
        if [[ $RESOLVED_PROFILE == vm ]] && command -v systemctl >/dev/null 2>&1 &&
            ! systemctl is-active --quiet vboxservice; then
            warn "vboxservice is not active; enable it (sudo systemctl enable --now vboxservice) for automatic display resizing"
        fi
    fi
}

summary() {
    info ""
    if $DRY_RUN; then
        info "DRY-RUN complete: no changes were made."
        return 0
    fi
    info "Done."
    info "Profile: $RESOLVED_PROFILE"
    [[ -n ${LOG:-} ]] && info "Log: $LOG"
    if [[ $RESOLVED_PROFILE == vm ]]; then
        info "VirtualBox: enable View -> Auto-resize Guest Display for dynamic resolution."
    fi
    info "Next: log out and back in so fish can start niri."
}

show_uninstall_plan() {
    info "Will be removed:"
    info "  - stow links for configs/* and assets from $HOME"
    ! skip_stage fonts && info "  - font cache will be refreshed"
    if ! skip_stage modules && [[ -f /usr/lib/gtklock/gtklock-info.so ]]; then
        info "  - /usr/lib/gtklock/gtklock-info.so"
    fi
    if ! skip_stage theme && command -v codium >/dev/null 2>&1; then
        info "  - local.ash-theme extension (if installed)"
    fi
    info "Packages and the login shell are not changed."
}

do_uninstall() {
    show_uninstall_plan
    if ! $DRY_RUN; then
        confirm "Continue with uninstall?" || die "cancelled"
    fi
    setup_log uninstall

    if ! skip_stage stow; then
        step "Removing stow links"
        if ! run stow -d "$ROOT/configs" -D --no-folding -v -t "$HOME" "${STOW_PACKAGES[@]}"; then
            warn "failed to remove all configs links"
        fi
        if ! run stow -d "$ROOT" -D --no-folding -v -t "$HOME" assets; then
            warn "failed to remove assets links"
        fi
    fi

    if ! skip_stage fonts; then
        if ! run fc-cache -f; then
            warn "fc-cache failed"
        fi
    fi

    if ! skip_stage modules && [[ -f /usr/lib/gtklock/gtklock-info.so ]]; then
        if ! run sudo make -C "$ROOT/modules/gtklock" uninstall; then
            warn "failed to remove gtklock module"
        fi
    fi

    if ! skip_stage theme && command -v codium >/dev/null 2>&1; then
        if codium --list-extensions 2>/dev/null | grep -qx 'local.ash-theme'; then
            if ! run codium --uninstall-extension local.ash-theme; then
                warn "failed to remove Ash theme"
            fi
        fi
    fi

    info ""
    if $DRY_RUN; then
        info "DRY-RUN complete: no changes were made."
        return 0
    fi
    info "Stow links removed. Packages and the login shell are unchanged."
    [[ -n ${LOG:-} ]] && info "Log: $LOG"
    info "To switch back to bash: chsh -s /bin/bash"
}

parse_args() {
    while (($#)); do
        case $1 in
            --profile)
                [[ $# -ge 2 ]] || die "--profile requires a value"
                PROFILE=$2
                shift 2
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --yes|-y)
                YES=true
                shift
                ;;
            --skip)
                [[ $# -ge 2 ]] || die "--skip requires a stage list"
                local -a stages
                IFS=, read -r -a stages <<< "$2"
                local stage
                for stage in "${stages[@]}"; do
                    [[ -n $stage ]] || continue
                    [[ " ${SKIP_STAGES[*]} " == *" $stage "* ]] ||
                        die "unknown stage: $stage"
                    SKIP[$stage]=1
                done
                shift 2
                ;;
            --with)
                [[ $# -ge 2 ]] || die "--with requires a value"
                case $2 in
                    optional)
                        WITH_OPTIONAL=true
                        ;;
                    *)
                        die "unknown group: $2"
                        ;;
                esac
                shift 2
                ;;
            --aur-helper)
                [[ $# -ge 2 ]] || die "--aur-helper requires a value"
                AUR_HELPER=$2
                shift 2
                ;;
            --backup-conflicts)
                BACKUP_CONFLICTS=true
                shift
                ;;
            --uninstall)
                UNINSTALL=true
                shift
                ;;
            --verify-only)
                VERIFY_ONLY=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                die "unknown argument: $1"
                ;;
        esac
    done
}

main() {
    parse_args "$@"

    if $UNINSTALL && $VERIFY_ONLY; then
        die "--uninstall and --verify-only cannot be combined"
    fi

    if ! $UNINSTALL && ! $VERIFY_ONLY; then
        resolve_profile
        load_profiles
        check_aur_helper
    fi

    preflight

    if $UNINSTALL; then
        do_uninstall
        return 0
    fi
    if $VERIFY_ONLY; then
        verify_install
        return 0
    fi

    show_plan
    if ! $DRY_RUN; then
        confirm "Continue with installation?" || die "cancelled"
    fi
    setup_log install

    install_packages
    if ! $DRY_RUN; then
        require_after_packages
    fi
    deploy_dotfiles
    set_login_shell
    update_fonts
    install_modules
    install_theme
    verify_install
    summary
}

main "$@"
