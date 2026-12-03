# Colophon

> A quiet, editorial Wayland desktop for **niri** — slate surfaces, parchment typography, and a single verdigris accent (`#86b5a8`).

Built with **niri**, a custom **Quickshell (QML)** shell, **foot**, and **fish**. Designed for dual-monitor setups and lightweight enough for a 3 GB VRAM GPU.

![Colophon Desktop](assets/screenshots/desktop.png)

---

## Screenshots

| Work (`foot` + `fish` + 1.5px focus ring) | Launcher (`>` fish · `=` calculator) |
|---|---|
| ![Work](assets/screenshots/work.png) | ![Launcher](assets/screenshots/launcher.png) |

| Quick Settings (live audio, network, gauges) | Notifications (isolated D-Bus toast) |
|---|---|
| ![Quick Settings](assets/screenshots/quick-settings.png) | ![Notifications](assets/screenshots/notifications.png) |

---

## What's Included

- **Compositor (`dotfiles/niri/config.kdl`):** `gaps 14`, `0.55` default column width, `1.5px` verdigris focus ring (only focus signal — unfocused windows are never dimmed), `10px` rounded corners, native `niri 26.04` `background-effect` blur & shadows, `160ms ease-out-cubic` window animations with critically damped (`1.0`) workspace springs.
- **Custom Quickshell Shell (`dotfiles/quickshell/colophon/`):**
  - **Top Bar (Level 2 Hairline):** Multi-monitor via `Variants`, `λ` launcher button, Roman-numeral workspaces (`I`, `II`, `III`, …) with expanded active column-width strip, centered title with `18×18` serif monogram tile & `1/N` column position, live CPU%/GPU° readings, MPRIS media shortcut (shows active track/video from YouTube, SoundCloud, Spotify, X, Facebook, etc. — click to play/pause, right-click next, middle-click previous), 4-bar volume glyph, `eth` status dot, date, and lining-numeral `Newsreader` clock.
  - **Launcher (`Mod+\`` / `Mod+Ctrl+Return`):** Fuzzy desktop app search, matched-letter verdigris highlighting, real niri keybind hints, `>` prefix to run in fish, `=` prefix live calculator, `140ms` fade + `6px` drop.
  - **Quick Settings (click clock):** Live hostname/OS/uptime header, 2×2 toggles (Ethernet via `nmcli`, Bluetooth via `bluetoothctl`, Do Not Disturb, Night Light), draggable Output/Input PipeWire sliders (`wpctl`), `power-profiles-daemon` segmented control, monochrome StatusNotifier `tray` chips, 4 hairline gauges (`cpu`, `gpu` VRAM+temp, `mem`, `disk`), and Lock/Suspend/Log out/Reboot/Power off row.
  - **Notifications:** One-at-a-time top-right glass card, `6s` timeout, click to dismiss, DND-aware, `5×5` verdigris unread dot in the clock.
  - **Live Background Readout:** Renders `COLOPHON`, hostname, OS/kernel, compositor/shell, GPU temp, and uptime on `WlrLayer.Background` so it naturally disappears behind the first window.
- **SDDM Login Theme (`dotfiles/sddm/`):** Colophon preset (`colophon.conf`) for `sddm-astronaut-theme` with drop-in configs for multi-monitor support, virtual keyboard, and Niri-only sessions (see [`dotfiles/sddm/README.md`](dotfiles/sddm/README.md)).
- **Terminal & Shell (`foot` + `fish`):** `IBM Plex Mono` 11pt (`24px` line-height), `alpha=0.92`, exact Colophon ANSI + bright palette, 2-line `λ` fish prompt with git branch/ahead/dirty status and right-aligned timestamp/duration, plus `fish_title`.
- **Wallpaper & Monogram Icon Theme:** Static 1920×1080 Euclid *Elements I.1* wallpaper (`assets/wallpaper.png`) + `generate-icons.py` generating italic serif monogram SVGs into `~/.local/share/icons/colophon`.

---

## Quick Install (Fedora & Arch / Arch-based)

```bash
git clone https://github.com/usfmah/COLOPHON.git
cd COLOPHON
./install.sh --dry-run   # preview changes first
./install.sh             # backs up existing configs automatically
```

Or one-liner:

```bash
curl -fsSL https://raw.githubusercontent.com/usfmah/COLOPHON/main/install.sh | bash
```

### Installer Flags
- `--dry-run` — show every action without touching the system
- `--skip-packages` — install dotfiles & fonts only
- `--skip-fonts` — skip downloading `Newsreader` variable fonts
- `-y, --yes` — non-interactive mode

### Uninstall / Rollback
Every install creates a timestamped backup in `~/.local/state/colophon/backups/<timestamp>`. Restore it in one command:

```bash
./uninstall.sh
```

---

## Post-Install Notes
1. **Monitor outputs:** `dotfiles/niri/config.kdl` includes `output "DP-1"` (1920×1080) and `output "HDMI-A-1"` (2560×1440) from the reference workstation. Update those `output` blocks in `~/.config/niri/config.kdl` to match your displays (`niri msg outputs`).
2. **Default terminal shortcut:** `Mod+Return` calls `~/.config/xso25/bin/terminal`, which reads `TERMINAL` from `~/.config/xso25/settings.sh` (change to `foot` if desired).
3. **Typography:** Uses `Newsreader` (variable `opsz`), `IBM Plex Sans`, `IBM Plex Mono`, and `Noto Serif` (italic `λ`/`Γ` fallback).

---

## Tested Environments

| Environment | What Was Tested | Status |
|---|---|---|
| **Fedora 44 Workstation (live + nested niri 26.04)** | Full desktop visual & behavioral verification (Top Bar Level 1 & 2, `foot`, `fish`, Launcher, Quick Settings, Notifications, Background Readout, dual-monitor) | Verified |
| **Fedora 44 (`fedora:44` Docker container)** | `install.sh --dry-run`, `install.sh --skip-packages --skip-fonts -y`, `uninstall.sh` backup & restore | Verified |
| **Arch Linux (`archlinux:latest` Docker container)** | `install.sh --dry-run`, `install.sh --skip-packages --skip-fonts -y`, `uninstall.sh` backup & restore | Verified |
| **Static Analysis (`shellcheck`)** | `install.sh`, `uninstall.sh`, `lib/*.sh`, `dotfiles/colophon/bin/qs-colophon` | Passed (0 warnings) |

*Note: Full GUI/AUR package installation on Arch (`quickshell-git` via `paru`/`yay`) has not been run on a bare-metal Arch host; container tests verify distro detection, command planning (`--dry-run`), dotfile deployment, icon generation, backup, and rollback.*

---

## License

[MIT](LICENSE)
