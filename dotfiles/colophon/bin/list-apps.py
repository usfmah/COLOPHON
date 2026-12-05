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
    if not cmd:
        return ""
    # Flatpak file-forwarding placeholders, e.g. "@@u %U @@" / "@@ @@" —
    # leaving these in makes the `sh -c` launch fail for Flatpak apps.
    cmd = re.sub(r"@@[^@]*@@", " ", cmd)
    # Desktop-entry field codes (%f, %U, %i, %c, ... and %%). Quoted
    # occurrences are intentionally left alone by requiring the code to
    # be a whole token.
    cmd = re.sub(r"(?<![^\s])%[fFuUdDnNickvm%](?![^\s])", " ", cmd)
    cmd = re.sub(r"(^|\s)%[fFuUdDnNickvm%](?=\s|$)", " ", cmd)
    # A now-dangling trailing "--" args separator (flatpak leftover).
    cmd = re.sub(r"\s--\s*$", "", cmd.rstrip())
    return cmd.strip()

def application_dirs():
    """Highest precedence first; the first entry for a given id wins."""
    dirs = []
    data_home = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    dirs.append(os.path.join(data_home, "applications"))
    # Per-user Flatpak exports (Discord, OBS, Telegram, ... on Fedora).
    dirs.append(os.path.join(data_home, "flatpak", "exports", "share", "applications"))
    xdg_dirs = os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share")
    for base in xdg_dirs.split(":"):
        if base:
            dirs.append(os.path.join(base, "applications"))
    # System Flatpak exports, and a hard-coded fallback if XDG_DATA_DIRS
    # in the compositor session does not already include them.
    dirs.append("/var/lib/flatpak/exports/share/applications")
    dirs.append("/usr/local/share/applications")
    dirs.append("/usr/share/applications")
    seen_dirs = set()
    unique = []
    for d in dirs:
        if d not in seen_dirs:
            seen_dirs.add(d)
            unique.append(d)
    return unique

def main():
    dirs = application_dirs()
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
            if app_id in seen:
                continue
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
