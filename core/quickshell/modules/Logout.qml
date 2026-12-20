import QtQuick
import Quickshell.Io
import "../"
import "../widgets"

// Opens the logout menu (LogoutMenu.qml).
Pill {
    accent: Theme.redDark
    hoverAccent: Theme.redBr
    textOnAccent: Theme.cream
    alwaysAccent: true
    hPad: 20
    radiusOverride: 8
    content: ""
    label.font.pixelSize: Theme.iconSize
    label.font.weight: Font.Bold

    onClicked: toggleProc.running = true

    // Same entry point the Hyprland keybind uses (`qs ipc call logout toggle`),
    // targeting LogoutMenu.qml's IpcHandler — one control path, not two.
    Process {
        id: toggleProc
        command: ["qs", "ipc", "call", "logout", "toggle"]
    }
}
