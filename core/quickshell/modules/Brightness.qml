import QtQuick
import Quickshell.Io
import "../"
import "../widgets"

// Screen brightness from bin/veonar-brightness: laptop backlight (brightnessctl) or
// external monitor over DDC (ddcutil). Scroll to change. When neither works the script
// exits 1: the pill hides, and we only look again once a minute.
Pill {
    id: root
    accent: Theme.greenBr
    interactive: true            // scroll up/down; no click action
    shown: available && glyphText.length > 0
    content: glyphText
    onScrolled: (up) => runScript(up ? "up" : "down")

    property string glyphText: ""
    property bool available: true

    function runScript(arg) {
        brightProc.command = arg ? ["veonar-brightness", arg] : ["veonar-brightness"]
        brightProc.running = true
    }

    Timer {
        interval: root.available ? 5000 : 60000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.runScript("")
    }

    Process {
        id: brightProc
        onExited: (code) => { root.available = (code === 0) }
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.glyphText = JSON.parse(text).text } catch (e) {}
            }
        }
    }
}
