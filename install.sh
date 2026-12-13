#!/usr/bin/env bash
# Идемпотентная установка dotfiles: профили пакетов, stow, shell,
# шрифты, модуль gtklock и тема VSCodium.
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
                         профиль пакетов (по умолчанию auto:
                         vm в VirtualBox, иначе desktop)
  --dry-run              показать план, ничего не менять
  --yes, -y              не задавать вопросов
  --skip stages          пропустить этапы через запятую:
                         packages,aur,stow,shell,fonts,modules,theme,verify
  --with optional        добавить необязательные пакеты
  --aur-helper auto|yay|paru
                         чем ставить AUR-пакеты
  --backup-conflicts     сохранить конфликтующие файлы перед stow
  --uninstall            удалить stow-ссылки, модуль и тему
  --verify-only          только проверить установку
  -h, --help             показать эту справку

Примеры:
  ./install.sh --dry-run
  ./install.sh --profile vm
  ./install.sh --skip packages,aur
  ./install.sh --uninstall

Скрипт запускается обычным пользователем и сам вызывает sudo только
для pacman и установки/удаления модуля gtklock. AUR-помощник запускается
напрямую и должен быть установлен заранее.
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
    [[ -t 0 ]] || die "нужен --yes для неинтерактивного запуска"
    local answer
    read -r -p "$1 [y/N] " answer
    [[ $answer =~ ^[YyДд]$ ]]
}

require_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "не найдена команда: $1"
}

profile_file() {
    printf '%s/packages/profiles/%s.txt' "$ROOT" "$1"
}

read_list() {
    local file=$1
    [[ -f $file ]] || die "нет файла профиля: $file"
    sed -e 's/#.*//' "$file" | awk 'NF { print $1 }'
}

