import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pam
import "../"
import "../widgets"

// The lock screen. Minimal on purpose: blurred wallpaper, clock and date, a password field,
// no mouse cursor. Opened with `qs ipc call lock activate`, by the logout menu and the keybind.
Item {
    id: root

    property string password: ""
    property bool showFail: false
    property string failText: ""
    signal clearRequested()

    function fail(reason) {
        failText = reason
        showFail = true
        password = ""
        clearRequested()
    }

    // start() returns false when PAM can't run at all (e.g. its config file is missing).
    // Say so: otherwise every password just seems to be ignored.
    function tryUnlock() {
        if (!pam.active && !pam.start()) fail("Password check failed to start (PAM)")
    }

    WlSessionLock {
        id: sessionLock

        onLockStateChanged: if (locked) root.showFail = false

        surface: Component {
            WlSessionLockSurface {
                id: lockSurface
                color: "black"

                property string timeLabel: ""
                property string dateLabel: ""

                function refreshClock() {
                    const now = new Date(), en = Qt.locale("en_US")
                    lockSurface.timeLabel = now.toLocaleTimeString(en, "HH:mm")
                    lockSurface.dateLabel = now.toLocaleDateString(en, "dddd, MMMM dd")
                }

                Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: lockSurface.refreshClock() }

                WallpaperImage {
                    id: bgImage
                    anchors.fill: parent
                    visible: false
                }

                MultiEffect {
                    anchors.fill: parent
                    source: bgImage
                    blurEnabled: true
                    blur: 0.6
                    blurMax: 32
                }

                // no cursor, anywhere on the lock surface — still clickable, just invisible
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.BlankCursor
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -200
                    spacing: 4

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: lockSurface.timeLabel
                        color: Theme.greenBr
                        font.family: Theme.fontFamily
                        font.pixelSize: 110
                        font.bold: true
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: lockSurface.dateLabel
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 26
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 420
                    height: 60
                    radius: 12
                    color: Theme.bg1
                    border.width: 2
                    border.color: root.showFail ? Theme.redBr : Theme.green
                    Behavior on border.color { ColorAnimation { duration: Theme.hoverMs } }

                    TextInput {
                        id: passwordInput
                        anchors.fill: parent
                        anchors.margins: 14
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        passwordCharacter: "*"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 4
                        focus: true

                        onTextChanged: {
                            root.password = text
                            // only clear on actual retyping, not the programmatic empty-string
                            // reset that follows every attempt (see root.clearRequested)
                            if (text.length > 0) root.showFail = false
                        }

                        Connections {
                            target: root
                            function onClearRequested() { passwordInput.text = "" }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.showFail ? root.failText : "Enter password..."
                            color: Theme.fgDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            visible: passwordInput.text.length === 0
                        }

                        Keys.onReturnPressed: if (text.length > 0) root.tryUnlock()
                    }
                }

                Component.onCompleted: passwordInput.forceActiveFocus()
            }
        }
    }

    PamContext {
        id: pam
        config: "login"   // part of every Arch install

        // pam_unix asks for the password via a message event, not a return
        // value from start() — respond to it with whatever's currently typed.
        onPamMessage: if (pam.responseRequired) pam.respond(root.password)

        onCompleted: (result) => {
            if (result === PamResult.Success) {
                sessionLock.locked = false
                root.showFail = false
                root.password = ""
                root.clearRequested()
            } else {
                root.fail(result === PamResult.Error ? "Password check failed (PAM error)" : "Wrong password, try again")
            }
        }
    }

    IpcHandler {
        target: "lock"
        function activate() { sessionLock.locked = true }
    }
}
