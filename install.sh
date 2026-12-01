#!/usr/bin/env bash
# Colophon — One-command installer for Fedora and Arch (and Arch-based distros)
set -euo pipefail

DRY_RUN=0
AUTO_YES=0
SKIP_PACKAGES=0
SKIP_FONTS=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Options:
  --dry-run          Print actions without making any changes
  --skip-packages    Skip distro package installation (dnf/pacman/AUR)
  --skip-fonts       Skip downloading Newsreader variable fonts
  -y, --yes          Skip interactive confirmation prompts
  -h, --help         Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)       DRY_RUN=1 ;;
        --skip-packages) SKIP_PACKAGES=1 ;;
        --skip-fonts)    SKIP_FONTS=1 ;;
        -y|--yes)        AUTO_YES=1 ;;
        -h|--help)       usage; exit 0 ;;
        *)               echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
    shift
done

export DRY_RUN AUTO_YES

# Support both local repo execution and curl | bash bootstrap
SCRIPT_PATH="${BASH_SOURCE[0]:-}"
if [[ -n "$SCRIPT_PATH" && -f "$SCRIPT_PATH" ]]; then
    REPO_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
else
    REPO_DIR="$HOME/.local/share/colophon/repo"
    if [[ ! -d "$REPO_DIR/.git" ]]; then
        mkdir -p "$(dirname "$REPO_DIR")"
        git clone --depth 1 https://github.com/usfmah/COLOPHON.git "$REPO_DIR"
    fi
fi

# shellcheck source=lib/common.sh
source "$REPO_DIR/lib/common.sh"
# shellcheck source=lib/distro.sh
source "$REPO_DIR/lib/distro.sh"
# shellcheck source=lib/packages.sh
source "$REPO_DIR/lib/packages.sh"
# shellcheck source=lib/fonts.sh
source "$REPO_DIR/lib/fonts.sh"
# shellcheck source=lib/dotfiles.sh
source "$REPO_DIR/lib/dotfiles.sh"

main() {
    log_info "Colophon — niri + Quickshell + foot + fish desktop installer"
    detect_distro

    if ! confirm_or_exit "Install Colophon dotfiles (existing configs will be backed up first)?"; then
        log_warn "Cancelled by user."
        exit 0
    fi

    if [[ "$SKIP_PACKAGES" -eq 0 ]]; then
        install_packages "$REPO_DIR"
    else
        log_info "Skipping package installation (--skip-packages)."
    fi

    if [[ "$SKIP_FONTS" -eq 0 ]]; then
        install_fonts
    else
        log_info "Skipping font installation (--skip-fonts)."
    fi

    backup_existing_configs
    install_dotfiles "$REPO_DIR"

    if [[ "$DRY_RUN" -eq 0 ]] && command -v niri >/dev/null 2>&1; then
        log_info "Validating niri configuration..."
        niri validate -c "$HOME/.config/niri/config.kdl"
    fi

    log_ok "Colophon installed successfully!"
    printf '\nNext steps:\n'
    printf '  1. Adjust output blocks in ~/.config/niri/config.kdl for your monitors.\n'
    printf '  2. Log out and select niri to start the full Colophon desktop.\n'
    printf '  3. To revert at any time: ./uninstall.sh\n'
}

main
