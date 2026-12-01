#!/usr/bin/env bash
# Colophon — Uninstall and restore the latest backup
set -euo pipefail

DRY_RUN=0
BACKUP_DIR=""

usage() {
    cat <<'EOF'
Usage: ./uninstall.sh [OPTIONS]

Options:
  --dry-run             Print actions without making any changes
  --backup-dir <path>   Restore a specific backup directory (defaults to latest)
  -h, --help            Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=1
            ;;
        --backup-dir)
            shift
            BACKUP_DIR="${1:-}"
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage
            exit 1
            ;;
    esac
    shift
done

export DRY_RUN

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

BACKUP_BASE="$HOME/.local/state/colophon/backups"
if [[ -z "$BACKUP_DIR" && -f "$BACKUP_BASE/latest" ]]; then
    BACKUP_DIR="$(cat "$BACKUP_BASE/latest")"
fi

log_info "Removing Colophon installed files..."
run_cmd rm -rf \
    "$HOME/.config/quickshell/colophon" \
    "$HOME/.local/share/colophon/bin" \
    "$HOME/.local/share/icons/colophon" \
    "$HOME/.local/share/wallpapers/colophon.png"

if [[ -n "$BACKUP_DIR" && -d "$BACKUP_DIR" ]]; then
    log_info "Restoring previous configs from $BACKUP_DIR..."
    [[ -d "$BACKUP_DIR/niri" ]] && run_cmd cp -a "$BACKUP_DIR/niri/." "$HOME/.config/niri/"
    [[ -d "$BACKUP_DIR/foot" ]] && run_cmd cp -a "$BACKUP_DIR/foot/." "$HOME/.config/foot/"
    [[ -d "$BACKUP_DIR/quickshell-colophon" ]] && run_cmd cp -a "$BACKUP_DIR/quickshell-colophon" "$HOME/.config/quickshell/colophon"
    [[ -f "$BACKUP_DIR/fish_prompt.fish" ]] && run_cmd cp -a "$BACKUP_DIR/fish_prompt.fish" "$HOME/.config/fish/functions/fish_prompt.fish"
    [[ -f "$BACKUP_DIR/fish_title.fish" ]] && run_cmd cp -a "$BACKUP_DIR/fish_title.fish" "$HOME/.config/fish/functions/fish_title.fish"
    [[ -f "$BACKUP_DIR/99-colophon.fish" ]] && run_cmd cp -a "$BACKUP_DIR/99-colophon.fish" "$HOME/.config/fish/conf.d/99-colophon.fish"
    [[ -d "$BACKUP_DIR/xso25" ]] && run_cmd cp -a "$BACKUP_DIR/xso25/." "$HOME/.config/xso25/"
    log_ok "Previous configs restored."
else
    log_warn "No backup directory found in $BACKUP_BASE; removed Colophon files only."
fi
