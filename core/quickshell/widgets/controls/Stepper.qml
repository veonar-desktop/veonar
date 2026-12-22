import QtQuick
import QtQuick.Layouts
import "../../"

// A number with - and +. It only says what was asked for (changed); whoever uses it sets `value`.
RowLayout {
    id: stepper
    property real value: 0
    property real min: 0
    property real max: 100
    property real step: 1
    property string unit: ""
    signal changed(real value)
    spacing: 4

    function go(by) {
        const next = Math.max(min, Math.min(max, value + by * step))
        if (next !== value) changed(next)
    }

    component Key: Rectangle {
        id: key
        property int by: 1
        implicitWidth: 28
        implicitHeight: 26
        radius: Theme.pillRadius
        activeFocusOnTab: true
        color: hover.hovered ? Theme.bg3 : Theme.bg2
        border.width: activeFocus ? 2 : 0
        border.color: Theme.fgBright
        Keys.onSpacePressed: stepper.go(by)
        Keys.onReturnPressed: stepper.go(by)
        Label { anchors.centerIn: parent; text: key.by > 0 ? "+" : "−" }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: stepper.go(key.by) }
    }

    Key { by: -1 }
    Label {
        Layout.minimumWidth: 58
        horizontalAlignment: Text.AlignHCenter
        text: stepper.value + stepper.unit
    }
    Key { by: 1 }
}
