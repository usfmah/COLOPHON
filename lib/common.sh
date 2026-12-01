#!/usr/bin/env bash
# Common logging, dry-run, and safety helpers for Colophon installer

DRY_RUN="${DRY_RUN:-0}"
AUTO_YES="${AUTO_YES:-0}"

log_info()  { printf '\033[38;2;134;181;168m==>\033[0m %s\n' "$*"; }
log_ok()    { printf '\033[38;2;163;191;139m  ✓\033[0m %s\n' "$*"; }
log_warn()  { printf '\033[38;2;220;192;127m  !\033[0m %s\n' "$*" >&2; }
log_err()   { printf '\033[38;2;212;138;124mERR\033[0m %s\n' "$*" >&2; }

run_cmd() {
    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

confirm_or_exit() {
    local prompt="$1"
    if [[ "$AUTO_YES" -eq 1 || "$DRY_RUN" -eq 1 ]]; then
        return 0
    fi
    printf '%s [y/N] ' "$prompt"
    local ans
    read -r ans
    [[ "$ans" =~ ^[Yy]$ ]]
}

read_pkg_list() {
    local file="$1"
    grep -vE '^\s*(#|$)' "$file"
}
