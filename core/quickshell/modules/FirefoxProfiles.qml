import QtQuick
import Quickshell
import Quickshell.Io
import "../"

// The Firefox profile manager, a normal window. Opened with `qs ipc call firefox open`, from
// "Manage Profiles" at Firefox in the launcher or with `veonar-firefox manage`.
// It only exists while it's open.
Scope {
    id: root
    property bool shown: false

    IpcHandler {
        target: "firefox"
        function open() { root.shown = true }
        function toggle() { root.shown = !root.shown }
    }

    LazyLoader {
        active: root.shown

        FloatingWindow {
            title: "Firefox profiles"
            implicitWidth: 980
            implicitHeight: 720
            minimumSize: Qt.size(820, 480)
            color: Theme.bg1
            onVisibleChanged: if (!visible) root.shown = false

            FirefoxProfilesView {
                anchors.fill: parent
                onCloseRequested: root.shown = false
            }
        }
    }
}
