import QtQuick
import Quickshell.Io
import "../"
import "../widgets"

// CPU use in percent, from the difference between two looks at /proc/stat.
Pill {
    id: root
    accent: Theme.blue
    interactive: false
    content: " " + usage.toFixed(0) + "%"

    property real usage: 0
    property real prevIdle: 0
    property real prevTotal: 0

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: statProc.running = true
    }

    Process {
        id: statProc
        command: ["sh", "-c", "grep '^cpu ' /proc/stat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.trim().split(/\s+/).slice(1).map(Number)
                const idle = n[3] + n[4]
                const total = n.reduce((a, b) => a + b, 0)
                const dIdle = idle - root.prevIdle
                const dTotal = total - root.prevTotal
                if (root.prevTotal > 0 && dTotal > 0)
                    root.usage = (1 - dIdle / dTotal) * 100
                root.prevIdle = idle
                root.prevTotal = total
            }
        }
    }
}
