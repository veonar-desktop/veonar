import QtQuick

// One item of the bar, chosen by name. shell.qml makes one for each name in
// Settings.barLeft / barRight; the names are the keys of `items`.
//
// A hidden pill must not leave a gap, so this hides along with it. It reads `shown`, not
// `visible`: an item inside a hidden parent always reports visible = false, and the pill
// could never come back.
Loader {
    id: root
    required property string modelData

    readonly property var items: ({
        launcher: launcher, workspaces: workspaces, cpu: cpu, memory: memory, vram: vram,
        temperature: temperature, volume: volume, brightness: brightness, updates: updates,
        containers: containers, network: network, battery: battery, clock: clock, tray: tray, logout: logout
    })

    sourceComponent: items[modelData] ?? null
    visible: item !== null && (item.shown ?? true)

    Component { id: launcher;    Launcher {} }
    Component { id: workspaces;  Workspaces {} }
    Component { id: cpu;         Cpu {} }
    Component { id: memory;      Memory {} }
    Component { id: vram;        Vram {} }
    Component { id: temperature; Temperature {} }
    Component { id: volume;      Pulseaudio {} }
    Component { id: brightness;  Brightness {} }
    Component { id: updates;     Updates {} }
    Component { id: containers;  Containers {} }
    Component { id: network;     QuickSettingsPill {} }
    Component { id: battery;     Battery {} }
    Component { id: clock;       Clock {} }
    Component { id: tray;        Tray {} }
    Component { id: logout;      Logout {} }
}
