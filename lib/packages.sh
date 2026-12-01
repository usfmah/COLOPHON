#!/usr/bin/env bash
# Package installation for Fedora (dnf) and Arch / Arch-based (pacman + yay/paru)

install_packages() {
    local repo_dir="$1"
    local sudo_cmd=()
    if [[ "$(id -u)" -ne 0 ]]; then
        sudo_cmd=(sudo)
    fi

    if [[ "$DISTRO_FAMILY" == "fedora" ]]; then
        log_info "Installing Fedora packages from packages/fedora.txt..."
        local pkgs=()
        mapfile -t pkgs < <(read_pkg_list "$repo_dir/packages/fedora.txt")
        run_cmd "${sudo_cmd[@]}" dnf install -y --skip-unavailable "${pkgs[@]}"
    elif [[ "$DISTRO_FAMILY" == "arch" ]]; then
        log_info "Installing Arch packages from packages/arch.txt..."
        local pkgs=()
        mapfile -t pkgs < <(read_pkg_list "$repo_dir/packages/arch.txt")
        run_cmd "${sudo_cmd[@]}" pacman -Sy --needed --noconfirm "${pkgs[@]}"

        local aur_pkgs=()
        mapfile -t aur_pkgs < <(read_pkg_list "$repo_dir/packages/aur.txt")
        if [[ "${#aur_pkgs[@]}" -gt 0 ]]; then
            if command -v paru >/dev/null 2>&1; then
                log_info "Installing AUR packages via paru..."
                run_cmd paru -S --needed --noconfirm "${aur_pkgs[@]}"
            elif command -v yay >/dev/null 2>&1; then
                log_info "Installing AUR packages via yay..."
                run_cmd yay -S --needed --noconfirm "${aur_pkgs[@]}"
            else
                log_warn "Neither paru nor yay found. Install AUR packages manually: ${aur_pkgs[*]}"
            fi
        fi
    fi
}
