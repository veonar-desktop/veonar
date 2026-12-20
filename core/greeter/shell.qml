import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland

// The real login screen. Started by bin/veonar-greeter, which falls back to tuigreet
// unless this exits with code 42 (= login worked). Try the look with preview.qml.
ShellRoot {
    id: root

    property string username: ""
    property string password: ""
    property string notice: ""     // what PAM said, e.g. that the account is locked
    property var view: null

    // Veonar has one user: the first normal account that can log in.
    FileView {
        path: "/etc/passwd"
        blockLoading: true
        onLoaded: {
            for (const line of text().split("\n")) {
                const f = line.split(":")
                if (f.length === 7 && +f[2] >= 1000 && +f[2] < 60000 && !/(nologin|false)$/.test(f[6])) {
                    root.username = f[0]
                    return
                }
            }
        }
    }

    function failed(reason) {
        password = ""
        const text = notice ? reason + "\n" + notice : reason
        notice = ""
        if (view) view.fail(text)
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) { root.notice = message; return }
            const answer = root.password
            root.password = ""
            if (answer !== "") { Greetd.respond(answer); return }
            // a second question (e.g. a one-time code): this screen has only one field
            Greetd.cancelSession()
            root.failed("Login asks for more than a password: use Ctrl+Alt+F2")
        }
        function onAuthFailure(message) { root.failed("Wrong password, try again") }
        function onError(error) { root.failed("Login error: " + error) }
        function onReadyToLaunch() {
            const test = Quickshell.env("VEONAR_GREETER_SESSION")   // set by test-on-spare-screen.sh
            Greetd.launch(test ? [test] : ["uwsm", "start", "hyprland.desktop"], [], false)
        }
        function onLaunched() { Qt.exit(42) }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window
            required property var modelData
            readonly property bool main: modelData === Quickshell.screens[0]

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.bg0
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // tells bin/veonar-greeter that the screen is up
            onBackingWindowVisibleChanged: {
                const state = Quickshell.env("VEONAR_GREETER_STATE")
                if (main && backingWindowVisible && state) Quickshell.execDetached(["touch", state + "/ready"])
            }

            Loader {
                anchors.fill: parent
                active: window.main
                focus: true
                sourceComponent: LoginView {
                    focus: true
                    username: root.username
                    Component.onCompleted: root.view = this
                    onSubmitted: (password) => {
                        root.password = password
                        root.notice = ""
                        Greetd.createSession(root.username)
                    }
                    onRestartRequested: Quickshell.execDetached(["systemctl", "reboot"])
                    onShutdownRequested: Quickshell.execDetached(["systemctl", "poweroff"])
                }
            }
        }
    }
}
