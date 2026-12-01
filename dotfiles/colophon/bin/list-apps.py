#!/usr/bin/env python3
import os, glob, json, configparser, re

# Real niri bindings mapped from ~/colophon2/baseline/binds.kdl
KEY_MAP = {
    "foot": "Super ↵",
    "footclient": "Super ↵",
    "alacritty": "Super ↵",
    "brave-browser": "Super B",
    "firefox": "Super B",
    "org.mozilla.firefox": "Super B",
    "org.kde.dolphin": "Super E",
    "org.gnome.nautilus": "Super E",
    "thunar": "Super E",
    "waypaper": "Super Shift W",
    "org.gnome.calculator": "Calc",
    "wlogout": "Super Esc",
}

RECENT_PATH = os.path.expanduser("~/.local/state/colophon/launcher-recent.json")
DEFAULT_RECENT = ["foot", "nvim", "brave-browser", "org.kde.dolphin", "btop"]

def load_recent():
    try:
        data = json.load(open(RECENT_PATH))
        if isinstance(data, list) and data:
            return data
    except Exception:
        pass
    return DEFAULT_RECENT

def clean_exec(cmd):
    return re.sub(r"\s*%[fFuUdDnNickvm]", "", cmd).strip()

def main():
    dirs = [
        "/usr/share/applications",
        os.path.expanduser("~/.local/share/applications"),
        "/var/lib/flatpak/exports/share/applications",
    ]
    seen = {}
    for d in dirs:
        if not os.path.isdir(d):
            continue
        for path in glob.glob(os.path.join(d, "*.desktop")):
            cp = configparser.ConfigParser(interpolation=None)
            try:
                cp.read(path, encoding="utf-8")
            except Exception:
                continue
            if "Desktop Entry" not in cp:
                continue
            e = cp["Desktop Entry"]
            if e.get("Type") != "Application":
                continue
            if e.get("NoDisplay", "").lower() == "true" or e.get("Hidden", "").lower() == "true":
                continue
            name = e.get("Name", "").strip()
            exec_cmd = clean_exec(e.get("Exec", ""))
            if not name or not exec_cmd:
                continue
            app_id = os.path.splitext(os.path.basename(path))[0]
            desc = (e.get("GenericName") or e.get("Comment") or "").strip()
            terminal = e.get("Terminal", "").lower() == "true"
            key = KEY_MAP.get(app_id.lower(), KEY_MAP.get(name.lower(), ""))
            seen[app_id] = {
                "id": app_id,
                "name": name,
                "desc": desc,
                "exec": exec_cmd,
                "terminal": terminal,
                "initial": name[0].upper(),
                "key": key,
            }

    recent = load_recent()
    recent_rank = {aid: i for i, aid in enumerate(recent)}
    apps = list(seen.values())
    apps.sort(key=lambda a: (recent_rank.get(a["id"], 9999), a["name"].lower()))
    print(json.dumps({"apps": apps, "recent": recent}))

if __name__ == "__main__":
    main()
