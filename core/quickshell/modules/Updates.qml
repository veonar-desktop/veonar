import QtQuick
import Quickshell
import Quickshell.Io
import "../"
import "../widgets"

// Update counter: bin/veonar-updates (pacman via checkupdates, Flatpak, AUR if paru).
// Hourly poll; checkupdates never touches the system databases.
// Click → bin/veonar-upgrade in the terminal (same as Ctrl+Alt+U). When an upgrade finishes,
// veonar-upgrade touches ~/.cache/veonar/upgraded and every bar refreshes.
Pill {
    accent: Theme.fgBright
    shown: count > 0 || isError   // nothing to show when up to date
    content: glyphText
    // detached: the upgrade must go on when the shell reloads, which it may itself cause
    onClicked: Quickshell.execDetached(["sh", "-c", Settings.upgradeTerminal])

    property string glyphText: ""
    property int count: 0
    property bool isError: false

    function refresh() { updatesProc.running = true }

    Timer {
        interval: 3600000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: refresh()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/veonar/upgraded"
        watchChanges: true
        printErrors: false
        onFileChanged: refresh()
    }

    Process {
        id: updatesProc
        command: ["veonar-updates"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text)
                    glyphText = r.text
                    count = r.count
                    isError = r.error === true
                } catch (e) {}
            }
        }
    }
}
