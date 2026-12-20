import QtQuick
import "../"
import "../widgets"

// Date and time in the system's time zone; the format is `clock` in ~/.config/veonar/shell.json.
Pill {
    id: root
    accent: Theme.green
    alwaysAccent: true
    interactive: false
    hPad: 15
    content: "󰸗 " + dateLabel
    label.font.weight: Font.Bold

    property string dateLabel: ""

    function refresh() { dateLabel = new Date().toLocaleString(Qt.locale(), Settings.clock) }

    Component.onCompleted: refresh()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: refresh() }
}
