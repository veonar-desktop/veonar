import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Io
import "../"

// Workspaces 1 to 9, always shown. Click to go there. Colors:
//   inactive (exists, unfocused) : bg2 / fgDim
//   hover                        : bg3 / green
//   visible (active on other mon): bg3 / orange, bold
//   active (focused here)        : green bg / bg0 text, bold
//   urgent                       : red bg, blinking
Row {
    id: root
    spacing: 4

    Repeater {
        model: 9

        Rectangle {
            id: wsBtn
            required property int index
            readonly property int wsId: index + 1

            // live lookup into hyprland state
            readonly property var ws: {
                const all = Hyprland.workspaces?.values ?? [];
                return all.find(w => w.id === wsId) ?? null;
            }
            readonly property bool exists:  ws !== null
            readonly property bool isActive: Hyprland.focusedWorkspace?.id === wsId
            readonly property bool isVisible: exists && ws.active && !isActive  // active on another monitor
            readonly property bool isUrgent: exists && (ws.urgent ?? false)

            width: 45
            height: Theme.barHeight - 6   // unified with Pill's height (24px)
            radius: Theme.pillRadius
            color: {
                if (isUrgent)  return Theme.redBr
                if (isActive)  return Theme.green
                if (isVisible) return Theme.bg3
                if (wsMouse.containsMouse) return Theme.bg3
                return Theme.bg2
            }
            Behavior on color { ColorAnimation { duration: Theme.hoverMs } }

            Text {
                anchors.centerIn: parent
                text: wsBtn.wsId
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: wsBtn.isActive || wsBtn.isVisible
                color: {
                    if (wsBtn.isUrgent)  return Theme.bg0
                    if (wsBtn.isActive)  return Theme.bg0
                    if (wsBtn.isVisible) return Theme.orange
                    if (wsMouse.containsMouse) return Theme.green
                    return Theme.fgDim
                }
                Behavior on color { ColorAnimation { duration: Theme.hoverMs } }
            }

            // blink on urgent
            SequentialAnimation on color {
                running: wsBtn.isUrgent
                loops: Animation.Infinite
                ColorAnimation { to: Theme.redDark; duration: 1000 }
                ColorAnimation { to: Theme.redBr;   duration: 1000 }
            }

            MouseArea {
                id: wsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: wsBtn.switchProc.running = true
            }

            // Hyprland's Lua dispatcher (0.55 and later); no shell, so no extra quotes
            property Process switchProc: Process {
                command: ["hyprctl", "dispatch",
                          "hl.dsp.focus({ workspace = " + wsBtn.wsId + " })"]
            }
        }
    }
}