load_stow_packages() {
    mapfile -t STOW_PACKAGES < <(
        find "$ROOT/configs" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' |
            LC_ALL=C sort
    )
    ((${#STOW_PACKAGES[@]})) || die "в configs нет stow-пакетов"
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
            die "неизвестный профиль: $PROFILE"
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
            die "неизвестный профиль: $RESOLVED_PROFILE"
            ;;
    esac

    if $WITH_OPTIONAL; then
        files+=("$optional")
        aur_files+=("$optional_aur")
    fi

    local file
    for file in "${files[@]}" "${aur_files[@]}"; do
        [[ -f $file ]] || die "нет файла профиля: $file"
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
        [[ $pkg =~ ^[A-Za-z0-9@._+-]+$ ]] || die "некорректное имя пакета: $pkg"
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
            die "неизвестный AUR-помощник: $AUR_HELPER"
            ;;
    esac

    [[ -n $AUR_HELPER_BIN ]] && return 0
    if $DRY_RUN; then
        warn "AUR-помощник не найден; для установки нужен yay или paru"
        return 0
    fi
    die "для AUR-пакетов нужен yay или paru; установите помощник или запустите с --skip aur"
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
    flock -n 9 || die "уже выполняется другой экземпляр install.sh"
}

setup_log() {
    local kind=$1
    if $DRY_RUN; then
        return 0
    fi
    LOG="$STATE_DIR/${kind}-$(date +%Y%m%d-%H%M%S)-$$.log"
    exec > >(tee -a "$LOG") 2>&1
    info "Лог: $LOG"
}

preflight() {
    [[ $EUID -ne 0 ]] ||
        die "не запускайте install.sh от root: используйте обычного пользователя, sudo спросит пароль"
    [[ -n ${HOME:-} && $HOME != / ]] || die "HOME не задан или равен /"
    [[ $ROOT != "$HOME" ]] || die "репозиторий не должен быть домашним каталогом"
    [[ -f /etc/os-release ]] || die "нет /etc/os-release"

    # shellcheck disable=SC1091
    . /etc/os-release
    case " ${ID:-} ${ID_LIKE:-} " in
        *" arch "*)
            ;;
        *)
            die "поддерживается только Arch Linux"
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
        info "$label: нет"
    fi
}

show_plan() {
    info "Профиль: $RESOLVED_PROFILE"
    print_packages "Официальные пакеты" "${OFFICIAL[@]}"
    if skip_stage aur; then
        info "AUR-пакеты: пропущено"
    else
        print_packages "AUR-пакеты" "${AUR[@]}"
    fi
    $WITH_OPTIONAL && info "Необязательные пакеты: включены"
    ! skip_stage stow && info "stow: configs/* + assets -> $HOME"
    ! skip_stage shell && info "shell: /usr/bin/fish"
    ! skip_stage fonts && info "шрифты: fc-cache -f"
    ! skip_stage modules && info "модуль: gtklock"
    ! skip_stage theme && info "тема: Ash (если установлен codium)"
    ! skip_stage verify && info "проверки: ./scripts/check"
    if $DRY_RUN; then
        info "DRY-RUN: изменения не вносятся"
    fi
}

install_packages() {
    if ! skip_stage packages && ((${#OFFICIAL[@]})); then
        step "Официальные пакеты"
        local -a flags=(--needed)
        $YES && flags+=(--noconfirm)
        if ! run sudo pacman -S "${flags[@]}" "${OFFICIAL[@]}"; then
            die_code 3 "не удалось установить официальные пакеты"
        fi
    fi

    if ! skip_stage aur && ((${#AUR[@]})); then
        step "AUR-пакеты"
        if [[ -z $AUR_HELPER_BIN ]]; then
            if $DRY_RUN; then
                warn "AUR-помощник не найден — AUR-пакеты не будут установлены"
                return 0
            fi
            die "AUR-помощник не найден"
        fi
        local -a flags=(-S --needed)
        $YES && flags+=(--noconfirm)
        if ! run "$AUR_HELPER_BIN" "${flags[@]}" "${AUR[@]}"; then
            die_code 3 "не удалось установить AUR-пакеты"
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
        die_code 2 "не удалось разобрать конфликты stow; исправьте их вручную"
    info "Сохранено конфликтов: $moved в $backup_dir"

    if ! check_stow; then
        die_code 2 "после backup остались конфликты stow"
    fi
}

deploy_dotfiles() {
    skip_stage stow && return 0

    step "Проверка stow"
    if command -v stow >/dev/null 2>&1; then
        if ! check_stow; then
            if $BACKUP_CONFLICTS && ! $DRY_RUN; then
                backup_conflicts
            else
                die_code 2 "конфликты stow; переместите файлы или запустите с --backup-conflicts"
            fi
        fi
    elif $DRY_RUN; then
        info "stow не установлен — проверка конфликтов пропущена"
    else
        die "не найдена команда: stow"
    fi

    step "Разворачивание конфигов"
    if ! run stow -d "$ROOT/configs" --no-folding --restow -v -t "$HOME" "${STOW_PACKAGES[@]}"; then
        die_code 2 "stow не смог развернуть configs"
    fi
    if ! run stow -d "$ROOT" --no-folding --restow -v -t "$HOME" assets; then
        die_code 2 "stow не смог развернуть assets"
    fi
}

set_login_shell() {
    skip_stage shell && return 0
    local user current
    user=$(id -un)
    current=$(getent passwd "$user" | cut -d: -f7)
    if [[ $current == /usr/bin/fish ]]; then
        info "fish уже login shell"
        return 0
    fi

    step "Login shell"
    if ! run chsh -s /usr/bin/fish; then
        warn "не удалось изменить shell; выполните chsh -s /usr/bin/fish вручную"
    fi
}

update_fonts() {
    skip_stage fonts && return 0
    step "Кэш шрифтов"
    if ! run fc-cache -f; then
        warn "fc-cache завершился с ошибкой"
        return 0
    fi
    if ! $DRY_RUN; then
        local match
        match=$(fc-match 'Departure Mono' 2>/dev/null || true)
        if [[ $match != *"Departure Mono"* ]]; then
            warn "Departure Mono не найден через fc-match: $match"
        fi
    fi
}

install_modules() {
    skip_stage modules && return 0
    step "Модуль gtklock"
    local built="$ROOT/modules/gtklock/gtklock-info.so"
    local installed="/usr/lib/gtklock/gtklock-info.so"

    if ! command -v gtklock >/dev/null 2>&1; then
        warn "gtklock не установлен; модуль не устанавливается"
        return 0
    fi

    local version
    version=$(gtklock --version 2>/dev/null | head -n1 || true)
    if [[ ! $version =~ ([0-9]+)\.([0-9]+) ]]; then
        warn "не удалось определить версию gtklock; модуль не устанавливается"
        return 0
    fi
    if [[ ${BASH_REMATCH[1]} != 5 || ${BASH_REMATCH[2]} != 0 ]]; then
        warn "gtklock $version несовместим с модулем API 5.0; установка пропущена"
        return 0
    fi

    if ! run make -C "$ROOT/modules/gtklock"; then
        die_code 4 "не удалось собрать модуль gtklock"
    fi

    if $DRY_RUN; then
        run sudo make -C "$ROOT/modules/gtklock" install
        return 0
    fi

    if [[ -f $installed ]] && cmp -s "$built" "$installed"; then
        info "gtklock-info.so уже установлен"
        return 0
    fi

    if ! run sudo make -C "$ROOT/modules/gtklock" install; then
        die_code 4 "не удалось установить модуль gtklock"
    fi
}

install_theme() {
    skip_stage theme && return 0
    if ! command -v codium >/dev/null 2>&1; then
        info "codium не найден — тема Ash пропущена"
        return 0
    fi

    step "Тема VSCodium"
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
        info "тема Ash $desired уже установлена"
        return 0
    fi

    if ! run "$ROOT/modules/ash-theme/install-theme"; then
        warn "не удалось установить тему Ash"
    fi
}

verify_install() {
    skip_stage verify && return 0
    step "Проверки"

    if [[ -x "$ROOT/scripts/check" ]]; then
        if ! run "$ROOT/scripts/check"; then
            die "проверки не пройдены"
        fi
    else
        warn "scripts/check не найден или не исполняется"
    fi

    if command -v niri >/dev/null 2>&1; then
        if ! run niri validate -c "$ROOT/configs/niri/.config/niri/config.kdl"; then
            warn "niri validate завершился с ошибкой"
        fi
    fi

    if ! $DRY_RUN && ! skip_stage stow; then
        if ! check_stow; then
            warn "после установки остались конфликты stow"
        fi
    fi

    if ! $DRY_RUN; then
        if ! skip_stage shell; then
            local shell
            shell=$(getent passwd "$(id -un)" | cut -d: -f7)
            [[ $shell == /usr/bin/fish ]] || warn "login shell не fish: $shell"
        fi
        if ! skip_stage stow && [[ -e "$HOME/.config/niri/config.kdl" ]] &&
            [[ ! -L "$HOME/.config/niri/config.kdl" ]]; then
            warn "~/.config/niri/config.kdl не является symlink"
        fi
    fi
}

summary() {
    info ""
    if $DRY_RUN; then
        info "DRY-RUN завершён: изменения не вносились."
        return 0
    fi
    info "Готово."
    info "Профиль: $RESOLVED_PROFILE"
    [[ -n ${LOG:-} ]] && info "Лог: $LOG"
    info "Дальше: перезайдите в систему, чтобы fish запустил niri."
}

show_uninstall_plan() {
    info "Будет удалено:"
    info "  - stow-ссылки configs/* и assets из $HOME"
    ! skip_stage fonts && info "  - кэш шрифтов будет обновлён"
    if ! skip_stage modules && [[ -f /usr/lib/gtklock/gtklock-info.so ]]; then
        info "  - /usr/lib/gtklock/gtklock-info.so"
    fi
    if ! skip_stage theme && command -v codium >/dev/null 2>&1; then
        info "  - расширение local.ash-theme (если установлено)"
    fi
    info "Пакеты и login shell не изменяются."
}

do_uninstall() {
    show_uninstall_plan
    if ! $DRY_RUN; then
        confirm "Продолжить удаление?" || die "отменено"
    fi
    setup_log uninstall

    if ! skip_stage stow; then
        step "Удаление stow-ссылок"
        if ! run stow -d "$ROOT/configs" -D --no-folding -v -t "$HOME" "${STOW_PACKAGES[@]}"; then
            warn "не удалось удалить все ссылки configs"
        fi
        if ! run stow -d "$ROOT" -D --no-folding -v -t "$HOME" assets; then
            warn "не удалось удалить ссылки assets"
        fi
    fi

    if ! skip_stage fonts; then
        if ! run fc-cache -f; then
            warn "fc-cache завершился с ошибкой"
        fi
    fi

    if ! skip_stage modules && [[ -f /usr/lib/gtklock/gtklock-info.so ]]; then
        if ! run sudo make -C "$ROOT/modules/gtklock" uninstall; then
            warn "не удалось удалить модуль gtklock"
        fi
    fi

    if ! skip_stage theme && command -v codium >/dev/null 2>&1; then
        if codium --list-extensions 2>/dev/null | grep -qx 'local.ash-theme'; then
            if ! run codium --uninstall-extension local.ash-theme; then
                warn "не удалось удалить тему Ash"
            fi
        fi
    fi

    info ""
    if $DRY_RUN; then
        info "DRY-RUN завершён: изменения не вносились."
        return 0
    fi
    info "Stow-ссылки удалены. Пакеты и login shell не изменены."
    [[ -n ${LOG:-} ]] && info "Лог: $LOG"
    info "Чтобы вернуть bash: chsh -s /bin/bash"
}

parse_args() {
    while (($#)); do
        case $1 in
            --profile)
                [[ $# -ge 2 ]] || die "для --profile нужно значение"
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
                [[ $# -ge 2 ]] || die "для --skip нужен список этапов"
                local -a stages
                IFS=, read -r -a stages <<< "$2"
                local stage
                for stage in "${stages[@]}"; do
                    [[ -n $stage ]] || continue
                    [[ " ${SKIP_STAGES[*]} " == *" $stage "* ]] ||
                        die "неизвестный этап: $stage"
                    SKIP[$stage]=1
                done
                shift 2
                ;;
            --with)
                [[ $# -ge 2 ]] || die "для --with нужно значение"
                case $2 in
                    optional)
                        WITH_OPTIONAL=true
                        ;;
                    *)
                        die "неизвестная группа: $2"
                        ;;
                esac
                shift 2
                ;;
            --aur-helper)
                [[ $# -ge 2 ]] || die "для --aur-helper нужно значение"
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
                die "неизвестный аргумент: $1"
                ;;
        esac
    done
}

main() {
    parse_args "$@"

    if $UNINSTALL && $VERIFY_ONLY; then
        die "нельзя совмещать --uninstall и --verify-only"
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
        confirm "Продолжить установку?" || die "отменено"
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
