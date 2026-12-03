# Colophon SDDM Theme

A Colophon preset for [`sddm-astronaut-theme`](https://github.com/Keyitdev/sddm-astronaut-theme) — slate `#13151b` surfaces, `#060709` backdrop, warm parchment `#e7e2d7` / `#b9b3a7` text, `IBM Plex Sans`, and verdigris `#86b5a8` accents.

## Files

- `colophon.conf` — Theme configuration for `sddm-astronaut-theme/Themes/colophon.conf`
- `sddm.conf.d/00-x11.conf` — Uses X11 greeter for reliable multi-monitor support on NVIDIA GPUs (while still launching Wayland niri sessions)
- `sddm.conf.d/10-theme.conf` — Sets `Current=sddm-astronaut-theme`
- `sddm.conf.d/20-virtualkbd.conf` — Enables `qtvirtualkeyboard`
- `sddm.conf.d/30-sessions.conf` — Restricts SDDM session picker to `/usr/local/share/wayland-sessions` (niri only)

## Install (Fedora)

```bash
# 1. Install SDDM and Qt6 theme dependencies
sudo dnf install -y sddm sddm-x11 qt6-qtsvg qt6-qtvirtualkeyboard qt6-qtmultimedia

# 2. Install sddm-astronaut-theme and fonts
sudo git clone -b master --depth 1 https://github.com/Keyitdev/sddm-astronaut-theme.git /usr/share/sddm/themes/sddm-astronaut-theme
sudo cp -r /usr/share/sddm/themes/sddm-astronaut-theme/Fonts/* /usr/share/fonts/
sudo fc-cache -f

# 3. Apply the Colophon theme preset & wallpaper
sudo cp dotfiles/sddm/colophon.conf /usr/share/sddm/themes/sddm-astronaut-theme/Themes/colophon.conf
sudo cp assets/wallpaper.png /usr/share/sddm/themes/sddm-astronaut-theme/Backgrounds/colophon.png
sudo sed -i 's|^ConfigFile=.*|ConfigFile=Themes/colophon.conf|' /usr/share/sddm/themes/sddm-astronaut-theme/metadata.desktop
sudo sed -i 's/Screen\.ScreenWidth/Screen.width/g' /usr/share/sddm/themes/sddm-astronaut-theme/Main.qml

# 4. Install SDDM drop-in configs and Niri-only session entry
sudo mkdir -p /etc/sddm.conf.d /usr/local/share/wayland-sessions /usr/local/share/xsessions
sudo cp dotfiles/sddm/sddm.conf.d/*.conf /etc/sddm.conf.d/
sudo cp /usr/share/wayland-sessions/niri.desktop /usr/local/share/wayland-sessions/niri.desktop

# 5. Preview before switching
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/sddm-astronaut-theme

# 6. Enable SDDM (disable your previous display manager first if needed)
sudo systemctl enable sddm.service
```
