import QtQuick
import Quickshell

// The login screen in a normal window, with a fake login:  qs -p core/greeter/preview.qml
// Nothing is checked, sent or started. The password "wrong" fails, anything else succeeds.
ShellRoot {
    FloatingWindow {
        title: "Veonar greeter preview"
        implicitWidth: 1280
        implicitHeight: 720
        color: Theme.bg0
        onVisibleChanged: if (!visible) Qt.quit()

        LoginView {
            id: view
            anchors.fill: parent
            username: Quickshell.env("USER")
            onSubmitted: (password) => { fake.ok = password !== "wrong"; fake.restart() }
            onRestartRequested: message = "Preview: this would restart the computer"
            onShutdownRequested: message = "Preview: this would shut the computer down"
        }

        Timer {
            id: fake
            property bool ok: true
            interval: 700
            onTriggered: {
                if (!ok) { view.fail("Wrong password, try again"); return }
                view.busy = false
                view.message = "Preview: login worked, Hyprland would start now"
                view.reset()
            }
        }
    }
}
