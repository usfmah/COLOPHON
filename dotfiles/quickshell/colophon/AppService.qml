import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var apps: []
    property var recentIds: []

    function reload() {
        if (!loadProc.running) loadProc.running = true;
    }

    readonly property string homeDir: Quickshell.env("HOME")

    function launchApp(app) {
        if (!app || !app.exec) return;
        let cmd = app.exec;
        if (app.terminal) {
            launchProc.command = [
                "foot", "-c", homeDir + "/.config/foot/foot.ini",
                "-e", "sh", "-c", cmd
            ];
        } else {
            launchProc.command = ["sh", "-c", cmd + " >/dev/null 2>&1 &"];
        }
        launchProc.running = true;
        recordRecent(app.id);
    }

    function runInFish(line) {
        if (!line) return;
        launchProc.command = [
            "foot", "-c", homeDir + "/.config/foot/foot.ini",
            "-e", "fish", "-ic", line + "; echo; read -P 'Press Enter to close...'"
        ];
        launchProc.running = true;
    }

    function copyText(txt) {
        copyProc.command = ["sh", "-c", "printf '%s' " + JSON.stringify(String(txt)) + " | wl-copy"];
        copyProc.running = true;
    }

    function recordRecent(appId) {
        if (!appId) return;
        let next = [appId];
        for (let i = 0; i < recentIds.length && next.length < 10; i++) {
            if (recentIds[i] !== appId) next.push(recentIds[i]);
        }
        recentIds = next;
        saveRecentProc.command = [
            "python3", "-c",
            "import json, os; p=os.path.expanduser('~/.local/state/colophon/launcher-recent.json'); os.makedirs(os.path.dirname(p), exist_ok=True); open(p,'w').write(json.dumps(" + JSON.stringify(next) + "))"
        ];
        saveRecentProc.running = true;
    }

    Process {
        id: loadProc
        command: ["python3", root.homeDir + "/.local/share/colophon/bin/list-apps.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text);
                    if (Array.isArray(data.apps)) root.apps = data.apps;
                    if (Array.isArray(data.recent)) root.recentIds = data.recent;
                } catch (e) {}
            }
        }
    }

    Process { id: launchProc }
    Process { id: copyProc }
    Process { id: saveRecentProc }

    Component.onCompleted: reload()
}
