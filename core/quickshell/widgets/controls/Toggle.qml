import QtQuick
import "../../"

// A switch. It only says that it was used (toggled); whoever uses it sets `on`.
Rectangle {
    id: toggle
    property bool on: false
    signal toggled()
    implicitWidth: 42
    implicitHeight: 22
    radius: 11
    activeFocusOnTab: true
    color: on ? Theme.green : Theme.bg3
    border.width: activeFocus ? 2 : 0
    border.color: Theme.fgBright
    Keys.onSpacePressed: toggled()

    Rectangle {
        width: 16
        height: 16
        radius: 8
        y: 3
        x: toggle.on ? 23 : 3
        color: toggle.on ? Theme.bg0 : Theme.fg
        Behavior on x { NumberAnimation { duration: 120 } }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: toggle.toggled() }
}
