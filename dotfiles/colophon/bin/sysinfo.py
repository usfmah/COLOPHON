#!/usr/bin/env python3
import os, re, json, socket, subprocess, glob

def run(cmd, timeout=2.0):
    try:
        return subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL, timeout=timeout).strip()
    except Exception:
        return ""

def get_os_short():
    name, ver = "fedora", "44"
    try:
        for line in open("/etc/os-release"):
            if line.startswith("ID="):
                name = line.split("=", 1)[1].strip().strip('"').lower()
            elif line.startswith("VERSION_ID="):
                ver = line.split("=", 1)[1].strip().strip('"')
    except Exception:
        pass
    return f"{name} {ver}"

def get_uptime():
    try:
        secs = int(float(open("/proc/uptime").read().split()[0]))
    except Exception:
        secs = 0
    days, rem = divmod(secs, 86400)
    hours, rem = divmod(rem, 3600)
    mins = rem // 60
    if days > 0:
        short = f"up {days}d {hours}h"
        long_s = f"up {days} days, {hours}:{mins:02d}"
    else:
        short = f"up {hours}h {mins}m"
        long_s = f"up {hours}h {mins:02d}m"
    return short, long_s

def get_eth():
    out = run(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE", "device"])
    iface = ""
    connected = False
    for line in out.splitlines():
        parts = line.split(":")
        if len(parts) >= 3 and parts[1] == "ethernet":
            iface = parts[0]
            if parts[2] == "connected":
                connected = True
                break
    if not connected:
        return {"on": False, "iface": iface, "sub": "disconnected"}
    speed_s = ""
    try:
        spd = int(open(f"/sys/class/net/{iface}/speed").read().strip())
        if spd >= 1000:
            speed_s = f"{spd // 1000} Gb/s"
        elif spd > 0:
            speed_s = f"{spd} Mb/s"
    except Exception:
        pass
    sub = f"{iface} · {speed_s}" if speed_s else iface
    return {"on": True, "iface": iface, "sub": sub}

def get_bt():
    out = run(["bluetoothctl", "show"])
    powered = "Powered: yes" in out
    if not powered:
        return {"on": False, "sub": "off"}
    paired = run(["bluetoothctl", "devices", "Paired"])
    cnt = len([l for l in paired.splitlines() if l.strip().startswith("Device ")])
    return {"on": True, "sub": f"{cnt} paired"}

def get_battery():
    for path in sorted(glob.glob("/sys/class/power_supply/BAT*")):
        try:
            present = open(os.path.join(path, "present")).read().strip()
            if present not in ("1", "yes", "True"):
                continue
        except Exception:
            pass
        pct = None
        try:
            pct = int(open(os.path.join(path, "capacity")).read().strip())
        except Exception:
            try:
                now = int(open(os.path.join(path, "energy_now")).read().strip())
                full = int(open(os.path.join(path, "energy_full")).read().strip())
                if full > 0:
                    pct = round(now * 100 / full)
            except Exception:
                pass
        if pct is None:
            continue
        raw_status = ""
        try:
            raw_status = open(os.path.join(path, "status")).read().strip().lower()
        except Exception:
            pass
        status_map = {
            "charging": "charging",
            "discharging": "discharging",
            "full": "full",
            "not charging": "not-charging",
        }
        return {
            "present": True,
            "pct": max(0, min(100, pct)),
            "status": status_map.get(raw_status, "unknown" if raw_status else ""),
        }
    return {"present": False, "pct": 0, "status": ""}

def get_power_profile():
    p = run(["powerprofilesctl", "get"]).strip()
    if p in ("power-saver", "balanced", "performance"):
        return p
    return "balanced"

def get_wp_node(target, fallback_name):
    vol_out = run(["wpctl", "get-volume", target])
    vol = 50
    muted = "MUTED" in vol_out
    m = re.search(r"Volume:\s*([0-9.]+)", vol_out)
    if m:
        vol = max(0, min(100, round(float(m.group(1)) * 100)))
    insp = run(["wpctl", "inspect", target])
    name = fallback_name
    for key in ("node.nick", "node.description", "device.description"):
        mm = re.search(rf'{re.escape(key)}\s*=\s*"([^"]+)"', insp)
        if mm and mm.group(1).strip():
            name = mm.group(1).strip()
            break
    if len(name) > 22:
        name = name[:21] + "…"
    return {"name": name, "vol": vol, "muted": muted}

def get_cpu_temp():
    for hw in sorted(glob.glob("/sys/class/hwmon/hwmon*")):
        try:
            nm = open(os.path.join(hw, "name")).read().strip()
            if nm in ("coretemp", "k10temp", "zenpower", "acpitz"):
                t = int(open(os.path.join(hw, "temp1_input")).read().strip())
                return round(t / 1000)
        except Exception:
            pass
    return 0

def get_gpu():
    out = run(["nvidia-smi", "--query-gpu=memory.used,memory.total,temperature.gpu,name", "--format=csv,noheader,nounits"])
    if out:
        parts = [p.strip() for p in out.split(",")]
        if len(parts) >= 4:
            used = int(float(parts[0]))
            total = max(1, int(float(parts[1])))
            temp = int(float(parts[2]))
            name = parts[3].lower().replace("nvidia ", "").replace("geforce ", "")
            pct = max(0, min(100, round(used * 100 / total)))
            return {"usedM": used, "totalM": total, "pct": pct, "temp": temp, "name": name}
    return {"usedM": 0, "totalM": 1, "pct": 0, "temp": 0, "name": "gpu"}

def get_mem():
    info = {}
    try:
        for line in open("/proc/meminfo"):
            k, v = line.split(":", 1)
            info[k] = int(v.strip().split()[0])
    except Exception:
        pass
    total_kb = max(1, info.get("MemTotal", 1))
    avail_kb = info.get("MemAvailable", info.get("MemFree", 0))
    used_kb = max(0, total_kb - avail_kb)
    used_g = used_kb / (1024 * 1024)
    total_g = total_kb / (1024 * 1024)
    pct = max(0, min(100, round(used_kb * 100 / total_kb)))
    return {"usedG": f"{used_g:.1f}", "totalG": f"{total_g:.1f}G", "pct": pct}

def get_disk():
    st = os.statvfs("/")
    total = max(1, st.f_blocks * st.f_frsize)
    avail = st.f_bavail * st.f_frsize
    used = max(0, total - avail)
    used_g = round(used / (1024 ** 3))
    total_g = round(total / (1024 ** 3))
    pct = max(0, min(100, round(used * 100 / total)))
    return {"usedG": used_g, "totalG": total_g, "pct": pct}

def main():
    up_short, up_long = get_uptime()
    kern = os.uname().release.split("-")[0]
    data = {
        "hostname": socket.gethostname(),
        "osShort": get_os_short(),
        "kernel": kern,
        "uptimeShort": up_short,
        "uptimeLong": up_long,
        "eth": get_eth(),
        "bt": get_bt(),
        "powerProfile": get_power_profile(),
        "battery": get_battery(),
        "sink": get_wp_node("@DEFAULT_AUDIO_SINK@", "Speakers"),
        "source": get_wp_node("@DEFAULT_AUDIO_SOURCE@", "Microphone"),
        "cpuTemp": get_cpu_temp(),
        "gpu": get_gpu(),
        "mem": get_mem(),
        "disk": get_disk(),
    }
    print(json.dumps(data))

if __name__ == "__main__":
    main()
