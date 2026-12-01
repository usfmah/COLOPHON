#!/usr/bin/env python3
"""Generate the Colophon monogram SVG icon theme.

Matches the launcher's 34x34 glass monogram tile:
- Rounded glass square (#13151b base + subtle vertical highlight gradient + 1px white@10% border)
- Italic Newsreader serif initial in parchment (#b9b3a7)
- Inherits the user's current icon theme (breeze-dark, kora, Adwaita, hicolor)
"""
import os, sys

SVG_TMPL = """<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.07"/>
      <stop offset="100%" stop-color="#ffffff" stop-opacity="0.01"/>
    </linearGradient>
  </defs>
  <rect x="1" y="1" width="62" height="62" rx="16" fill="#13151b"/>
  <rect x="1" y="1" width="62" height="62" rx="16" fill="url(#g)" stroke="#ffffff" stroke-opacity="0.10" stroke-width="1.5"/>
  <text x="32" y="42" text-anchor="middle" font-family="Newsreader, Georgia, serif" font-style="italic" font-weight="400" font-size="34" fill="#b9b3a7">{initial}</text>
</svg>
"""

INDEX_THEME = """[Icon Theme]
Name=Colophon
Comment=Colophon monogram serif icon theme
Inherits=breeze-dark,kora,Adwaita,hicolor
Directories=scalable/apps

[scalable/apps]
Size=64
MinSize=16
MaxSize=256
Context=Applications
Type=Scalable
"""

APPS = {
    "foot": "F",
    "org.codeberg.dnkl.foot": "F",
    "footclient": "F",
    "alacritty": "A",
    "Alacritty": "A",
    "nvim": "N",
    "neovim": "N",
    "firefox": "F",
    "org.mozilla.firefox": "F",
    "brave-browser": "B",
    "org.kde.dolphin": "D",
    "org.gnome.Nautilus": "F",
    "system-file-manager": "F",
    "btop": "B",
    "obsidian": "O",
    "md.obsidian.Obsidian": "O",
    "zathura": "Z",
    "org.pwmt.zathura": "Z",
    "vesktop": "V",
    "discord": "D",
    "org.telegram.desktop": "T",
    "steam": "S",
    "waypaper": "W",
    "org.gnome.Calculator": "C",
    "org.gnome.Settings": "S",
    "preferences-system": "S",
}

def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/.local/share/icons/colophon")
    apps_dir = os.path.join(out_dir, "scalable", "apps")
    os.makedirs(apps_dir, exist_ok=True)
    with open(os.path.join(out_dir, "index.theme"), "w") as f:
        f.write(INDEX_THEME)
    for icon_name, initial in APPS.items():
        with open(os.path.join(apps_dir, f"{icon_name}.svg"), "w") as f:
            f.write(SVG_TMPL.format(initial=initial))
    print(f"Generated {len(APPS)} Colophon monogram icons in {out_dir}")

if __name__ == "__main__":
    main()
