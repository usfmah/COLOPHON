import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var workspaces: []
    property var windows: []
    property int refreshCounter: 0

    function toRoman(n) {
        const vals = [10, 9, 5, 4, 1];
        const syms = ["X", "IX", "V", "IV", "I"];
        let num = n;
        let out = "";
        for (let i = 0; i < vals.length; i++) {
            while (num >= vals[i]) {
                out += syms[i];
                num -= vals[i];
            }
        }
        return out || String(n);
    }

    function workspacesForOutput(outputName) {
        let occupiedIds = {};
        for (let i = 0; i < windows.length; i++) {
            const w = windows[i];
            if (w.workspace_id !== null && w.workspace_id !== undefined) {
                occupiedIds[w.workspace_id] = true;
            }
        }
        let list = [];
        for (let i = 0; i < workspaces.length; i++) {
            const ws = workspaces[i];
            if (!outputName || ws.output === outputName) {
                list.push({
                    id: ws.id,
                    idx: ws.idx,
                    label: toRoman(ws.idx),
                    isActive: !!ws.is_active,
                    isFocused: !!ws.is_focused,
                    isOccupied: !!occupiedIds[ws.id],
                    isUrgent: !!ws.is_urgent,
                    activeWindowId: ws.active_window_id
                });
            }
        }
        list.sort((a, b) => a.idx - b.idx);
        return list;
    }

    function activeWorkspaceForOutput(outputName) {
        const list = workspacesForOutput(outputName);
        for (let i = 0; i < list.length; i++) {
            if (list[i].isActive) return list[i];
        }
        return list.length > 0 ? list[0] : null;
    }

    function columnsForWorkspace(wsId) {
        if (wsId === null || wsId === undefined) return [];
        let colMap = {};
        for (let i = 0; i < windows.length; i++) {
            const w = windows[i];
            if (w.workspace_id !== wsId || w.is_floating) continue;
            const pos = w.layout && w.layout.pos_in_scrolling_layout;
            const colIdx = (pos && pos.length >= 1) ? pos[0] : (1000 + i);
            const tileW = (w.layout && w.layout.tile_size && w.layout.tile_size.length >= 1)
                ? w.layout.tile_size[0]
                : 900;
            if (!colMap[colIdx]) {
                colMap[colIdx] = {
                    colIdx: colIdx,
                    tileWidth: tileW,
                    isFocused: !!w.is_focused
                };
            } else {
                if (w.is_focused) colMap[colIdx].isFocused = true;
                if (tileW > colMap[colIdx].tileWidth) colMap[colIdx].tileWidth = tileW;
            }
        }
        let cols = Object.values(colMap);
        cols.sort((a, b) => a.colIdx - b.colIdx);
        let focusedPos = -1;
        for (let i = 0; i < cols.length; i++) {
            if (cols[i].isFocused) {
                focusedPos = i;
                break;
            }
        }
        if (focusedPos === -1 && cols.length > 0) focusedPos = 0;
        for (let i = 0; i < cols.length; i++) {
            cols[i].barWidth = Math.max(8, Math.round(cols[i].tileWidth / 50.0));
            cols[i].dist = Math.abs(i - focusedPos);
        }
        return cols;
    }

    function focusedWindowForWorkspace(ws) {
        if (!ws) return null;
        if (ws.activeWindowId !== null && ws.activeWindowId !== undefined) {
            for (let i = 0; i < windows.length; i++) {
                if (windows[i].id === ws.activeWindowId) return windows[i];
            }
        }
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].workspace_id === ws.id && windows[i].is_focused) return windows[i];
        }
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].workspace_id === ws.id) return windows[i];
        }
        return null;
    }

    function focusWorkspace(idx) {
        focusProc.command = ["niri", "msg", "action", "focus-workspace", String(idx)];
        focusProc.running = true;
    }

    function refreshNow() {
        if (!wsProc.running) wsProc.running = true;
        if (!winProc.running) winProc.running = true;
    }

    Process {
        id: focusProc
    }

    Process {
        id: wsProc
        command: ["niri", "msg", "-j", "workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(this.text);
                    if (Array.isArray(parsed)) {
                        root.workspaces = parsed;
                        root.refreshCounter++;
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: winProc
        command: ["niri", "msg", "-j", "windows"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(this.text);
                    if (Array.isArray(parsed)) {
                        root.windows = parsed;
                        root.refreshCounter++;
                    }
                } catch (e) {}
            }
        }
    }

    Timer {
        id: debounceTimer
        interval: 40
        repeat: false
        onTriggered: root.refreshNow()
    }

    Process {
        id: eventStream
        command: ["niri", "msg", "-j", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const ev = JSON.parse(line);
                    if (ev.WorkspacesChanged && Array.isArray(ev.WorkspacesChanged.workspaces)) {
                        root.workspaces = ev.WorkspacesChanged.workspaces;
                        root.refreshCounter++;
                        return;
                    }
                    if (ev.WindowsChanged && Array.isArray(ev.WindowsChanged.windows)) {
                        root.windows = ev.WindowsChanged.windows;
                        root.refreshCounter++;
                        return;
                    }
                } catch (e) {}
                debounceTimer.restart();
            }
        }
        onExited: (code, status) => {
            restartTimer.start();
        }
    }

    Timer {
        id: restartTimer
        interval: 1000
        repeat: false
        onTriggered: {
            eventStream.running = true;
            root.refreshNow();
        }
    }

    Component.onCompleted: refreshNow()
}
