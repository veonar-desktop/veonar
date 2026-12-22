import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../"

// Shortcut cheatsheet (SUPER+/), toggled via `qs ipc call cheatsheet toggle`.
// Nothing is listed here by hand, so it is never outdated and includes the user's own:
//  - Desktop: the keybinds Hyprland is using right now. Names and groups come from each bind's
//    description, "group › text", which core/hypr/lib.lua fills from `group` and `desc`.
//  - tmux: what its configuration sets. The same "group › text" is the note (bind -N).
//  - Neovim: nvim-shortcuts.lua loads the configuration and prints them.
PanelWindow {
    id: root
    screen: Quickshell.screens[0]

    implicitWidth: Math.min(1240, (screen?.width ?? 1240) - 40)
    implicitHeight: Math.min(800, (screen?.height ?? 800) - 80)
    color: "transparent"
    visible: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-cheatsheet"
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusiveZone: -1

    readonly property var allTabs: [
        { id: "desktop", name: "Desktop" }, { id: "tmux", name: "tmux" }, { id: "nvim", name: "Neovim" }
    ]
    readonly property var tabs: allTabs.filter(t => !missing[t.id])
    property string tab: "desktop"
    property var sheets: ({})    // tab -> [{ group, desc, mods: [..], keys: [..] }]
    property var errors: ({})    // tab -> text
    property var missing: ({})   // tab -> true: the program isn't installed
    property string query: ""
    readonly property var rows: sheets[tab] ?? []
    readonly property string error: errors[tab] ?? ""

    readonly property int columnCount: width >= 1100 ? 3 : 2
    readonly property var columns: layoutColumns(filtered(rows, query), columnCount)

    IpcHandler {
        target: "cheatsheet"
        function toggle() {
            if (root.visible) root.close()
            else root.open()
        }
    }

    function open() {
        searchInput.text = ""
        flick.contentY = 0
        tab = "desktop"
        bindsProc.running = true
        tmuxProc.running = true
        nvimProc.running = true
        visible = true
    }
    function close() { visible = false }

    // Opens once, at the first login: a file in ~/.local/state/veonar remembers it was shown.
    // A reload of the shell finds the file and leaves the cheatsheet closed.
    Process {
        id: firstLoginProc
        running: true
        command: ["sh", "-c", `
            f="\${XDG_STATE_HOME:-$HOME/.local/state}/veonar/cheatsheet-shown"
            [ -e "$f" ] && exit 1
            mkdir -p "\${f%/*}" && touch "$f"
        `]
        onExited: code => { if (code === 0) root.open() }
    }

    function set(property, id, value) { root[property] = Object.assign({}, root[property], { [id]: value }) }

    // `read` turns the output into rows, or throws a text to show
    function load(id, read) {
        try {
            set("sheets", id, read())
            set("errors", id, "")
        } catch (e) {
            set("errors", id, typeof e === "string" ? e : "Could not read the shortcuts")
            if (typeof e !== "string") console.warn("cheatsheet:", id, e)
        }
    }

    function switchTab(step) {
        const i = tabs.findIndex(t => t.id === tab)
        tab = tabs[(i + step + tabs.length) % tabs.length].id
    }
    onTabChanged: flick.contentY = 0

    onVisibleChanged: if (visible) searchInput.forceActiveFocus()

    Process {
        id: bindsProc
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.load("desktop", () => root.toRows(JSON.parse(text)))
        }
    }

    // Exit code 3: not installed. tmux reads its configuration in a server of its own, which
    // ends right away, and once more without one: what is in both is tmux's default.
    Process {
        id: tmuxProc
        command: ["sh", "-c", `
            command -v tmux >/dev/null || exit 3
            unset TMUX
            list() {
                name=$1; shift
                timeout 5 tmux -u -L "veonar-cheatsheet-$name" "$@" start-server \\; show -gv prefix \\; \\
                    list-keys -F "$(printf '#{key_table}\\t#{key_string}\\t#{key_note}\\t#{key_command}')" \\; \\
                    kill-server 2>/dev/null
            }
            list defaults -f /dev/null
            echo ----
            list yours`]
        stdout: StdioCollector {
            onStreamFinished: if (text) root.load("tmux", () => root.tmuxRows(text))
        }
        onExited: (code) => root.set("missing", "tmux", code === 3)
    }

    Process {
        id: nvimProc
        command: ["sh", "-c", `
            command -v nvim >/dev/null || exit 3
            exec timeout 10 nvim --headless -i NONE --cmd "luafile $1" 2>/dev/null </dev/null`,
            "sh", Quickshell.shellPath("nvim-shortcuts.lua")]
        stdout: StdioCollector {
            onStreamFinished: if (text) root.load("nvim", () => root.nvimRows(text))
        }
        onExited: (code) => {
            root.set("missing", "nvim", code === 3)
            if (code !== 0 && code !== 3) root.load("nvim", () => { throw "Could not read the shortcuts from Neovim" })
        }
    }

    // ---- keybinds -> rows ------------------------------------------------------
    readonly property var keyNames: ({
        "return": "Enter", "slash": "/", "period": ".", "comma": ",", "minus": "-", "equal": "=",
        "semicolon": ";", "apostrophe": "'", "grave": "`", "backslash": "\\",
        "bracketleft": "[", "bracketright": "]", "space": "Space", "escape": "Esc",
        "left": "←", "right": "→", "up": "↑", "down": "↓",
        "mouse:272": "Left drag", "mouse:273": "Right drag", "mouse:274": "Middle click",
        "mouse_down": "Scroll ↓", "mouse_up": "Scroll ↑",
        "xf86audioraisevolume": "Vol +", "xf86audiolowervolume": "Vol −", "xf86audiomute": "Mute",
        "xf86audiomicmute": "Mic mute", "xf86monbrightnessup": "Bright +", "xf86monbrightnessdown": "Bright −",
        "xf86audioprev": "Prev", "xf86audionext": "Next", "xf86audioplay": "Play", "xf86audiopause": "Pause"
    })

    function keyName(b) {
        const key = b.key || (b.keycode ? "code " + b.keycode : "any key")
        return keyNames[key.toLowerCase()] ?? (key.length === 1 ? key.toUpperCase() : key)
    }

    // Hyprland's modifier bits
    function modNames(mask) {
        const names = []
        if (mask & 64) names.push("Super")
        if (mask & 4) names.push("Ctrl")
        if (mask & 8) names.push("Alt")
        if (mask & 1) names.push("Shift")
        return names
    }

    // ["1","2","3","4","0"] -> ["1–4","0"]
    function joinNumbers(keys) {
        const out = []
        for (let i = 0; i < keys.length; i++) {
            let end = i
            while (end + 1 < keys.length && /^\d$/.test(keys[end]) && Number(keys[end + 1]) === Number(keys[end]) + 1) end++
            if (end - i >= 2) {
                out.push(keys[i] + "–" + keys[end])
                i = end
            } else {
                out.push(keys[i])
            }
        }
        return out
    }

    function toRows(binds) {
        const byId = new Map()
        for (const b of binds) {
            if (b.key.startsWith("switch:")) continue   // laptop lid, not a key
            const parts = b.description.split(" › ")
            const group = parts.length > 1 ? parts[0] : "Your own"
            const desc = (parts.length > 1 ? parts.slice(1).join(" › ") : b.description) || "No description"
            const context = b.submap ? desc + " (in " + b.submap + ")" : desc
            // Undescribed binds have nothing in common, so they never share a line.
            const id = [group, context, b.modmask, b.description ? "" : b.key + b.keycode].join("\n")
            if (!byId.has(id)) byId.set(id, { group: group, desc: context, mods: modNames(b.modmask), keys: [] })
            byId.get(id).keys.push(keyName(b))
        }
        return [...byId.values()].map(r => Object.assign(r, { keys: joinNumbers(r.keys) }))
    }

    // ---- tmux and Neovim -> rows -----------------------------------------------
    // "C-Space", "M-h", "<C-w>" -> ["Ctrl", "Space"], ["Alt", "H"], ["Ctrl", "W"]
    readonly property var specialKeys: ({
        "CR": "Enter", "BTab": "Shift Tab", "BSpace": "Backspace", "BS": "Backspace", "Bslash": "\\",
        "lt": "<", "Bar": "|", "DC": "Delete", "Del": "Delete", "IC": "Insert",
        "PPage": "Page ↑", "PageUp": "Page ↑", "NPage": "Page ↓", "PageDown": "Page ↓",
        "Left": "←", "Right": "→", "Up": "↑", "Down": "↓"
    })
    function keyCaps(key) {
        const caps = []
        const names = { C: "Ctrl", M: "Alt", A: "Alt", S: "Shift", D: "Super" }
        while (/^[CMASD]-./.test(key)) {
            caps.push(names[key[0]])
            key = key.slice(2)
        }
        if (specialKeys[key]) return caps.concat(specialKeys[key].split(" "))
        // Letters look like those on the keyboard, so a capital one needs Shift
        if (/^[A-Z]$/.test(key) && !caps.includes("Ctrl") && !caps.includes("Shift")) caps.push("Shift")
        return caps.concat(key.length === 1 ? key.toUpperCase() : key)
    }

    // list: [{ group, desc, caps }]. Same text and same keys before the last one: one line.
    function mergeRows(list) {
        const byId = new Map()
        for (const r of list) {
            const mods = r.caps.slice(0, -1)
            const last = r.caps[r.caps.length - 1]
            const id = [r.group, r.desc || last, ...mods].join("\n")
            if (!byId.has(id)) byId.set(id, { group: r.group, desc: r.desc || "No description", mods: mods, keys: [] })
            const keys = byId.get(id).keys
            if (!keys.includes(last)) keys.push(last)
        }
        return [...byId.values()].map(r => Object.assign(r, { keys: joinNumbers(r.keys) }))
    }

    function tmuxRows(text) {
        const parts = text.split("\n----\n")
        if (parts.length < 2 || !parts[1].trim()) throw "Could not read the shortcuts from tmux"
        const defaults = new Set(parts[0].split("\n"))
        const lines = parts[1].split("\n").filter(l => l.length > 0)
        const prefix = keyCaps(lines.shift()).join(" + ")
        const order = ["Panes", "Windows", "Sessions", "Copying", "Other"]
        const rank = g => order.includes(g) ? order.indexOf(g) : order.length
        const list = []
        for (const line of lines) {
            if (defaults.has(line)) continue
            const [table, key, note] = line.split("\t")
            const at = note.indexOf(" › ")
            const desc = at < 0 ? note : note.slice(at + 3)
            const caps = keyCaps(key)
            list.push({
                group: at < 0 ? "Your own" : note.slice(0, at),
                desc: table.startsWith("copy-mode") ? (desc || "No description") + " (in copy mode)" : desc,
                caps: table === "prefix" ? [prefix, ...caps] : caps
            })
        }
        // By group, and inside one in tmux's order: sort() here doesn't keep it on its own
        list.forEach((r, i) => r.at = i)
        return mergeRows(list.sort((a, b) => rank(a.group) - rank(b.group) || a.at - b.at))
    }

    function nvimRows(text) {
        const data = JSON.parse(text.trim().split("\n").pop())
        if (data.missing) throw "Start Neovim once: it has to install the plugin " + data.missing + " first"
        const where = { x: " (selected text)", i: " (while typing)" }
        return mergeRows(data.rows.map(r => ({
            group: r.group,
            desc: r.desc + (where[r.mode] ?? ""),
            // "<Space>ff" -> Space, F, F
            caps: [].concat(...(r.key.match(/<[^<>]+>|./gu) ?? [])
                .map(k => keyCaps(k.length > 2 ? k.slice(1, -1) : k)))
        })))
    }

    function filtered(all, q) {
        const words = q.toLowerCase().split(/[\s+]+/).filter(w => w.length > 0)
        return all.filter(r => {
            const text = [r.group, r.desc, ...r.mods, ...r.keys].join(" ").toLowerCase()
            return words.every(w => text.includes(w))
        })
    }

    // Groups in the order they appear, each put into the column that is shortest so far.
    function layoutColumns(list, count) {
        const groups = new Map()
        for (const r of list) {
            if (!groups.has(r.group)) groups.set(r.group, [])
            groups.get(r.group).push(r)
        }
        const cols = Array.from({ length: count }, () => ({ size: 0, groups: [] }))
        for (const [name, rows] of groups) {
            const col = cols.reduce((a, b) => b.size < a.size ? b : a)
            col.groups.push({ name: name, rows: rows })
            col.size += rows.length + 2   // title and gap
        }
        return cols.map(c => c.groups)
    }

    // ---- window ----------------------------------------------------------------
    component KeyCap: Rectangle {
        property string label
        implicitWidth: Math.max(22, capText.implicitWidth + 12)
        implicitHeight: 22
        radius: 5
        color: Theme.bg2
        border.width: 1
        border.color: Theme.bg3

        Text {
            id: capText
            anchors.centerIn: parent
            text: parent.label
            color: Theme.fgBright
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 1
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.sectionRadius
        color: Theme.bg1
        border.width: 2
        border.color: Theme.green

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 44
                radius: 10
                color: Theme.bg2
                border.width: 2
                border.color: Theme.bg3

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    anchors.margins: 12
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 2
                    focus: true

                    onTextChanged: { root.query = text; flick.contentY = 0 }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search shortcuts…  (Tab: next tab, Esc closes)"
                        color: Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 2
                        visible: searchInput.text.length === 0
                    }

                    Keys.onPressed: (event) => {
                        const page = event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp
                        if (event.key === Qt.Key_Escape) {
                            root.close()
                        } else if (event.key === Qt.Key_Tab) {
                            root.switchTab(1)
                        } else if (event.key === Qt.Key_Backtab) {
                            root.switchTab(-1)
                        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_PageDown) {
                            flick.scrollBy(page ? flick.height : 60)
                        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_PageUp) {
                            flick.scrollBy(page ? -flick.height : -60)
                        } else {
                            return
                        }
                        event.accepted = true
                    }
                }
            }

            // Tabs. While searching, each says how much it has.
            Row {
                spacing: 8
                visible: root.tabs.length > 1

                Repeater {
                    model: root.tabs

                    Rectangle {
                        id: tabButton
                        required property var modelData
                        readonly property bool current: modelData.id === root.tab
                        readonly property int found: root.filtered(root.sheets[modelData.id] ?? [], root.query).length
                        implicitWidth: tabText.implicitWidth + 24
                        implicitHeight: 28
                        radius: Theme.pillRadius
                        color: current ? Theme.green : tabMouse.containsMouse ? Theme.bg3 : Theme.bg2

                        Text {
                            id: tabText
                            anchors.centerIn: parent
                            text: tabButton.modelData.name + (root.query.trim() ? "  " + tabButton.found : "")
                            color: tabButton.current ? Theme.bg0 : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize + 1
                            font.bold: tabButton.current
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tab = tabButton.modelData.id
                        }
                    }
                }
            }

            Text {
                visible: text.length > 0
                text: root.error || (root.rows.length > 0 && root.columns.every(c => c.length === 0) ? "Nothing found" : "")
                color: root.error ? Theme.red : Theme.fgDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 1
            }

            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: columnsRow.height
                boundsBehavior: Flickable.StopAtBounds

                function scrollBy(dy) {
                    contentY = Math.max(0, Math.min(contentY + dy, contentHeight - height))
                }

                Row {
                    id: columnsRow
                    width: flick.width
                    spacing: 28

                    Repeater {
                        model: root.columns

                        Column {
                            id: column
                            required property var modelData
                            width: (columnsRow.width - columnsRow.spacing * (root.columnCount - 1)) / root.columnCount
                            spacing: 18

                            Repeater {
                                model: column.modelData

                                Column {
                                    id: groupBox
                                    required property var modelData
                                    width: column.width
                                    spacing: 6

                                    Text {
                                        text: groupBox.modelData.name
                                        color: Theme.green
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize + 2
                                        font.bold: true
                                    }

                                    Repeater {
                                        model: groupBox.modelData.rows

                                        RowLayout {
                                            id: line
                                            required property var modelData
                                            width: groupBox.width
                                            spacing: 10

                                            Text {
                                                Layout.fillWidth: true
                                                text: line.modelData.desc
                                                textFormat: Text.PlainText
                                                color: Theme.fg
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSize
                                                wrapMode: Text.Wrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                            }

                                            Row {
                                                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                                                spacing: 4

                                                Repeater {
                                                    model: line.modelData.mods.concat(line.modelData.keys)

                                                    KeyCap {
                                                        required property string modelData
                                                        label: modelData
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
