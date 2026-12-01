#!/usr/bin/env bash
# Distro detection for Fedora and Arch / Arch-based distributions

DISTRO_FAMILY=""
DISTRO_ID=""
DISTRO_NAME=""

detect_distro() {
    if [[ ! -r /etc/os-release ]]; then
        log_err "Cannot read /etc/os-release; unsupported OS."
        return 1
    fi

    # shellcheck disable=SC1091
    source /etc/os-release
    DISTRO_ID="${ID:-unknown}"
    DISTRO_NAME="${PRETTY_NAME:-$DISTRO_ID}"
    local id_like="${ID_LIKE:-}"

    case "$DISTRO_ID" in
        fedora)
            DISTRO_FAMILY="fedora"
            ;;
        arch|cachyos|endeavouros|manjaro|garuda|artix|arcolinux)
            DISTRO_FAMILY="arch"
            ;;
        *)
            if [[ "$id_like" == *fedora* ]]; then
                DISTRO_FAMILY="fedora"
            elif [[ "$id_like" == *arch* ]]; then
                DISTRO_FAMILY="arch"
            else
                log_err "Unsupported distro: $DISTRO_NAME (ID=$DISTRO_ID, ID_LIKE=$id_like)."
                log_err "Colophon supports Fedora and Arch (including Arch-based distros)."
                return 1
            fi
            ;;
    esac

    log_info "Detected distro: $DISTRO_NAME (family: $DISTRO_FAMILY)"
}
