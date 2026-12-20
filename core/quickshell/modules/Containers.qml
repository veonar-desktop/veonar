import QtQuick
import Quickshell.Io
import "../"
import "../widgets"

// Number of running containers: nerdctl (Veonar's container runtime), or Docker if nerdctl
// can't be used.
Pill {
    accent: Theme.fg
    interactive: false
    content: " " + count

    property string count: "0"

    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: containersProc.running = true
    }

    Process {
        id: containersProc
        command: ["bash", "-c",
            "if out=$(nerdctl container ls -q 2>/dev/null); then printf '%s' \"$out\" | grep -c .; " +
            "elif command -v docker >/dev/null; then docker container ls -q | wc -l; " +
            "else echo 0; fi"]
        stdout: StdioCollector {
            onStreamFinished: count = text.trim()
        }
    }
}
