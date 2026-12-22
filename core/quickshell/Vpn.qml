pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The saved VPN connections (OpenVPN, WireGuard and others), from NetworkManager through nmcli:
// Quickshell's own module only knows Wi-Fi and cable. Used by the bar and the quick settings.
Singleton {
    id: root

    property var list: []           // [{ uuid, name, active, busy }], sorted by name
    property string changing: ""    // uuid: being turned on or off right now
    property string needsPassword: ""    // uuid: only a terminal can ask for it
    property string error: ""
    readonly property bool active: list.some(v => v.active)

    function refresh() { listProc.running = true }

    function toggle(vpn) {
        if (changing !== "") return
        error = ""
        if (needsPassword === vpn.uuid && !vpn.active) {
            needsPassword = ""
            Quickshell.execDetached(["kitty", "--class", "kitty-float", "nmcli", "--ask", "connection", "up", "uuid", vpn.uuid])
            return
        }
        needsPassword = ""
        changing = vpn.uuid
        upDownProc.command = ["nmcli", "--wait", "40", "connection", vpn.active ? "down" : "up", "uuid", vpn.uuid]
        upDownProc.running = true
    }

    // The name comes last: nmcli writes ":" in it as "\:", and the others have none
    function read(text) {
        const found = []
        for (const line of text.split("\n")) {
            const m = line.match(/^([^:]+):([^:]+):([^:]*):(.*)$/)
            if (!m || (m[2] !== "vpn" && m[2] !== "wireguard")) continue
            found.push({ uuid: m[1], active: m[3] === "activated", busy: m[3] === "activating" || m[3] === "deactivating",
                         name: m[4].replace(/\\(.)/g, "$1") })
        }
        found.sort((a, b) => a.name.localeCompare(b.name))
        if (JSON.stringify(found) !== JSON.stringify(list)) list = found
    }

    Process {
        id: listProc
        running: true
        environment: ({ LC_ALL: "C.UTF-8" })
        command: ["nmcli", "--terse", "--fields", "UUID,TYPE,STATE,NAME", "connection", "show"]
        stdout: StdioCollector { onStreamFinished: root.read(text) }
    }

    Process {
        id: upDownProc
        environment: ({ LC_ALL: "C.UTF-8" })
        stderr: StdioCollector { id: upDownErrors }
        onExited: code => {
            outcome.failed = code !== 0
            outcome.start()
        }
    }

    // a moment later: the error text may arrive after the exit code
    Timer {
        id: outcome
        property bool failed: false
        interval: 50
        onTriggered: {
            const uuid = root.changing
            root.changing = ""
            root.refresh()
            if (!failed) return
            const text = upDownErrors.text.trim()
            if (/secret|password/i.test(text)) root.needsPassword = uuid
            else root.error = text.split("\n")[0].replace(/^Error: /, "") || "The VPN could not be changed"
        }
    }

    // Says something whenever the network changes, also when another program did it
    Process {
        id: monitorProc
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: settle.restart() }
        onExited: again.start()
    }
    Timer { id: settle; interval: 300; onTriggered: root.refresh() }
    Timer { id: again; interval: 30000; onTriggered: monitorProc.running = true }
}
