import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import "../"

// The title of the focused window, in the middle of the bar. The same on every monitor.
//
// Hyprland.activeToplevel keeps the last window when an empty workspace gets the focus. The
// "activewindow" event with no window covers most of these cases, except one: closing a
// special workspace on top of an empty one. Hyprland doesn't clear its active window then
// (https://github.com/hyprwm/Hyprland/issues/7848), and `hyprctl activewindow` is wrong too.
// The window count of `hyprctl workspaces` is right, so "activespecial" checks that, only to
// clear the title, never to set one.
Text {
    property bool hasWindow: Hyprland.activeToplevel !== null

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activewindow")
                hasWindow = event.data !== ","
            else if (event.name === "activespecial" && event.data.startsWith(","))
                recheck.running = true   // only on close — data is "NAME,MON"; empty NAME = close
        }
    }

    Process {
        id: recheck
        command: ["hyprctl", "workspaces", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const ws = JSON.parse(text).find(w => w.id === Hyprland.focusedWorkspace?.id)
                    if (ws && ws.windows === 0) hasWindow = false
                } catch (e) { /* leave hasWindow as-is on parse failure */ }
            }
        }
    }

    readonly property string rawTitle: hasWindow ? (Hyprland.activeToplevel?.title ?? "") : ""

    text: rawTitle.length > 50 ? rawTitle.slice(0, 50) + "…" : rawTitle
    color: Theme.fg
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    font.bold: true
    renderType: Text.NativeRendering
    elide: Text.ElideRight

    leftPadding: 15
    rightPadding: 15
}
