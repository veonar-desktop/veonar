import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Wayland
import "../"

// Quick settings: Wi-Fi, VPN, Bluetooth and the power profile in one panel below the bar.
// Toggled with `qs ipc call quicksettings toggle`, by the bar's pill and the keybind.
//
// Keys: j/k or the arrows move, Enter connects, disconnects or switches, Delete twice forgets,
// T lets a Bluetooth device connect by itself or not, Escape closes. By mouse: click, and
// right-click twice to forget.
//
// What it can't do itself is left to NetworkManager's own window (nm-connection-editor): Wi-Fi
// with a user name, hidden networks and new VPNs. Bluetooth devices that need a code:
// bluetoothctl.
PanelWindow {
    id: root

    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1
    color: "transparent"
    visible: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-quicksettings"
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "quicksettings"
        function toggle() {
            if (root.visible) root.close()
            else root.open()
        }
    }

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var cables: Networking.devices.values.filter(d => d.type === DeviceType.Wired && d.connected)
    readonly property var adapter: Bluetooth.defaultAdapter

    // The list is made again every second while it's open, and only replaced if a row came or
    // went: a new list builds every row anew. What changes inside a row (signal, connected,
    // battery) is read directly from `obj`.
    property var rows: []
    property string selected: ""     // key of a row: it stays selected when the list moves
    property string forget: ""       // key of the row to forget at the next Delete
    property string trustHint: ""    // key of the row with the mouse over its trust button
    property bool allNetworks: false
    property bool addDevice: false
    property string wifiNote: ""
    property string bluetoothNote: ""

    property var connecting: null    // the Wi-Fi network we wait for
    property var askNetwork: null    // its password is asked for
    property bool wrongPassword: false
    property var pairing: null       // the Bluetooth device we wait for

    function open() {
        const name = Hyprland.focusedMonitor?.name
        screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
        allNetworks = false
        addDevice = false
        wifiNote = ""
        bluetoothNote = ""
        forget = ""
        trustHint = ""
        askNetwork = null
        Vpn.error = ""
        Vpn.refresh()
        refresh()
        selected = rows.find(selectable)?.key ?? ""
        list.contentY = 0
        visible = true
    }
    function close() {
        askNetwork = null
        visible = false
    }
    onVisibleChanged: if (visible) keys.forceActiveFocus()
    onAskNetworkChanged: {
        password.text = ""
        if (askNetwork) password.forceActiveFocus()
        else keys.forceActiveFocus()
    }

    Timer {
        interval: 1000; repeat: true
        running: root.visible
        onTriggered: root.refresh()
    }

    // Look for networks and devices only while someone is looking: it costs battery
    Binding {
        when: root.wifi !== null
        target: root.wifi
        property: "scannerEnabled"
        value: root.visible && Networking.wifiEnabled
        restoreMode: Binding.RestoreNone
    }
    Binding {
        when: root.adapter !== null && root.adapter.enabled
        target: root.adapter
        property: "discovering"
        value: root.visible && root.addDevice
        restoreMode: Binding.RestoreNone
    }

    // ---------------- The list ----------------
    // kind: title, switch, network, vpn, device, button, note, power
    function makeRows() {
        const result = []
        const add = (kind, key, more) => result.push(Object.assign({ kind: kind, key: key, obj: null, text: "" }, more))

        if (wifi) {
            add("switch", "wifi", { text: "Wi-Fi" })
        } else {
            add("title", "network", { text: "Network" })
        }
        for (const cable of cables) add("note", "cable-" + cable.name, { text: "Cable connected (" + cable.name + ")" })
        if (wifi && Networking.wifiEnabled) {
            const bars = n => Math.floor(n.signalStrength * 4)
            const rank = n => n.connected ? 0 : n.known ? 1 : 2
            const all = wifi.networks.values.filter(n => n.name !== "").sort((a, b) =>
                rank(a) - rank(b) || bars(b) - bars(a) || a.name.localeCompare(b.name))
            const known = all.filter(n => rank(n) < 2).length
            const shown = allNetworks ? all : all.slice(0, Math.max(5, known))
            for (const n of shown) add("network", "network-" + n.name, { obj: n })
            if (all.length === 0) add("note", "searching", { text: "Looking for networks…" })
            if (all.length > shown.length) add("button", "more", { text: "More networks" })
        } else if (wifi && !Networking.wifiHardwareEnabled) {
            add("note", "blocked", { text: "Turned off by a switch or key of the computer" })
        }
        if (wifiNote !== "") add("note", "wifi-note", { text: wifiNote, bad: true })
        if (Networking.backend === NetworkBackendType.None)
            add("note", "no-backend", { text: "NetworkManager isn't running", bad: true })

        if (Vpn.list.length > 0) {
            add("title", "vpn", { text: "VPN" })
            for (const v of Vpn.list) add("vpn", "vpn-" + v.uuid, { text: v.name })
            if (Vpn.error !== "") add("note", "vpn-note", { text: Vpn.error, bad: true })
        }
        add("button", "edit", { text: "Edit connections" })

        if (adapter) {
            add("switch", "bluetooth", { text: "Bluetooth" })
            if (adapter.enabled) {
                const devices = [...adapter.devices.values].sort((a, b) =>
                    (b.connected - a.connected) || a.name.localeCompare(b.name))
                for (const d of devices.filter(d => d.bonded)) add("device", "device-" + d.address, { obj: d })
                if (addDevice) {
                    // without a name it's only an address: nothing anyone could choose
                    const found = devices.filter(d => !d.bonded && d.deviceName !== "")
                    for (const d of found) add("device", "device-" + d.address, { obj: d })
                    add("note", "discovering", { text: "Looking for devices… Make yours visible." })
                } else {
                    add("button", "add", { text: "Add a device" })
                }
            } else if (adapter.state === BluetoothAdapterState.Blocked) {
                add("note", "bluetooth-blocked", { text: "Blocked. To unblock: rfkill unblock bluetooth" })
            }
            if (bluetoothNote !== "") add("note", "bluetooth-note", { text: bluetoothNote, bad: true })
        }

        add("title", "power-title", { text: "Power" })
        add("power", "power")
        add("button", "settings", { text: "All settings" })
        return result
    }

    function refresh() {
        const next = makeRows()
        const same = next.length === rows.length && next.every((r, i) =>
            r.key === rows[i].key && r.obj === rows[i].obj && r.text === rows[i].text)
        if (same) return
        const position = list.contentY
        rows = next
        list.contentY = Math.max(0, Math.min(position, list.contentHeight - list.height))
        if (!rows.some(r => r.key === selected)) selected = rows.find(selectable)?.key ?? ""
    }

    function selectable(row) { return row.kind !== "title" && row.kind !== "note" }

    function move(step) {
        forget = ""
        const from = rows.findIndex(r => r.key === selected)
        for (let i = from + step; i >= 0 && i < rows.length; i += step) {
            if (!selectable(rows[i])) continue
            selected = rows[i].key
            const item = repeater.itemAt(i)
            if (!item) return
            if (item.y < list.contentY) list.contentY = i <= 1 ? 0 : item.y
            else if (item.y + item.height > list.contentY + list.height) list.contentY = item.y + item.height - list.height
            return
        }
    }

    // ---------------- What the rows do ----------------
    function activate(row) {
        if (!row) return
        forget = ""
        if (row.key === "wifi") {
            wifiNote = ""
            Networking.wifiEnabled = !Networking.wifiEnabled
        } else if (row.key === "bluetooth") {
            bluetoothNote = ""
            adapter.enabled = !adapter.enabled
        } else if (row.key === "more") {
            allNetworks = true
        } else if (row.key === "add") {
            addDevice = true
        } else if (row.key === "settings") {
            Quickshell.execDetached(["qs", "ipc", "call", "settings", "open"])
            close()
        } else if (row.key === "edit") {
            editConnections([])
        } else if (row.kind === "network") {
            useNetwork(row.obj)
        } else if (row.kind === "vpn") {
            const vpn = vpnOf(row)
            if (vpn) Vpn.toggle(vpn)
        } else if (row.kind === "device") {
            useDevice(row.obj)
        } else if (row.kind === "power") {
            stepProfile(1, true)
        }
        refresh()
    }

    function forgetRow(row) {
        const saved = row && ((row.kind === "network" && row.obj.known) || (row.kind === "device" && row.obj.bonded))
        if (!saved) return
        if (forget !== row.key) {
            forget = row.key
            return
        }
        forget = ""
        row.obj.forget()
    }

    function editConnections(args) {
        Quickshell.execDetached(["nm-connection-editor", ...args])
        close()
    }

    // --- Wi-Fi
    readonly property var openTypes: [WifiSecurityType.Open, WifiSecurityType.Owe]
    readonly property var passwordTypes: [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae]

    function useNetwork(network) {
        wifiNote = ""
        wrongPassword = false
        if (network.connected) {
            network.disconnect()
        } else if (network.known || openTypes.includes(network.security)) {
            connecting = network
            network.connect()
        } else if (passwordTypes.includes(network.security)) {
            askNetwork = network
        } else {
            // a user name, a certificate or something older: too much for this panel
            editConnections(["--create", "--type=802-11-wireless"])
        }
    }

    // WPA wants 8 characters or more: don't try what can't be right
    readonly property bool tooShort: password.text.length < 8 && askNetwork?.security !== WifiSecurityType.Sae

    function sendPassword() {
        if (!askNetwork || password.text === "" || tooShort) return
        wrongPassword = false
        connecting = askNetwork
        askNetwork.connectWithPsk(password.text)
        askNetwork = null
    }

    Connections {
        target: root.connecting
        function onConnectedChanged() {
            if (root.connecting?.connected) root.connecting = null
        }
        function onConnectionFailed(reason) {
            const network = root.connecting
            root.connecting = null
            const password = [ConnectionFailReason.NoSecrets, ConnectionFailReason.WifiAuthTimeout,
                              ConnectionFailReason.WifiClientDisconnected].includes(reason)
            if (password && root.visible && root.passwordTypes.includes(network.security)) {
                root.wrongPassword = true
                root.askNetwork = network
            } else {
                root.wifiNote = "Could not connect to " + network.name
            }
        }
    }

    // --- VPN: its rows are only text, so look the connection up
    function vpnOf(row) { return Vpn.list.find(v => "vpn-" + v.uuid === row.key) ?? null }

    // --- Bluetooth
    function useDevice(device) {
        bluetoothNote = ""
        if (device.bonded && device.connected) {
            device.disconnect()
        } else if (device.bonded) {
            if (device.blocked) device.blocked = false    // see "only by hand" below
            device.connect()
        } else if (!pairing) {
            pairing = device
            device.pair()
        }
    }

    // Someone has to answer BlueZ while pairing, an "agent", and Quickshell has none. Without one
    // the pairing isn't saved: the device works for a moment, then it's gone. This one can't
    // show or ask for a code. It only runs while a device is being added.
    Process {
        running: (root.visible && root.addDevice) || root.pairing !== null
        stdinEnabled: true    // it ends when its input does
        command: ["bluetoothctl", "--agent", "NoInputNoOutput"]
        onStarted: write("default-agent\n")
    }

    // "bonded" means saved, "paired" alone would be gone after the first disconnect. Whether it
    // worked is only certain a moment after pairing ended.
    Connections {
        target: root.pairing
        function onBondedChanged() { if (root.pairing?.bonded) root.finishPairing() }
        function onPairingChanged() { if (root.pairing && !root.pairing.pairing) pairingEnd.restart() }
    }
    Timer { id: pairingEnd; interval: 1500; onTriggered: root.finishPairing() }

    // Trusted devices may connect by themselves, the others "only by hand".
    function toggleTrust(row) {
        if (row?.kind !== "device" || !row.obj.bonded) return
        const trust = !row.obj.trusted
        if (trust && row.obj.blocked) row.obj.blocked = false
        row.obj.trusted = trust
    }

    // BlueZ refuses only some of what comes from a device that isn't trusted: a speaker still
    // got through. So a saved device without trust is blocked while it's disconnected, and
    // useDevice() unblocks it. Also with the panel closed, and after a restart.
    Variants {
        model: Bluetooth.devices.values

        Scope {
            id: watched
            required property var modelData

            Connections {
                target: watched.modelData
                function onStateChanged() { check.restart() }
                function onTrustedChanged() { check.restart() }
                function onBondedChanged() { check.restart() }
            }
            // Not right away: when the shell starts, a device's properties arrive one by one, and
            // one that is trusted must not be blocked in between.
            Timer {
                id: check
                interval: 1000
                running: true
                onTriggered: {
                    const d = watched.modelData
                    if (d && d.bonded && !d.trusted && !d.blocked && d !== root.pairing
                            && d.state === BluetoothDeviceState.Disconnected) d.blocked = true
                }
            }
        }
    }

    function finishPairing() {
        const device = pairing
        if (!device) return
        pairingEnd.stop()
        pairing = null
        if (device.bonded) {
            device.trusted = true    // may connect by itself later, when it's turned on
            addDevice = false
            firstConnect.name = device.name
            firstConnect.address = device.address
            firstConnect.triesLeft = 3
            firstConnectWait.start()
        } else {
            bluetoothNote = "Could not pair " + device.name + ". If it needs a code, use bluetoothctl"
        }
        refresh()
    }

    // Pairing leaves a bare connection open, without sound or keys. Quickshell takes that for
    // connected and refuses to connect, so bluetoothctl does it, the first time only. The device
    // may still be busy right after pairing: try again.
    Process {
        id: firstConnect
        property string name: ""
        property string address: ""
        property int triesLeft: 0
        command: ["bluetoothctl", "--timeout", "15", "connect", address]
        onExited: code => {
            if (code === 0) return
            if (triesLeft > 0) firstConnectWait.start()
            else root.bluetoothNote = name + " is paired, but could not connect. Choose it to try again"
        }
    }
    Timer {
        id: firstConnectWait
        interval: 1500
        onTriggered: {
            firstConnect.triesLeft -= 1
            firstConnect.running = true
        }
    }

    // --- Power
    readonly property var profiles: [
        { id: PowerProfile.PowerSaver, name: "Saver", icon: 0xf032a },
        { id: PowerProfile.Balanced, name: "Balanced", icon: 0xf05d1 },
        { id: PowerProfile.Performance, name: "Performance", icon: 0xf04c5 }
    ].filter(p => p.id !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)

    function stepProfile(step, around) {
        let i = profiles.findIndex(p => p.id === PowerProfiles.profile) + step
        if (around) i = (i + profiles.length) % profiles.length
        if (i >= 0 && i < profiles.length) PowerProfiles.profile = profiles[i].id
    }

    // ---------------- What the rows show ----------------
    function glyph(code) { return String.fromCodePoint(code) }

    function rowIcon(row) {
        const o = row.obj
        if (row.key === "wifi") return glyph(Networking.wifiEnabled ? 0xf0928 : 0xf05aa)
        if (row.key === "network") return glyph(0xf0200)
        if (row.key === "vpn" || row.kind === "vpn") return glyph(0xf0582)
        if (row.key === "bluetooth") return glyph(adapter?.enabled ? 0xf00af : 0xf00b2)
        if (row.key === "power-title") return glyph(0xf04c5)
        if (row.key === "edit" || row.key === "settings") return glyph(0xf0493)
        if (row.kind === "button") return glyph(0xf0415)
        if (row.kind === "network" && o)
            return glyph([0xf091f, 0xf0922, 0xf0925, 0xf0928][Math.min(3, Math.floor(o.signalStrength * 4))])
        if (row.kind === "device" && o) {
            if (/headset|headphone/.test(o.icon)) return glyph(0xf02cb)
            if (/audio/.test(o.icon)) return glyph(0xf04c3)
            if (/mouse/.test(o.icon)) return glyph(0xf037d)
            if (/keyboard/.test(o.icon)) return glyph(0xf030c)
            if (/phone/.test(o.icon)) return glyph(0xf011c)
            if (/gaming/.test(o.icon)) return glyph(0xf0297)
            return glyph(0xf00af)
        }
        return ""
    }

    function rowDetail(row) {
        const o = row.obj
        if (forget !== "" && forget === row.key) return "again to forget"
        if (row.kind === "network" && o) {
            if (o.connected) return "connected"
            if (o === connecting || o.stateChanging) return "connecting…"
            if (o.known) return "saved"
            return openTypes.includes(o.security) ? "open" : glyph(0xf033e)
        }
        if (row.kind === "vpn") {
            const v = vpnOf(row)
            if (!v) return ""
            if (Vpn.needsPassword === v.uuid) return "needs a password: Enter"
            if (Vpn.changing === v.uuid || v.busy) return "…"
            return v.active ? "connected" : ""
        }
        if (row.kind === "device" && o) {
            if (o === pairing || o.pairing) return "pairing…"
            if (o.state === BluetoothDeviceState.Connecting) return "connecting…"
            if (!o.bonded) return "new"
            if (trustHint === row.key) return o.trusted ? "connects by itself" : "only by hand"
            if (firstConnect.running && firstConnect.address === o.address) return "connecting…"
            if (o.connected) return o.batteryAvailable ? Math.round(o.battery * 100) + "%" : "connected"
            return ""
        }
        return ""
    }

    function rowActive(row) {
        if (row.kind === "vpn") return vpnOf(row)?.active ?? false
        if (row.kind === "device") return (row.obj?.bonded && row.obj.connected) ?? false
        return row.obj?.connected ?? false
    }
    function rowOn(row) { return row.key === "wifi" ? Networking.wifiEnabled : (adapter?.enabled ?? false) }

    // ---------------- UI ----------------
    component Label: Text {
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize + 1
        renderType: Text.NativeRendering
        textFormat: Text.PlainText    // names come from other people's devices
        elide: Text.ElideRight
    }

    // a click outside closes
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            const row = root.rows.find(r => r.key === root.selected)
            event.accepted = true
            switch (event.key) {
            case Qt.Key_Escape: root.close(); break
            case Qt.Key_Down: case Qt.Key_J: case Qt.Key_Tab: root.move(1); break
            case Qt.Key_Up: case Qt.Key_K: case Qt.Key_Backtab: root.move(-1); break
            case Qt.Key_Right: case Qt.Key_L: if (row?.kind === "power") root.stepProfile(1, false); break
            case Qt.Key_Left: case Qt.Key_H: if (row?.kind === "power") root.stepProfile(-1, false); break
            case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: if (!event.isAutoRepeat) root.activate(row); break
            case Qt.Key_T: if (!event.isAutoRepeat) root.toggleTrust(row); break
            case Qt.Key_Delete: if (!event.isAutoRepeat) root.forgetRow(row); break
            default: event.accepted = false
            }
        }
    }

    Rectangle {
        id: panel
        anchors { top: parent.top; right: parent.right; topMargin: Theme.barHeight + 10; rightMargin: 10 }
        width: 380
        height: (root.askNetwork ? ask.implicitHeight : list.height) + 24
        radius: Theme.sectionRadius
        color: Theme.bg1
        border.width: 2
        border.color: Theme.green

        // keeps clicks between the rows from closing the panel
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Flickable {
            id: list
            visible: !root.askNetwork
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            height: Math.min(contentHeight, root.height - Theme.barHeight - 60)
            contentHeight: column.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: column
                width: list.width

                Repeater {
                    id: repeater
                    model: root.rows

                    Rectangle {
                        id: line
                        required property var modelData
                        required property int index
                        readonly property var row: modelData
                        readonly property bool section: row.kind === "title" || row.kind === "switch"
                        readonly property bool isSelected: root.selected === row.key
                        readonly property bool isActive: root.rowActive(row)

                        width: column.width
                        height: row.kind === "note" ? note.implicitHeight + 10 : section ? 38 : 32
                        radius: Theme.pillRadius
                        color: isSelected ? Theme.bg3 : "transparent"

                        Rectangle {    // a line above each section but the first
                            visible: line.section && line.index > 0
                            anchors { top: parent.top; left: parent.left; right: parent.right }
                            height: 1
                            color: Theme.bg3
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: root.selectable(line.row)
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            // only when the mouse moves: rows may also move below a resting one
                            onPositionChanged: {
                                if (root.selected === line.row.key) return
                                root.forget = ""
                                root.selected = line.row.key
                            }
                            onClicked: event => {
                                root.selected = line.row.key
                                if (event.button === Qt.RightButton) root.forgetRow(line.row)
                                else if (line.row.kind !== "power") root.activate(line.row)
                            }
                        }

                        Label {
                            id: note
                            visible: line.row.kind === "note"
                            anchors { left: parent.left; right: parent.right; leftMargin: 36; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            text: line.row.text
                            color: line.row.bad ? Theme.red : Theme.fgDim
                            font.pixelSize: Theme.fontSize
                            wrapMode: Text.Wrap
                            elide: Text.ElideNone
                        }

                        RowLayout {
                            visible: line.row.kind !== "note" && line.row.kind !== "power"
                            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                            spacing: 10

                            Label {
                                Layout.preferredWidth: 18
                                horizontalAlignment: Text.AlignHCenter
                                text: root.rowIcon(line.row)
                                font.pixelSize: Theme.iconSize
                                elide: Text.ElideNone
                                color: line.section || line.isActive ? Theme.green : Theme.fgDim
                            }
                            Label {
                                Layout.fillWidth: true
                                text: line.row.obj?.name ?? line.row.text
                                font.bold: line.section
                                color: line.isActive ? Theme.green : line.section ? Theme.fgBright : Theme.fg
                            }
                            Label {
                                visible: text !== ""
                                text: root.rowDetail(line.row)
                                font.pixelSize: Theme.fontSize
                                color: root.forget === line.row.key ? Theme.red : line.isActive ? Theme.green : Theme.fgDim
                            }
                            Label {    // the trust button of a saved Bluetooth device
                                id: trust
                                readonly property bool on: line.row.obj?.trusted ?? false
                                visible: line.row.kind === "device" && (line.row.obj?.bonded ?? false)
                                Layout.preferredWidth: 22
                                Layout.fillHeight: true
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: root.glyph(on ? 0xf0339 : 0xf033a)
                                font.pixelSize: Theme.iconSize
                                elide: Text.ElideNone
                                color: on ? Theme.green : Theme.fgDim
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onContainsMouseChanged: {
                                        if (containsMouse) root.trustHint = line.row.key
                                        else if (root.trustHint === line.row.key) root.trustHint = ""
                                    }
                                    onClicked: {
                                        root.selected = line.row.key
                                        root.toggleTrust(line.row)
                                    }
                                }
                            }
                            Rectangle {    // the switch
                                id: knobTrack
                                readonly property bool on: line.row.kind === "switch" && root.rowOn(line.row)
                                visible: line.row.kind === "switch"
                                implicitWidth: 34
                                implicitHeight: 18
                                radius: 9
                                color: on ? Theme.green : line.isSelected ? Theme.bg1 : Theme.bg3
                                Rectangle {
                                    width: 14; height: 14; radius: 7
                                    y: 2
                                    x: knobTrack.on ? 18 : 2
                                    color: knobTrack.on ? Theme.bg0 : Theme.fgDim
                                    Behavior on x { NumberAnimation { duration: 120 } }
                                }
                            }
                        }

                        RowLayout {
                            visible: line.row.kind === "power"
                            anchors { fill: parent; margins: 3 }
                            spacing: 4

                            Repeater {
                                model: line.row.kind === "power" ? root.profiles : []

                                Rectangle {
                                    id: profile
                                    required property var modelData
                                    readonly property bool on: PowerProfiles.profile === modelData.id
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.preferredWidth: 1    // all the same width
                                    radius: Theme.pillRadius
                                    color: on ? Theme.green : Theme.bg2

                                    Label {
                                        anchors.centerIn: parent
                                        text: root.glyph(profile.modelData.icon) + " " + profile.modelData.name
                                        font.pixelSize: Theme.fontSize
                                        color: profile.on ? Theme.bg0 : Theme.fg
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: PowerProfiles.profile = profile.modelData.id
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Instead of the list, while a password is asked for: the list may change at any time
        ColumnLayout {
            id: ask
            visible: !!root.askNetwork
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            spacing: 10

            Label {
                Layout.fillWidth: true
                text: root.askNetwork?.name ?? ""
                font.bold: true
                color: Theme.fgBright
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.pillRadius
                color: Theme.bg0
                border.width: 1
                border.color: root.wrongPassword ? Theme.red : Theme.bg3

                TextInput {
                    id: password
                    anchors { fill: parent; leftMargin: 10; rightMargin: 36 }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    echoMode: reveal ? TextInput.Normal : TextInput.Password
                    property bool reveal: false
                    color: Theme.fg
                    selectionColor: Theme.green
                    selectedTextColor: Theme.bg0
                    font.pixelSize: Theme.fontSize + 2
                    onTextChanged: if (text !== "") root.wrongPassword = false
                    onVisibleChanged: reveal = false
                    onAccepted: root.sendPassword()
                    Keys.onEscapePressed: root.askNetwork = null
                    Keys.onTabPressed: reveal = !reveal
                }
                Label {    // the eye: shows and hides what was typed, like Tab
                    anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                    width: 36
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.glyph(password.reveal ? 0xf0209 : 0xf0208)
                    elide: Text.ElideNone
                    font.pixelSize: Theme.iconSize
                    color: eye.containsMouse || password.reveal ? Theme.green : Theme.fgDim
                    MouseArea {
                        id: eye
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: password.reveal = !password.reveal
                    }
                }
            }
            Label {
                Layout.fillWidth: true
                text: root.wrongPassword ? "That didn't work. Is the password right?"
                    : password.text !== "" && root.tooShort ? "It has at least 8 characters"
                    : "Enter connects · Tab shows the password · Esc goes back"
                font.pixelSize: Theme.fontSize
                color: root.wrongPassword ? Theme.red : Theme.fgDim
            }
        }
    }
}
