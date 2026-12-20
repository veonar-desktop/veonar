import QtQuick
import Quickshell.Io
import "../"
import "../widgets"

// Memory in use, in percent, from /proc/meminfo.
Pill {
    id: root
    accent: Theme.purple
    interactive: false
    content: " " + pct.toFixed(0) + "%"

    property real pct: 0

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: memProc.running = true
    }

    Process {
        id: memProc
        command: ["sh", "-c", "grep -E '^(MemTotal|MemAvailable):' /proc/meminfo"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const vals = {}
                for (const l of lines) {
                    const m = l.match(/^(\w+):\s+(\d+)/)
                    if (m) vals[m[1]] = Number(m[2])
                }
                if (vals.MemTotal > 0)
                    root.pct = (1 - vals.MemAvailable / vals.MemTotal) * 100
            }
        }
    }
}
