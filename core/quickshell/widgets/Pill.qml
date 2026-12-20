import QtQuick
import "../"

// The rounded box most items of the bar are made of: accent-colored text, and with the mouse
// over it the other way around.
//
// Usage:
//   Pill {
//       accent: Theme.blue
//       content: " 42%"        // or override the default Text via `label`
//       onClicked: ...          // optional
//       onScrolled: (up) => ... // optional, up:bool
//   }
Rectangle {
    id: pill

    // --- public API ---
    property color accent: Theme.fg          // text color at rest / bg on hover
    property string content: ""              // convenience: sets the built-in label text
    property alias label: labelItem          // reach in for font tweaks if needed
    property bool interactive: true          // false = no hover/click (e.g. clock is always-on accent)
    property bool alwaysAccent: false        // clock/launcher: accent bg permanently
    property color hoverAccent: accent       // alwaysAccent pills still shift shade on hover
    property color textOnAccent: Theme.bg0   // text color while alwaysAccent (logout uses cream, not bg0)
    property int hPad: Theme.pillHPad        // override for wider pills (launcher, clock, logout)
    property int radiusOverride: Theme.pillRadius  // override for accent pills (launcher, logout)

    property bool shown: true                // false hides the pill; use this, not `visible` (see BarItem.qml)
    visible: shown

    // states with their own background
    property bool warning: false
    property bool critical: false
    property color warningColor: Theme.yellowBr  // override for reused-state pills (e.g. pulseaudio muted)

    signal clicked()
    signal scrolled(bool up)

    implicitHeight: Theme.barHeight - 6
    implicitWidth: labelItem.implicitWidth + hPad * 2
    radius: radiusOverride
    color: {
        if (critical) return Theme.redBr
        if (warning)  return warningColor
        if (alwaysAccent) return mouse.containsMouse && interactive ? hoverAccent : accent
        return mouse.containsMouse && interactive ? accent : Theme.bg2
    }

    Behavior on color { ColorAnimation { duration: Theme.hoverMs } }

    Text {
        id: labelItem
        anchors.centerIn: parent
        text: pill.content
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        renderType: Text.NativeRendering   // crisper small text
        color: {
            if (pill.critical || pill.warning) return Theme.bg0
            if (pill.alwaysAccent) return pill.textOnAccent
            return (mouse.containsMouse && pill.interactive) ? Theme.bg0 : pill.accent
        }
        Behavior on color { ColorAnimation { duration: Theme.hoverMs } }
    }

    // blink animation for .critical
    SequentialAnimation on color {
        running: pill.critical
        loops: Animation.Infinite
        ColorAnimation { to: Theme.redDark; duration: 1000 }
        ColorAnimation { to: Theme.redBr;   duration: 1000 }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: pill.interactive
        acceptedButtons: Qt.LeftButton
        cursorShape: pill.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: pill.clicked()
        onWheel: (w) => pill.scrolled(w.angleDelta.y > 0)
    }
}
