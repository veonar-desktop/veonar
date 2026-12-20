import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../"
import "../widgets"

// The logout menu: lock, log out, shut down, restart, by mouse or with L, E, S, R; Escape
// closes it. Toggled with `qs ipc call logout toggle`, by the bar's pill and the keybind.
PanelWindow {
    id: root
    screen: Quickshell.screens[0]

    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    color: "transparent"
    visible: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-logout-menu"
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "logout"
        function toggle() { root.visible = !root.visible }
    }

    function close() { root.visible = false }

    Process { id: lockProc;     command: ["qs", "ipc", "call", "lock", "activate"] }
    Process { id: logoutProc;   command: ["uwsm", "stop"] }
    Process { id: shutdownProc; command: ["systemctl", "poweroff"] }
    Process { id: rebootProc;   command: ["systemctl", "reboot"] }

    // backdrop — click anywhere outside a button to dismiss. Also the
    // keyboard focus scope: PanelWindow itself isn't an Item, so Keys needs
    // an actual Item with focus to fire on.
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.rgba(0.157, 0.157, 0.157, 0.76)   // #282828, see-through
        focus: true

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) root.close()
            else if (event.key === Qt.Key_L) { lockProc.running = true; root.close() }
            else if (event.key === Qt.Key_E) { logoutProc.running = true; root.close() }
            else if (event.key === Qt.Key_S) { shutdownProc.running = true; root.close() }
            else if (event.key === Qt.Key_R) { rebootProc.running = true; root.close() }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        Row {
            anchors.centerIn: parent
            spacing: 30

            MenuButton {
                glyph: "󰌾"; label: "Lock (L)"; accent: Theme.blue
                onActivated: { lockProc.running = true; root.close() }
            }
            MenuButton {
                glyph: "󰗽"; label: "Logout (E)"; accent: Theme.orange
                onActivated: { logoutProc.running = true; root.close() }
            }
            MenuButton {
                glyph: "⏻"; label: "Shutdown (S)"; accent: Theme.redDark
                onActivated: { shutdownProc.running = true; root.close() }
            }
            MenuButton {
                glyph: "󰜉"; label: "Reboot (R)"; accent: Theme.yellowBr
                onActivated: { rebootProc.running = true; root.close() }
            }
        }
    }
}
