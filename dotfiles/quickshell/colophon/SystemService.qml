import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property string hostname: "fedora"
    property string osShort: "fedora 44"
    property string kernel: ""
    property string uptimeShort: "up 0h 0m"
    property string uptimeLong: "up 0h 00m"

    property bool ethOn: true
    property string ethIface: ""
    property string ethSub: "disconnected"

    property bool btOn: false
    property string btSub: "off"

    property bool dndOn: false
    property bool nightLightOn: false

    property string powerProfile: "balanced"

    property bool hasBattery: false
    property int batteryPct: 0
    property string batteryStatus: ""
    readonly property bool batteryCharging: batteryStatus === "charging"

    property string sinkName: "Speakers"
    property int sinkVol: 50
    property string sourceName: "Microphone"
    property int sourceVol: 50

    property int cpuTemp: 0
    property int gpuUsedM: 0
    property int gpuTotalM: 3072
    property int gpuPct: 0
    property int gpuTemp: 0
    property string gpuName: "gtx 1060 3gb"

    property string memUsedG: "0.0"
    property string memTotalG: "0.0G"
    property int memPct: 0

    property int diskUsedG: 0
    property int diskTotalG: 1
    property int diskPct: 0

    function refresh() {
        if (!infoProc.running) infoProc.running = true;
    }

    function toggleEth() {
        if (!ethIface) return;
        const cmd = ethOn ? ["nmcli", "device", "disconnect", ethIface] : ["nmcli", "device", "connect", ethIface];
        actionProc.command = cmd;
        actionProc.running = true;
        refreshSoon.restart();
    }

    function toggleBt() {
        actionProc.command = ["bluetoothctl", "power", btOn ? "off" : "on"];
        actionProc.running = true;
        refreshSoon.restart();
    }

    function toggleDnd() {
        dndOn = !dndOn;
    }

    function toggleNightLight() {
        nightLightOn = !nightLightOn;
    }

    function setSinkVolume(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)));
        sinkVol = clamped;
        volProc.command = ["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", clamped + "%"];
        volProc.running = true;
    }

    function setSourceVolume(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)));
        sourceVol = clamped;
        micProc.command = ["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SOURCE@", clamped + "%"];
        micProc.running = true;
    }

    function setPowerProfile(profile) {
        powerProfile = profile;
        actionProc.command = ["powerprofilesctl", "set", profile];
        actionProc.running = true;
    }

    function runSessionAction(action) {
        if (action === "lock") {
            actionProc.command = ["swaylock"];
        } else if (action === "suspend") {
            actionProc.command = ["systemctl", "suspend"];
        } else if (action === "logout") {
            actionProc.command = ["niri", "msg", "action", "quit"];
        } else if (action === "reboot") {
            actionProc.command = ["systemctl", "reboot"];
        } else if (action === "poweroff") {
            actionProc.command = ["systemctl", "poweroff"];
        } else {
            return;
        }
        actionProc.running = true;
    }

    Process {
        id: infoProc
        command: ["python3", Quickshell.env("HOME") + "/.local/share/colophon/bin/sysinfo.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text);
                    if (d.hostname) root.hostname = d.hostname;
                    if (d.osShort) root.osShort = d.osShort;
                    if (d.kernel) root.kernel = d.kernel;
                    if (d.uptimeShort) root.uptimeShort = d.uptimeShort;
                    if (d.uptimeLong) root.uptimeLong = d.uptimeLong;
                    if (d.eth) {
                        root.ethOn = !!d.eth.on;
                        root.ethIface = d.eth.iface || "";
                        root.ethSub = d.eth.sub || "disconnected";
                    }
                    if (d.bt) {
                        root.btOn = !!d.bt.on;
                        root.btSub = d.bt.sub || "off";
                    }
                    if (d.powerProfile) root.powerProfile = d.powerProfile;
                    if (d.battery) {
                        root.hasBattery = !!d.battery.present;
                        root.batteryPct = d.battery.pct || 0;
                        root.batteryStatus = d.battery.status || "";
                    }
                    if (d.sink) {
                        root.sinkName = d.sink.name || "Speakers";
                        root.sinkVol = d.sink.vol;
                    }
                    if (d.source) {
                        root.sourceName = d.source.name || "Microphone";
                        root.sourceVol = d.source.vol;
                    }
                    if (d.cpuTemp !== undefined) root.cpuTemp = d.cpuTemp;
                    if (d.gpu) {
                        root.gpuUsedM = d.gpu.usedM;
                        root.gpuTotalM = d.gpu.totalM;
                        root.gpuPct = d.gpu.pct;
                        root.gpuTemp = d.gpu.temp;
                        root.gpuName = d.gpu.name || "gpu";
                    }
                    if (d.mem) {
                        root.memUsedG = d.mem.usedG;
                        root.memTotalG = d.mem.totalG;
                        root.memPct = d.mem.pct;
                    }
                    if (d.disk) {
                        root.diskUsedG = d.disk.usedG;
                        root.diskTotalG = d.disk.totalG;
                        root.diskPct = d.disk.pct;
                    }
                } catch (e) {}
            }
        }
    }

    Process { id: actionProc }
    Process { id: volProc }
    Process { id: micProc }

    Timer {
        id: refreshSoon
        interval: 800
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
