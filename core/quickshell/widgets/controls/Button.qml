import QtQuick
import "../../"

// A button. `filled` for the important one.
Rectangle {
    id: button
    property string text
    property color accent: Theme.fg
    property bool filled: false
    signal clicked()
    implicitWidth: buttonText.implicitWidth + 24
    implicitHeight: 30
    radius: Theme.pillRadius
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.4
    color: filled ? (hover.hovered ? Qt.lighter(accent, 1.1) : accent) : (hover.hovered ? Theme.bg3 : Theme.bg2)
    border.width: activeFocus ? 2 : 0
    border.color: Theme.fgBright
    Keys.onPressed: (event) => {
        if (![Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) return
        event.accepted = true
        button.clicked()
    }

    Label {
        id: buttonText
        anchors.centerIn: parent
        text: button.text
        color: button.filled ? Theme.bg0 : button.accent
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: button.clicked() }
}
