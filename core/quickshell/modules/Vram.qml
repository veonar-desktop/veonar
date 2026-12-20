import QtQuick
import Quickshell.Io
import "../"
import "../widgets"

// GPU memory use from bin/veonar-vram (Nvidia only). Without an Nvidia driver the
// script exits 1: the pill hides and stops polling (laptops, Intel/AMD machines).
Pill {
    id: root
    accent: Theme.greenBr
    interactive: false
    shown: available && glyphText.length > 0
    content: glyphText

    property string glyphText: ""
    property bool available: true

    Timer {
        interval: 2000; running: root.available; repeat: true; triggeredOnStart: true
        onTriggered: vramProc.running = true
    }

    Process {
        id: vramProc
        command: ["veonar-vram"]
        onExited: (code) => { if (code !== 0) available = false }
        stdout: StdioCollector {
            onStreamFinished: {
                try { glyphText = JSON.parse(text).text } catch (e) {}
            }
        }
    }
}
