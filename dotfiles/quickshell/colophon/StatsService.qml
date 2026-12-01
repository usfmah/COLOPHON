import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property int cpuPercent: 0
    property int gpuTemp: 0
    property bool hasGpuTemp: false

    property double _prevTotal: 0
    property double _prevIdle: 0

    Process {
        id: cpuProc
        command: ["head", "-n", "1", "/proc/stat"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(/\s+/);
                if (parts.length < 5 || parts[0] !== "cpu") return;
                let nums = [];
                for (let i = 1; i < parts.length; i++) nums.push(parseFloat(parts[i]) || 0);
                const idle = nums[3] + (nums[4] || 0);
                let total = 0;
                for (let i = 0; i < nums.length; i++) total += nums[i];
                if (root._prevTotal > 0) {
                    const dTotal = total - root._prevTotal;
                    const dIdle = idle - root._prevIdle;
                    if (dTotal > 0) {
                        root.cpuPercent = Math.max(0, Math.min(100, Math.round(((dTotal - dIdle) / dTotal) * 100)));
                    }
                }
                root._prevTotal = total;
                root._prevIdle = idle;
            }
        }
    }

    Process {
        id: gpuProc
        command: ["nvidia-smi", "--query-gpu=temperature.gpu", "--format=csv,noheader,nounits"]
        stdout: SplitParser {
            onRead: line => {
                const val = parseInt(line.trim(), 10);
                if (!isNaN(val)) {
                    root.gpuTemp = val;
                    root.hasGpuTemp = true;
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!cpuProc.running) cpuProc.running = true;
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!gpuProc.running) gpuProc.running = true;
        }
    }
}
