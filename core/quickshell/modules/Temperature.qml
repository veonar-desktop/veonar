import QtQuick
import Quickshell.Io
import "../"
import "../widgets"

// CPU temperature, blinking red from 80 °C. The sensor is found by its driver's name, because
// the hwmon numbers change between boots: k10temp / zenpower (AMD), coretemp (Intel). temp1
// is Tctl on AMD and the package sensor on Intel.
Pill {
    id: root
    accent: Theme.orange
    interactive: false
    critical: tempC >= 80
    content: "󰈸 " + tempC.toFixed(0) + "°C"

    property real tempC: 0

    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: tempProc.running = true
    }

    Process {
        id: tempProc
        command: ["bash", "-c",
            "for h in /sys/class/hwmon/hwmon*; do " +
            "case $(cat \"$h/name\") in k10temp|zenpower|coretemp) cat \"$h/temp1_input\"; exit;; esac; " +
            "done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = Number(text.trim())
                if (!isNaN(v)) root.tempC = v / 1000
            }
        }
    }
}
