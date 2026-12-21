import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
import "../"
import "emoji.js" as Emoji

// The launcher. Tab switches between its modes: apps, copied text, copied images, emoji.
// Toggled with `qs ipc call launcher toggle`, by the bar's pill and the keybind;
// `qs ipc call launcher emoji` opens the emoji right away.
PanelWindow {
    id: root
    screen: Quickshell.screens[0]

    implicitWidth: 700
    implicitHeight: 480
    color: "transparent"
    visible: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusiveZone: -1

    readonly property var modes: ["apps", "text", "images", "emoji"]
    readonly property var modeLabels: ({
        apps: "Apps", text: "Clipboard · Text", images: "Clipboard · Images", emoji: "Emoji"
    })
    property string mode: "apps"
    property string query: ""
    property int selectedIndex: 0
    property var expandedEntryIds: []   // apps whose desktop actions are expanded inline (Right arrow)

    function open(startMode) {
        mode = startMode || "apps"
        searchInput.text = ""   // the text box keeps its own copy of the query
        query = ""
        selectedIndex = 0
        expandedEntryIds = []
        visible = true
    }
    function close() { visible = false }

    onVisibleChanged: if (visible) searchInput.forceActiveFocus()

    function switchMode(next) {
        mode = next
        searchInput.text = ""
        query = ""
        selectedIndex = 0
        expandedEntryIds = []
        if (next === "text" || next === "images") refreshClipboard()
    }

    function cycleMode(delta) {
        const i = modes.indexOf(mode)
        switchMode(modes[(i + delta + modes.length) % modes.length])
    }

    function currentCount() {
        if (mode === "apps") return filteredApps().length
        if (mode === "text") return filteredClip(clipTextEntries).length
        if (mode === "images") return filteredClip(clipImageEntries).length
        return filteredEmoji().length
    }

    function isGridMode() { return mode === "images" || mode === "emoji" }
    function currentColumns() {
        if (mode === "images") return imagesGridView.columns
        if (mode === "emoji") return emojiGridView.columns
        return 1
    }

    function activateSelected(copyOnly) {
        const idx = selectedIndex
        if (mode === "apps") {
            const list = filteredApps()
            const item = list[idx]
            if (item) (item.isAction ? item.action : item.entry).execute()
        } else if (mode === "text") {
            const list = filteredClip(clipTextEntries)
            if (list[idx]) selectClip(list[idx].id)
        } else if (mode === "images") {
            const list = filteredClip(clipImageEntries)
            if (list[idx]) selectClip(list[idx].id)
        } else if (mode === "emoji") {
            const list = filteredEmoji()
            if (list[idx]) {
                if (copyOnly) copyText(list[idx].char)
                else typeAfterClose(list[idx].char)
            }
        }
        close()
    }

    IpcHandler {
        target: "launcher"
        function toggle() { if (root.visible) root.close(); else root.open() }
        function emoji() {
            if (!root.visible) root.open("emoji")
            else if (root.mode === "emoji") root.close()
            else root.switchMode("emoji")
        }
    }

    // ---------------- Apps ----------------
    // Flattens each entry's desktop actions (e.g. Firefox's "New Private
    // Window") into the same list, right after their parent app — either
    // while actively searching (matched by app or action name), or when the
    // app was explicitly expanded via the Right arrow (see expandedEntryIds).
    function filteredApps() {
        // Quickshell lists them in a different order after every start: sort by name.
        // The installer (only on the live ISO) comes first.
        const first = e => e.id === "veonar-install" ? 0 : 1
        const all = [...(DesktopEntries.applications.values ?? [])].sort((a, b) =>
            first(a) - first(b) || (a.name || "").localeCompare(b.name || "") || a.id.localeCompare(b.id))
        const q = query.toLowerCase()
        const result = []
        for (const e of all) {
            if (e.noDisplay) continue
            const nameHay = ((e.name || "") + " " + (e.genericName || "") + " " + (e.comment || "")).toLowerCase()
            const entryMatches = q === "" || nameHay.includes(q)
            const expanded = root.expandedEntryIds.includes(e.id)
            if (entryMatches) result.push({ isAction: false, entry: e, action: null })
            for (const a of e.actions) {
                const actionMatches = q !== "" && (a.name || "").toLowerCase().includes(q)
                if (expanded || (q !== "" && (entryMatches || actionMatches)))
                    result.push({ isAction: true, entry: e, action: a })
            }
        }
        return result
    }

    // Only expand/collapse repositions the view explicitly — filteredApps()
    // returns a fresh array on every call (search included), which QML treats
    // as a brand new model and resets scroll to the top; doing this on every
    // model change (rather than just here) fought with normal scrolling.
    function expandSelected() {
        const item = filteredApps()[selectedIndex]
        if (item && !item.isAction && item.entry.actions.length > 0 && !expandedEntryIds.includes(item.entry.id))
            expandedEntryIds = expandedEntryIds.concat([item.entry.id])
        Qt.callLater(() => appsListView.positionViewAtIndex(root.selectedIndex, ListView.Contain))
    }

    function collapseSelected() {
        const item = filteredApps()[selectedIndex]
        if (!item) return
        const idx = expandedEntryIds.indexOf(item.entry.id)
        if (idx === -1) return
        const copy = expandedEntryIds.slice()
        copy.splice(idx, 1)
        expandedEntryIds = copy
        if (item.isAction) {
            // land back on the parent app's row instead of a now-vanished action row
            const newList = filteredApps()
            const parentIdx = newList.findIndex(e => !e.isAction && e.entry.id === item.entry.id)
            if (parentIdx !== -1) selectedIndex = parentIdx
        }
        Qt.callLater(() => appsListView.positionViewAtIndex(root.selectedIndex, ListView.Contain))
    }

    // ---------------- Clipboard ----------------
    property var clipTextEntries: []
    property var clipImageEntries: []

    function refreshClipboard() { clipListProc.running = true }

    Process {
        id: clipListProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const texts = []
                const images = []
                for (const line of text.split("\n")) {
                    if (line.length === 0) continue
                    const tab = line.indexOf("\t")
                    if (tab < 0) continue
                    const id = line.slice(0, tab)
                    if (!/^[0-9]+$/.test(id)) continue    // ids end up in shell commands below
                    const preview = line.slice(tab + 1)
                    if (preview.startsWith("[[ binary data")) images.push({ id: id, preview: preview })
                    else texts.push({ id: id, preview: preview })
                }
                root.clipTextEntries = texts
                root.clipImageEntries = images
            }
        }
    }

    function filteredClip(list) {
        const q = query.toLowerCase()
        if (q === "") return list
        return list.filter(e => e.preview.toLowerCase().includes(q))
    }

    Process { id: copyProc }
    function selectClip(id) {
        copyProc.command = ["sh", "-c", "cliphist decode " + id + " | wl-copy"]
        copyProc.running = true
    }

    // `cliphist delete` reads an "<id>\t<preview>" line from stdin, but only
    // the id actually matters for matching (verified directly: a deliberately
    // wrong preview text still deleted the right entry by id alone). ids are
    // always plain integers (clipListProc skips anything else), so embedding one in
    // a shell command is safe — no arbitrary clipboard content ever touches
    // the command line. printf closes its own stdout when done, delivering
    // a real EOF, so cliphist (which reads until EOF for bulk-delete support)
    // exits on its own — no need to write()/force-kill a long-lived process.
    Process { id: deleteProc }
    function deleteClip(id) {
        deleteProc.command = ["sh", "-c", "printf '%s\\n' " + id + " | cliphist delete"]
        deleteProc.running = true
        deleteProc.exited.connect(function onDone() {
            deleteProc.exited.disconnect(onDone)
            root.refreshClipboard()
        })
    }

    // ---------------- Emoji ----------------
    Process { id: copyTextProc }
    function copyText(str) {
        copyTextProc.command = ["wl-copy", str]
        copyTextProc.running = true
    }

    // Types into the window that had focus before. The launcher holds the keyboard while
    // it's open, so wait a moment for the focus to go back.
    Process { id: typeProc }
    Timer {
        id: typeTimer
        property string str: ""
        interval: 120
        onTriggered: { typeProc.command = ["wtype", "-s", "30", str]; typeProc.running = true }
    }
    function typeAfterClose(str) { typeTimer.str = str; typeTimer.restart() }

    property var emojiList: Emoji.merge(favoriteEmoji, "")
    FileView {
        id: emojiFile
        path: Quickshell.shellPath("modules/emoji-list.txt")
        printErrors: false
        onLoaded: root.emojiList = Emoji.merge(root.favoriteEmoji, emojiFile.text())
    }

    readonly property var favoriteEmoji: [
        { char: "😀", name: "grinning" }, { char: "😃", name: "smiley" }, { char: "😄", name: "smile" },
        { char: "😁", name: "grin" }, { char: "😆", name: "laughing" }, { char: "😅", name: "sweat smile" },
        { char: "🤣", name: "rofl" }, { char: "😂", name: "joy tears" }, { char: "🙂", name: "slight smile" },
        { char: "🙃", name: "upside down" }, { char: "😉", name: "wink" }, { char: "😊", name: "blush" },
        { char: "😇", name: "innocent halo" }, { char: "😍", name: "heart eyes" }, { char: "🤩", name: "star struck" },
        { char: "😘", name: "kiss heart" }, { char: "😋", name: "yum" }, { char: "😛", name: "tongue" },
        { char: "😜", name: "wink tongue" }, { char: "🤪", name: "zany" }, { char: "🤔", name: "thinking" },
        { char: "🤨", name: "raised eyebrow" }, { char: "😐", name: "neutral" }, { char: "😑", name: "expressionless" },
        { char: "😶", name: "no mouth" }, { char: "🙄", name: "eye roll" }, { char: "😏", name: "smirk" },
        { char: "😒", name: "unamused" }, { char: "😬", name: "grimace" }, { char: "🤐", name: "zipper mouth" },
        { char: "😴", name: "sleeping" }, { char: "😪", name: "sleepy" }, { char: "😮", name: "open mouth" },
        { char: "😯", name: "hushed" }, { char: "😲", name: "astonished" }, { char: "😳", name: "flushed" },
        { char: "🥵", name: "hot" }, { char: "🥶", name: "cold" }, { char: "😱", name: "scream" },
        { char: "😨", name: "fearful" }, { char: "😰", name: "anxious sweat" }, { char: "😥", name: "sad relieved" },
        { char: "😢", name: "cry" }, { char: "😭", name: "sob" }, { char: "😤", name: "triumph" },
        { char: "😠", name: "angry" }, { char: "😡", name: "rage" }, { char: "🤬", name: "cursing" },
        { char: "🥳", name: "party" }, { char: "😎", name: "sunglasses cool" }, { char: "🤓", name: "nerd" },
        { char: "🧐", name: "monocle" }, { char: "😷", name: "mask sick" }, { char: "🤒", name: "thermometer" },
        { char: "🤕", name: "bandage hurt" }, { char: "🤢", name: "nauseated" }, { char: "🤮", name: "vomit" },
        { char: "🥴", name: "woozy" }, { char: "😵", name: "dizzy" }, { char: "🤯", name: "mind blown" },
        { char: "🥱", name: "yawn" },
        { char: "👍", name: "thumbs up" }, { char: "👎", name: "thumbs down" }, { char: "👌", name: "ok hand" },
        { char: "✌️", name: "peace victory" }, { char: "🤞", name: "fingers crossed" }, { char: "🤟", name: "love you gesture" },
        { char: "🤘", name: "rock on" }, { char: "👊", name: "fist bump" }, { char: "✊", name: "raised fist" },
        { char: "👏", name: "clap" }, { char: "🙌", name: "raise hands" }, { char: "🙏", name: "pray thanks" },
        { char: "🤝", name: "handshake" }, { char: "💪", name: "flex muscle" }, { char: "👋", name: "wave hello" },
        { char: "🖐️", name: "hand" }, { char: "☝️", name: "index up" }, { char: "👉", name: "point right" },
        { char: "👈", name: "point left" }, { char: "👇", name: "point down" }, { char: "☕", name: "coffee" },
        { char: "❤️", name: "red heart" }, { char: "🧡", name: "orange heart" }, { char: "💛", name: "yellow heart" },
        { char: "💚", name: "green heart" }, { char: "💙", name: "blue heart" }, { char: "💜", name: "purple heart" },
        { char: "🖤", name: "black heart" }, { char: "🤍", name: "white heart" }, { char: "💔", name: "broken heart" },
        { char: "💯", name: "hundred points" }, { char: "🔥", name: "fire" }, { char: "✨", name: "sparkles" },
        { char: "⭐", name: "star" }, { char: "🌟", name: "glowing star" }, { char: "💫", name: "dizzy star" },
        { char: "💥", name: "boom explosion" }, { char: "💢", name: "anger symbol" }, { char: "💦", name: "sweat droplets" },
        { char: "🎉", name: "party popper" }, { char: "🎊", name: "confetti" }, { char: "🎁", name: "gift" },
        { char: "🏆", name: "trophy" }, { char: "🥇", name: "gold medal" }, { char: "🎯", name: "dart target" },
        { char: "💡", name: "lightbulb idea" }, { char: "🔑", name: "key" }, { char: "🔒", name: "locked" },
        { char: "🔓", name: "unlocked" }, { char: "⚙️", name: "gear settings" }, { char: "🛠️", name: "tools" },
        { char: "🔧", name: "wrench" }, { char: "💻", name: "laptop" }, { char: "⌨️", name: "keyboard" },
        { char: "🖥️", name: "desktop computer" }, { char: "🖱️", name: "mouse" }, { char: "📱", name: "phone mobile" },
        { char: "🔋", name: "battery" }, { char: "🔌", name: "plug" }, { char: "📡", name: "satellite antenna" },
        { char: "🐧", name: "penguin linux" }, { char: "🐍", name: "snake python" }, { char: "🦀", name: "crab rust" },
        { char: "🐛", name: "bug" }, { char: "🕷️", name: "spider" }, { char: "🐶", name: "dog" },
        { char: "🐱", name: "cat" }, { char: "🦊", name: "fox" }, { char: "🐻", name: "bear" },
        { char: "🐼", name: "panda" }, { char: "🐸", name: "frog" }, { char: "🦉", name: "owl" },
        { char: "🍕", name: "pizza" }, { char: "🍔", name: "burger" }, { char: "🍟", name: "fries" },
        { char: "🌮", name: "taco" }, { char: "🍩", name: "donut" }, { char: "🍪", name: "cookie" },
        { char: "🍺", name: "beer" }, { char: "🍷", name: "wine" }, { char: "🥃", name: "whiskey" },
        { char: "☕", name: "coffee cup" }, { char: "🍎", name: "apple" }, { char: "🍌", name: "banana" },
        { char: "🚀", name: "rocket" }, { char: "✈️", name: "airplane" }, { char: "🚗", name: "car" },
        { char: "🚲", name: "bicycle" }, { char: "🏠", name: "house home" }, { char: "🌍", name: "earth globe" },
        { char: "☀️", name: "sun" }, { char: "🌙", name: "moon" }, { char: "⛅", name: "cloud sun" },
        { char: "⚡", name: "lightning bolt" }, { char: "❄️", name: "snowflake" }, { char: "🌈", name: "rainbow" },
        { char: "✅", name: "check mark" }, { char: "❌", name: "cross mark x" }, { char: "⚠️", name: "warning" },
        { char: "❓", name: "question mark" }, { char: "❗", name: "exclamation mark" }, { char: "➕", name: "plus" },
        { char: "➖", name: "minus" }, { char: "🔴", name: "red circle" }, { char: "🟢", name: "green circle" },
        { char: "🟡", name: "yellow circle" }, { char: "🔵", name: "blue circle" }, { char: "⬛", name: "black square" },
        { char: "⬜", name: "white square" }, { char: "▶️", name: "play button" }, { char: "⏸️", name: "pause button" },
        { char: "🔁", name: "repeat loop" }, { char: "🔀", name: "shuffle" }
    ]

    function filteredEmoji() { return Emoji.filter(emojiList, query) }

    // ---------------- UI ----------------
    Rectangle {
        anchors.fill: parent
        radius: Theme.sectionRadius
        color: Theme.bg1
        border.width: 2
        border.color: Theme.green

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            RowLayout {
                spacing: 8

                Repeater {
                    model: root.modes

                    Rectangle {
                        required property string modelData
                        implicitWidth: tabLabel.implicitWidth + 20
                        implicitHeight: 28
                        radius: Theme.pillRadius
                        color: root.mode === modelData ? Theme.green : Theme.bg2

                        Text {
                            id: tabLabel
                            anchors.centerIn: parent
                            text: root.modeLabels[parent.modelData]
                            color: root.mode === parent.modelData ? Theme.bg0 : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            font.bold: root.mode === parent.modelData
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.switchMode(parent.modelData)
                        }
                    }
                }
            }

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

                    onTextChanged: { root.query = text; root.selectedIndex = 0 }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.mode === "emoji" ? "Search emoji…  (Enter types it, Shift+Enter copies)" : "Search…"
                        color: Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize + 2
                        visible: searchInput.text.length === 0
                    }

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            root.close()
                            event.accepted = true
                        } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                            // Shift+Tab arrives as Key_Backtab, not Key_Tab with a modifier
                            root.cycleMode(event.key === Qt.Key_Backtab ? -1 : 1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Down) {
                            // in a grid, Down should jump a whole row, not to the next cell
                            const step = root.isGridMode() ? root.currentColumns() : 1
                            root.selectedIndex = Math.min(root.selectedIndex + step, Math.max(0, root.currentCount() - 1))
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up) {
                            const step = root.isGridMode() ? root.currentColumns() : 1
                            root.selectedIndex = Math.max(root.selectedIndex - step, 0)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Right) {
                            if (root.mode === "apps") root.expandSelected()
                            else if (root.isGridMode())
                                root.selectedIndex = Math.min(root.selectedIndex + 1, Math.max(0, root.currentCount() - 1))
                            event.accepted = true
                        } else if (event.key === Qt.Key_Left) {
                            if (root.mode === "apps") root.collapseSelected()
                            else if (root.isGridMode())
                                root.selectedIndex = Math.max(root.selectedIndex - 1, 0)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.activateSelected((event.modifiers & Qt.ShiftModifier) !== 0)
                            event.accepted = true
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: appsListView
                    anchors.fill: parent
                    visible: root.mode === "apps"
                    clip: true
                    currentIndex: root.selectedIndex
                    highlightMoveDuration: 0
                    model: root.filteredApps()

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: 44
                        radius: 8
                        color: index === root.selectedIndex ? Theme.bg3 : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 10

                            // indent under the parent app when this is one of its actions
                            Item { implicitWidth: modelData.isAction ? 24 : 0 }

                            IconImage {
                                implicitWidth: 28
                                implicitHeight: 28
                                source: Quickshell.iconPath(
                                    modelData.isAction && modelData.action.icon.length > 0 ? modelData.action.icon : modelData.entry.icon,
                                    "application-x-executable")
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.isAction ? modelData.action.name : modelData.entry.name
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize
                                elide: Text.ElideRight
                            }
                            // chevron: this app has more launch options — Right arrow reveals them
                            Text {
                                visible: !modelData.isAction && modelData.entry.actions.length > 0
                                text: "›"
                                color: root.expandedEntryIds.includes(modelData.entry?.id ?? "") ? Theme.green : Theme.fgDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize + 2
                                font.bold: true
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = index
                            onClicked: { root.selectedIndex = index; root.activateSelected() }
                        }
                    }
                }

                ListView {
                    anchors.fill: parent
                    visible: root.mode === "text"
                    clip: true
                    currentIndex: root.selectedIndex
                    highlightMoveDuration: 0
                    model: root.filteredClip(root.clipTextEntries)

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: 40
                        radius: 8
                        color: index === root.selectedIndex ? Theme.bg3 : "transparent"

                        Text {
                            anchors.fill: parent
                            anchors.margins: 10
                            anchors.rightMargin: 34
                            verticalAlignment: Text.AlignVCenter
                            text: modelData.preview
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = index
                            onClicked: { root.selectedIndex = index; root.activateSelected() }
                        }

                        // delete this entry — for clearing sensitive stuff (passwords, etc.)
                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.rightMargin: 12
                            text: "✕"
                            color: Theme.redBr
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -8
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.deleteClip(modelData.id)
                            }
                        }
                    }
                }

                GridView {
                    id: imagesGridView
                    anchors.fill: parent
                    visible: root.mode === "images"
                    clip: true
                    // stretch cells to fill the row exactly instead of leaving a gap on the right
                    property int columns: Math.max(1, Math.floor(width / 130))
                    cellWidth: width / columns
                    cellHeight: 130
                    currentIndex: root.selectedIndex
                    highlightMoveDuration: 0
                    model: root.filteredClip(root.clipImageEntries)

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: GridView.view.cellWidth - 10
                        height: GridView.view.cellHeight - 10
                        radius: 8
                        color: index === root.selectedIndex ? Theme.bg3 : Theme.bg2
                        border.width: index === root.selectedIndex ? 2 : 0
                        border.color: Theme.green

                        property string b64: ""

                        Process {
                            running: true
                            command: ["sh", "-c", "cliphist decode " + modelData.id + " | base64 -w0"]
                            stdout: StdioCollector { onStreamFinished: b64 = text }
                        }

                        Image {
                            anchors.fill: parent
                            anchors.margins: 6
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            source: b64.length > 0 ? "data:image/png;base64," + b64 : ""
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = index
                            onClicked: { root.selectedIndex = index; root.activateSelected() }
                        }

                        // delete this entry — for clearing sensitive stuff (passwords, etc.)
                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 4
                            width: 20
                            height: 20
                            radius: 10
                            color: Theme.bg0

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: Theme.redBr
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 2
                            }

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.deleteClip(modelData.id)
                            }
                        }
                    }
                }

                GridView {
                    id: emojiGridView
                    anchors.fill: parent
                    visible: root.mode === "emoji"
                    clip: true
                    property int columns: Math.max(1, Math.floor(width / 90))
                    cellWidth: width / columns
                    cellHeight: 90
                    currentIndex: root.selectedIndex
                    highlightMoveDuration: 0
                    model: root.filteredEmoji()

                    delegate: Rectangle {
                        id: emojiDelegate
                        required property var modelData
                        required property int index
                        width: GridView.view.cellWidth - 10
                        height: GridView.view.cellHeight - 10
                        radius: 8
                        color: index === root.selectedIndex ? Theme.bg3 : Theme.bg2

                        Column {
                            anchors.centerIn: parent
                            spacing: 2

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: emojiDelegate.modelData.char
                                font.pixelSize: 32
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: emojiDelegate.modelData.name
                                color: Theme.fgDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize - 3
                                elide: Text.ElideRight
                                width: emojiDelegate.width - 4
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = index
                            onClicked: { root.selectedIndex = index; root.activateSelected() }
                        }
                    }
                }
            }
        }
    }
}
