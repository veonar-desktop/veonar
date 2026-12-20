import QtQuick
import Quickshell.Io
import "../"
import "../widgets"

// Opens the launcher (LauncherOverlay.qml).
Pill {
    accent: Theme.green
    hoverAccent: Theme.greenBr
    alwaysAccent: true
    hPad: 15
    radiusOverride: 8
    content: "󰣇"
    label.font.pixelSize: Theme.iconSize
    label.font.weight: Font.Bold

    onClicked: launchProc.running = true

    // Same entry point the Hyprland keybind uses (`qs ipc call launcher toggle`),
    // targeting LauncherOverlay.qml's IpcHandler — one control path, not two.
    Process {
        id: launchProc
        command: ["qs", "ipc", "call", "launcher", "toggle"]
    }
}
