import QtQuick
import Quickshell
import Quickshell.Io
import "../"

// The settings, a normal window. Opened with `qs ipc call settings open`: SUPER+, the launcher,
// or "All settings" in the quick settings. It only exists while it's open.
Scope {
    id: root
    property bool shown: false

    IpcHandler {
        target: "settings"
        function open() { root.shown = true }
        function toggle() { root.shown = !root.shown }
    }

    LazyLoader {
        active: root.shown

        FloatingWindow {
            title: "Settings"
            implicitWidth: 900
            implicitHeight: 680
            minimumSize: Qt.size(760, 480)
            color: Theme.bg1
            onVisibleChanged: if (!visible) root.shown = false

            SettingsView {
                anchors.fill: parent
                onCloseRequested: root.shown = false
            }
        }
    }
}
