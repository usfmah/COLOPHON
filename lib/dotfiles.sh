#!/usr/bin/env bash
# Backup, install, and uninstall helpers for Colophon dotfiles

BACKUP_BASE="$HOME/.local/state/colophon/backups"

backup_existing_configs() {
    local ts
    ts=$(date +%Y%m%d-%H%M%S)
    local bdir="$BACKUP_BASE/$ts"
    log_info "Backing up existing configs to $bdir..."
    run_cmd mkdir -p "$bdir"

    local items=(
        "$HOME/.config/niri:niri"
        "$HOME/.config/foot:foot"
        "$HOME/.config/quickshell/colophon:quickshell-colophon"
        "$HOME/.config/fish/functions/fish_prompt.fish:fish_prompt.fish"
        "$HOME/.config/fish/functions/fish_title.fish:fish_title.fish"
        "$HOME/.config/fish/conf.d/99-colophon.fish:99-colophon.fish"
        "$HOME/.config/xso25:xso25"
    )

    for entry in "${items[@]}"; do
        local src="${entry%%:*}"
        local name="${entry##*:}"
        if [[ -e "$src" ]]; then
            run_cmd cp -a "$src" "$bdir/$name"
        fi
    done

    if [[ "$DRY_RUN" -eq 0 ]]; then
        printf '%s\n' "$bdir" > "$BACKUP_BASE/latest"
    fi
    log_ok "Backup saved: $bdir"
}

install_dotfiles() {
    local repo_dir="$1"
    log_info "Installing Colophon dotfiles..."

    run_cmd mkdir -p \
        "$HOME/.config/niri" \
        "$HOME/.config/foot" \
        "$HOME/.config/quickshell/colophon" \
        "$HOME/.config/fish/functions" \
        "$HOME/.config/fish/conf.d" \
        "$HOME/.config/xso25" \
        "$HOME/.local/share/colophon/bin" \
        "$HOME/.local/state/colophon" \
        "$HOME/.local/share/wallpapers" \
        "$HOME/.local/share/icons"

    run_cmd cp -a "$repo_dir/dotfiles/niri/config.kdl" "$HOME/.config/niri/config.kdl"
    run_cmd cp -a "$repo_dir/dotfiles/foot/foot.ini" "$HOME/.config/foot/foot.ini"
    run_cmd cp -a "$repo_dir/dotfiles/quickshell/colophon/." "$HOME/.config/quickshell/colophon/"
    run_cmd cp -a "$repo_dir/dotfiles/fish/functions/fish_prompt.fish" "$HOME/.config/fish/functions/fish_prompt.fish"
    run_cmd cp -a "$repo_dir/dotfiles/fish/functions/fish_title.fish" "$HOME/.config/fish/functions/fish_title.fish"
    run_cmd cp -a "$repo_dir/dotfiles/fish/conf.d/99-colophon.fish" "$HOME/.config/fish/conf.d/99-colophon.fish"
    run_cmd cp -a "$repo_dir/dotfiles/xso25/." "$HOME/.config/xso25/"
    run_cmd cp -a "$repo_dir/dotfiles/colophon/bin/." "$HOME/.local/share/colophon/bin/"
    run_cmd chmod +x "$HOME/.local/share/colophon/bin/"*
    run_cmd cp -a "$repo_dir/assets/wallpaper.png" "$HOME/.local/share/wallpapers/colophon.png"

    log_info "Generating Colophon monogram icon theme..."
    run_cmd python3 "$HOME/.local/share/colophon/bin/generate-icons.py" "$HOME/.local/share/icons/colophon"

    log_ok "Dotfiles, wallpaper, helper scripts, and monogram icons installed."
}
