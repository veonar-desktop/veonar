import QtQuick
import QtQuick.Effects

// The login screen itself: the lock screen's twin (core/quickshell/modules/LockScreen.qml).
// Only draws and reports: whoever uses it does the actual login and power actions, so the
// preview can show the very same screen without touching anything.
Item {
    id: view

    property string username: ""
    property string wallpaper: "/usr/share/veonar/wallpapers/default.png"   // the greeter user can't read ~
    property bool busy: false        // password is being checked
    property string message: ""      // shown under the field
    property bool failed: false      // message is an error

    signal submitted(string password)
    signal restartRequested()
    signal shutdownRequested()

    function reset() { passwordInput.text = ""; passwordInput.forceActiveFocus() }
    function fail(reason) { busy = false; failed = true; message = reason; reset() }

    Component.onCompleted: passwordInput.forceActiveFocus()

    Rectangle { anchors.fill: parent; color: Theme.bg0 }   // if the wallpaper is missing

    Image {
        id: bgImage
        anchors.fill: parent
        source: "file://" + view.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: bgImage
        visible: bgImage.status === Image.Ready
        blurEnabled: true
        blur: 0.6
        blurMax: 32
    }

    // ---- logo, above the clock; left out on screens too small for it ----
    Image {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: clock.top; bottomMargin: 28 }
        source: Qt.resolvedUrl("veonar.png")
        sourceSize: Qt.size(920, 920)
        width: 92      // 23 blocks of 4 pixels
        height: 92
        mipmap: true
        visible: status === Image.Ready && y >= 24
    }

    // ---- clock ----
    Column {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -200
        spacing: 4

        Text {
            id: time
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.greenBr
            font { family: Theme.fontFamily; pixelSize: 110; bold: true }
        }
        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: 26 }
        }
        Timer {
            interval: 1000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: {
                const now = new Date(), en = Qt.locale("en_US")
                time.text = now.toLocaleTimeString(en, "HH:mm")
                date.text = now.toLocaleDateString(en, "dddd, MMMM dd")
            }
        }
    }

    // ---- user + password ----
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: field.top; bottomMargin: 14 }
        text: view.username
        color: Theme.fgBright
        font { family: Theme.fontFamily; pixelSize: 20 }
    }

    Rectangle {
        id: field
        anchors.centerIn: parent
        width: 420
        height: 60
        radius: 12
        color: Theme.bg1
        opacity: view.busy ? 0.6 : 1
        border.width: 2
        border.color: view.failed ? Theme.redBr : Theme.green
        Behavior on border.color { ColorAnimation { duration: Theme.hoverMs } }

        TextInput {
            id: passwordInput
            anchors { fill: parent; margins: 14 }
            verticalAlignment: TextInput.AlignVCenter
            echoMode: TextInput.Password
            passwordCharacter: "*"
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize + 4 }
            clip: true
            focus: true
            readOnly: view.busy
            KeyNavigation.tab: restartButton

            onTextEdited: { view.failed = false; view.message = "" }
            Keys.onEscapePressed: if (!view.busy) text = ""
            onAccepted: {
                if (view.busy || text.length === 0) return
                view.failed = false
                view.message = "Checking…"
                view.busy = true
                view.submitted(text)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Enter password..."
                color: Theme.fgDim
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize + 2 }
                visible: passwordInput.text.length === 0
            }
        }
    }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: field.bottom; topMargin: 14 }
        text: view.message
        horizontalAlignment: Text.AlignHCenter
        color: view.failed ? Theme.redBr : Theme.fg
        font { family: Theme.fontFamily; pixelSize: 15 }
    }

    // ---- power ----
    component PowerButton: Rectangle {
        id: button
        property string label
        signal triggered()
        width: caption.implicitWidth + 32
        height: 38
        radius: 8
        color: area.containsMouse || activeFocus ? Theme.bg3 : Theme.bg2
        border { width: 2; color: activeFocus ? Theme.green : "transparent" }
        Keys.onReturnPressed: triggered()
        Keys.onEnterPressed: triggered()
        Keys.onSpacePressed: triggered()
        Keys.onEscapePressed: passwordInput.forceActiveFocus()
        Text {
            id: caption
            anchors.centerIn: parent
            text: button.label
            color: Theme.fg
            font { family: Theme.fontFamily; pixelSize: 14 }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.triggered()
        }
    }

    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 }
        spacing: 12
        PowerButton {
            id: restartButton
            label: String.fromCodePoint(0xf0709) + "  Restart"
            onTriggered: view.restartRequested()
            KeyNavigation.tab: shutdownButton
            KeyNavigation.backtab: passwordInput
        }
        PowerButton {
            id: shutdownButton
            label: String.fromCodePoint(0xf0425) + "  Shut down"
            onTriggered: view.shutdownRequested()
            KeyNavigation.tab: passwordInput
            KeyNavigation.backtab: restartButton
        }
    }
}
