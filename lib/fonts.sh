#!/usr/bin/env bash
# Install Newsreader variable fonts (Regular & Italic) into ~/.local/share/fonts/Newsreader

install_fonts() {
    local font_dir="$HOME/.local/share/fonts/Newsreader"
    local base_url="https://raw.githubusercontent.com/productiontype/Newsreader/master/fonts/variable/ttf"

    if [[ -f "$font_dir/Newsreader[opsz,wght].ttf" && -f "$font_dir/Newsreader-Italic[opsz,wght].ttf" ]]; then
        log_ok "Newsreader variable fonts already installed in $font_dir"
        return 0
    fi

    log_info "Installing Newsreader variable fonts into $font_dir..."
    run_cmd mkdir -p "$font_dir"
    run_cmd curl -fsSL "$base_url/Newsreader%5Bopsz%2Cwght%5D.ttf" -o "$font_dir/Newsreader[opsz,wght].ttf"
    run_cmd curl -fsSL "$base_url/Newsreader-Italic%5Bopsz%2Cwght%5D.ttf" -o "$font_dir/Newsreader-Italic[opsz,wght].ttf"

    if command -v fc-cache >/dev/null 2>&1; then
        run_cmd fc-cache -f "$HOME/.local/share/fonts"
    fi
    log_ok "Newsreader variable fonts installed."
}
