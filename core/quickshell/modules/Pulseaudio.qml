import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../"
import "../widgets"

// Volume of the default output, through Pipewire. Scroll to change it, click for pavucontrol.
Pill {
    accent: Theme.green
    interactive: true
    content: icon + " " + Math.round(volumePct) + "%"
    onClicked: pavuProc.running = true
    onScrolled: (up) => {
        if (!sink?.ready) return
        const step = 0.05
        sink.audio.volume = Math.max(0, Math.min(1.0, sink.audio.volume + (up ? step : -step)))
    }

    // muted: Pill's "warning" state, in gray
    warning: muted
    warningColor: Theme.fgDim

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real volumePct: (sink?.audio?.volume ?? 0) * 100
    readonly property string icon: {
        if (muted) return "󰖁"
        if (volumePct >= 66) return "󰕾"
        if (volumePct >= 33) return "󰖀"
        return "󰕿"
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Process {
        id: pavuProc
        command: ["pavucontrol"]
    }
}
