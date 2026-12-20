import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../"

// Shortcut cheatsheet (SUPER+/), toggled via `qs ipc call cheatsheet toggle`.
// Nothing is listed here by hand: it reads the keybinds Hyprland is using right now, so it
// is never outdated and includes the user's own. Names and groups come from each bind's
// description, "group › text", which core/hypr/lib.lua fills from `group` and `desc`.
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

    property var rows: []        // [{ group, desc, mods: [..], keys: [..] }]
    property string query: ""
    property string error: ""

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
        bindsProc.running = true
        visible = true
    }
    function close() { visible = false }

    onVisibleChanged: if (visible) searchInput.forceActiveFocus()

    Process {
        id: bindsProc
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.rows = root.toRows(JSON.parse(text))
                    root.error = ""
                } catch (e) {
                    root.error = "Could not read the keybinds from Hyprland"
                    console.warn("cheatsheet:", e)
                }
            }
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
                        text: "Search shortcuts…  (Esc closes)"
                        color: Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 2
                        visible: searchInput.text.length === 0
                    }

                    Keys.onPressed: (event) => {
                        const page = event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp
                        if (event.key === Qt.Key_Escape) {
                            root.close()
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
