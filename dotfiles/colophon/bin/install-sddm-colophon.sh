#!/usr/bin/env bash
# Colophon SDDM installer (root). Follows dotfiles/sddm/README.md from
# https://github.com/usfmah/COLOPHON (commit ba06725) exactly:
#   dnf deps -> sddm-astronaut-theme -> colophon.conf preset + wallpaper
#   -> metadata/Desktop sed fixes -> /etc/sddm.conf.d drop-ins
#   -> Niri-only session dir -> enable sddm.service
# Run: sudo ~/.local/share/colophon/install-sddm-colophon.sh
# Rollback (from a TTY if the greeter ever fails):
#   sudo systemctl enable gdm.service && sudo reboot
set -euo pipefail

if [[ "$(id -u)" -ne 0 ]]; then
    echo "Run with sudo: sudo $0" >&2
    exit 1
fi

REPO="${COLOPHON_REPO:-/home/usfmah/COLOPHON}"
THEME_DIR="/usr/share/sddm/themes/sddm-astronaut-theme"
TS="$(date +%Y%m%d-%H%M%S)"

# --- Recovery path FIRST (before touching the display manager) -------------
PREV_DM="$(readlink -f /etc/systemd/system/display-manager.service || true)"
printf '%s\n' "$PREV_DM" > /etc/colophon-display-manager-previous.txt
cat > /etc/colophon-display-manager-rollback.txt <<'EOF'
If the SDDM greeter fails at boot:
  1. Switch to a TTY: Ctrl+Alt+F3 (log in with your normal password)
  2. Restore the previous display manager:
       sudo systemctl enable --force gdm.service
       sudo reboot
  3. Or re-enable SDDM after fixing config:
       sudo systemctl enable --force sddm.service
EOF
echo "Previous display manager: ${PREV_DM:-none} (rollback notes in /etc/colophon-display-manager-rollback.txt)"

# --- 1. Packages -------------------------------------------------------------
dnf install -y sddm sddm-x11 qt6-qtsvg qt6-qtvirtualkeyboard qt6-qtmultimedia

# --- 2. Theme + fonts ---------------------------------------------------------
if [[ ! -d "$THEME_DIR" ]]; then
    git clone -b master --depth 1 https://github.com/Keyitdev/sddm-astronaut-theme.git "$THEME_DIR"
fi
cp -a "$THEME_DIR/Fonts/." /usr/share/fonts/
fc-cache -f

# --- 3. Colophon preset, wallpaper, upstream sed fixes ------------------------
cp "$REPO/dotfiles/sddm/colophon.conf" "$THEME_DIR/Themes/colophon.conf"
cp "$REPO/assets/wallpaper.png" "$THEME_DIR/Backgrounds/colophon.png"
sed -i 's|^ConfigFile=.*|ConfigFile=Themes/colophon.conf|' "$THEME_DIR/metadata.desktop"
if grep -q 'Screen\.ScreenWidth' "$THEME_DIR/Main.qml"; then
    sed -i 's/Screen\.ScreenWidth/Screen.width/g' "$THEME_DIR/Main.qml"
else
    echo "WARN: Screen.ScreenWidth pattern not found in Main.qml (upstream may have fixed it)" >&2
fi

# --- 4. Drop-in configs + Niri-only sessions ----------------------------------
mkdir -p /etc/sddm.conf.d /usr/local/share/wayland-sessions /usr/local/share/xsessions
if compgen -G '/etc/sddm.conf.d/*.conf' >/dev/null; then
    cp -a /etc/sddm.conf.d "/etc/sddm.conf.d.bak.${TS}"
    echo "Backed up existing /etc/sddm.conf.d to /etc/sddm.conf.d.bak.${TS}"
fi
cp "$REPO"/dotfiles/sddm/sddm.conf.d/*.conf /etc/sddm.conf.d/
cp /usr/share/wayland-sessions/niri.desktop /usr/local/share/wayland-sessions/niri.desktop

# --- 5. Verify unit, then enable ----------------------------------------------
systemd-analyze verify sddm.service || echo "WARN: systemd-analyze verify reported issues above" >&2

# Optional greeter preview (needs a display; non-fatal, time-boxed so it
# can never hang the installer waiting for a window to be closed):
if timeout 15 sddm-greeter-qt6 --test-mode --theme "$THEME_DIR" >/dev/null 2>&1; then
    echo "Greeter test-mode: OK (exited within preview window)"
else
    echo "Greeter test-mode: skipped/failed/timed out in this session (run it from a graphical terminal to preview)"
fi

# --force replaces the existing display-manager.service symlink (GDM);
# plain `enable` refuses while that symlink points at another DM.
systemctl enable --force sddm.service
echo "SDDM enabled: $(systemctl is-enabled sddm.service)"
echo "display-manager -> $(readlink -f /etc/systemd/system/display-manager.service)"
echo "Done. Reboot or log out to reach the SDDM greeter (Niri session only)."
