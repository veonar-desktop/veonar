import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Widgets
import "../"
import "../widgets/controls"

// What's inside the settings window (SettingsWindow.qml). Every change applies at once and goes
// into ~/.config/veonar/settings.json through Settings.set(). Files the user wrote by hand are
// never changed: what they decide is shown here, but can't be switched.
Rectangle {
    id: root
    color: Theme.bg1
    focus: true

    signal closeRequested()

    readonly property var pages: [
        { id: "look",  name: "Look",  icon: 0xf03d8 },
        { id: "bar",   name: "Bar",   icon: 0xf035c },
        { id: "apps",  name: "Apps",  icon: 0xf003b },
        { id: "input", name: "Input", icon: 0xf030c }
    ]
    property string page: "look"
    property var picking: null    // { path, title, kind }: an app is being chosen

    Component.onCompleted: {
        Settings.checkWallpaper()
        forceActiveFocus()
    }

    Keys.onEscapePressed: {
        if (picking) picking = null
        else closeRequested()
    }
    // Ctrl+Tab goes through the pages, Tab through what's on one
    Keys.onPressed: event => {
        if (!(event.modifiers & Qt.ControlModifier) || ![Qt.Key_Tab, Qt.Key_Backtab].includes(event.key)) return
        event.accepted = true
        const step = event.key === Qt.Key_Tab ? 1 : -1
        const i = pages.findIndex(p => p.id === page)
        page = pages[(i + step + pages.length) % pages.length].id
    }
    onPageChanged: scroll.contentY = 0

    // What's chosen, or else what Hyprland uses. Right after a change it hasn't reloaded yet.
    function inUse(group, key, fallback) {
        const path = group + "." + key
        if (Settings.decidedBy(path) === "") {
            const own = Settings.pick(Settings.chosen, path)
            if (own !== undefined) return own
        }
        return Settings.desktop[group]?.[key] ?? fallback
    }

    // ---------------- building blocks ----------------
    // One setting: what it is, who decides it, the control for it, and back to the default
    component Option: RowLayout {
        id: option
        property string title
        property string note
        property var paths: []    // what "Reset" takes out
        readonly property string decidedBy: paths.map(p => Settings.decidedBy(p)).find(f => f !== "") ?? ""
        readonly property bool isChosen: paths.some(p => Settings.pick(Settings.chosen, p) !== undefined)
        default property alias control: slot.data
        Layout.fillWidth: true
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label { Layout.fillWidth: true; text: option.title; elide: Text.ElideRight }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: option.decidedBy !== "" ? "Set in " + option.decidedBy + ", in ~/.config/veonar" : option.note
                color: option.decidedBy !== "" ? Theme.orange : Theme.fgDim
                font.pixelSize: Theme.fontSize
                wrapMode: Text.Wrap
            }
        }
        RowLayout {
            id: slot
            enabled: option.decidedBy === "" && !Settings.broken
            opacity: enabled ? 1 : 0.4
            spacing: 6
        }
        ResetText {
            shown: option.isChosen
            onClicked: {
                const values = {}
                for (const p of option.paths) values[p] = undefined
                Settings.setAll(values)
            }
        }
    }

    component ResetText: Label {
        id: reset
        property bool shown: false
        signal clicked()
        Layout.preferredWidth: 42
        text: "Reset"
        color: resetHover.hovered ? Theme.red : activeFocus ? Theme.fgBright : Theme.fgDim
        opacity: shown ? 1 : 0
        enabled: shown
        activeFocusOnTab: shown
        Keys.onSpacePressed: clicked()
        HoverHandler { id: resetHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: reset.clicked() }
    }

    component Separator: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.bg3 }

    // ---------------- window ----------------
    RowLayout {
        anchors.fill: parent
        spacing: 0
        enabled: !root.picking

        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 180
            color: Theme.bg0

            Column {
                anchors { fill: parent; margins: 12 }
                spacing: 4

                Repeater {
                    model: root.pages

                    Rectangle {
                        id: entry
                        required property var modelData
                        readonly property bool current: modelData.id === root.page
                        width: parent.width
                        height: 38
                        radius: 8
                        activeFocusOnTab: true
                        color: current ? Theme.bg3 : entryHover.hovered ? Theme.bg2 : "transparent"
                        border.width: activeFocus ? 2 : 0
                        border.color: Theme.green
                        Keys.onSpacePressed: root.page = modelData.id
                        Keys.onReturnPressed: root.page = modelData.id

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 12
                            spacing: 10
                            Label {
                                text: String.fromCodePoint(entry.modelData.icon)
                                font.pixelSize: Theme.iconSize
                                color: entry.current ? Theme.green : Theme.fgDim
                            }
                            Label { text: entry.modelData.name; font.bold: entry.current }
                        }
                        HoverHandler { id: entryHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.page = entry.modelData.id }
                    }
                }
            }
        }

        Flickable {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: content.height + 40
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: content
                x: 20
                y: 20
                width: scroll.width - 40
                spacing: 18

                Label {
                    Layout.fillWidth: true
                    visible: Settings.broken
                    text: "~/.config/veonar/settings.json can't be read, so nothing can be changed here. Repair it or delete it."
                    color: Theme.red
                    wrapMode: Text.Wrap
                }

                Loader {
                    Layout.fillWidth: true
                    sourceComponent: ({ look: lookPage, bar: barPage, apps: appsPage, input: inputPage })[root.page]
                }
            }
        }
    }

    // ---------------- Look ----------------
    Component {
        id: lookPage

        ColumnLayout {
            id: look
            spacing: 18

            readonly property string standard: "/usr/share/veonar/wallpapers/default.png"
            readonly property string home: Quickshell.env("HOME")
            readonly property string folder: Settings.chosen.wallpaperFolder ?? home + "/Pictures"
            readonly property bool decided: Settings.decidedBy("wallpaper") !== ""

            function pathOf(url) { return decodeURIComponent(url.toString().replace(/^file:\/\//, "")) }
            function urlOf(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/") }

            Section {
                title: "Wallpaper"
                note: look.decided ? "~/.config/veonar/wallpaper is your own, and it wins. Move it away to choose one here."
                                   : "Also for the lock screen. Veonar's own, and pictures in " + look.folder.replace(look.home, "~")

                GridView {
                    id: grid
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(3, Math.ceil(count / columns)) * cellHeight
                    readonly property int columns: Math.max(1, Math.floor(width / 160))
                    cellWidth: width / columns
                    cellHeight: Math.round(cellWidth * 9 / 16)
                    clip: true
                    enabled: !look.decided && !Settings.broken
                    opacity: enabled ? 1 : 0.4
                    boundsBehavior: Flickable.StopAtBounds
                    activeFocusOnTab: true
                    keyNavigationEnabled: true
                    model: [look.standard].concat(own, found.filter(path => path !== look.standard && !own.includes(path)))
                    property var own: []      // Veonar's others
                    property var found: []    // in the user's folder

                    function pathsOf(list) {
                        const paths = []
                        for (let i = 0; i < list.count; i++) paths.push(list.get(i, "filePath"))
                        return paths
                    }

                    // "" is Veonar's own: its file may get another name one day
                    function choose(path) { Settings.set("wallpaper", path === look.standard ? undefined : path) }
                    Keys.onSpacePressed: if (currentIndex >= 0) choose(model[currentIndex])
                    Keys.onReturnPressed: if (currentIndex >= 0) choose(model[currentIndex])

                    FolderListModel {
                        id: ownFiles
                        folder: look.urlOf(look.standard.replace(/\/[^/]*$/, ""))
                        nameFilters: ["*.png"]
                        showDirs: false
                        onStatusChanged: if (status === FolderListModel.Ready) grid.own = grid.pathsOf(ownFiles).filter(path => path !== look.standard)
                    }
                    FolderListModel {
                        id: files
                        folder: look.urlOf(look.folder)
                        nameFilters: ["*.png", "*.jpg", "*.jpeg"]
                        caseSensitive: false
                        showDirs: false
                        onStatusChanged: if (status === FolderListModel.Ready) grid.found = grid.pathsOf(files)
                    }

                    delegate: Item {
                        id: tile
                        required property string modelData
                        required property int index
                        readonly property bool current: modelData === (Settings.wallpaper || look.standard)
                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            anchors { fill: parent; margins: 4 }
                            color: Theme.bg2
                            border.width: 2
                            border.color: tile.current ? Theme.green
                                : (grid.activeFocus && grid.currentIndex === tile.index) || tileHover.hovered ? Theme.fgBright : "transparent"

                            Label {
                                anchors.centerIn: parent
                                visible: picture.status !== Image.Ready
                                text: picture.status === Image.Error ? "Can't be shown" : "…"
                                color: Theme.fgDim
                                font.pixelSize: Theme.fontSize
                            }
                            Image {
                                id: picture
                                anchors { fill: parent; margins: 2 }
                                source: look.urlOf(tile.modelData)
                                sourceSize.width: 320    // a small copy: photos are large
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                        HoverHandler { id: tileHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: grid.choose(tile.modelData) }
                    }
                }

                RowLayout {
                    spacing: 8
                    Button {
                        text: "Choose a picture…"
                        enabled: grid.enabled
                        onClicked: picturePicker.open()
                    }
                    Button { text: "Another folder…"; enabled: !Settings.broken; onClicked: folderPicker.open() }
                    ResetText {
                        shown: Settings.chosen.wallpaper !== undefined || Settings.chosen.wallpaperFolder !== undefined
                        onClicked: Settings.setAll({ wallpaper: undefined, wallpaperFolder: undefined })
                    }
                }
            }

            FileDialog {
                id: picturePicker
                title: "Choose a wallpaper"
                currentFolder: look.urlOf(look.folder)
                nameFilters: ["Pictures (*.png *.jpg *.jpeg)"]
                onAccepted: Settings.set("wallpaper", look.pathOf(selectedFile))
            }
            FolderDialog {
                id: folderPicker
                title: "Show the pictures of a folder"
                currentFolder: look.urlOf(look.folder)
                onAccepted: Settings.set("wallpaperFolder", look.pathOf(selectedFolder))
            }

            Separator {}

            Option {
                title: "Accent color"
                note: "The bar, the shell's windows and the active window's border. Not the apps"
                paths: ["colors.green", "colors.greenBr"]

                Repeater {
                    // color, and the lighter one below the mouse
                    model: [["#a9b665", "#b8bb26"], ["#8ec07c", "#a3d391"], ["#83a598", "#9cbcaf"], ["#d3869b", "#e5a2b5"],
                            ["#e78a4e", "#fe8019"], ["#d8a657", "#fabd2f"], ["#ea6962", "#fb4934"]]

                    Rectangle {
                        id: swatch
                        required property var modelData
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        activeFocusOnTab: true
                        color: modelData[0]
                        border.width: activeFocus || Theme.green.toString() === modelData[0] ? 3 : 0
                        border.color: Theme.fgBright
                        function choose() { Settings.setAll({ "colors.green": modelData[0], "colors.greenBr": modelData[1] }) }
                        Keys.onSpacePressed: choose()
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: swatch.choose() }
                    }
                }
            }
            Option {
                title: "Text size"
                note: "In the bar and the shell's windows"
                paths: ["fontSize"]
                Stepper { value: Theme.fontSize; min: 8; max: 24; onChanged: value => Settings.set("fontSize", value) }
            }
            Option {
                title: "Icon size"
                paths: ["iconSize"]
                Stepper { value: Theme.iconSize; min: 8; max: 32; onChanged: value => Settings.set("iconSize", value) }
            }
        }
    }

    // ---------------- Bar ----------------
    readonly property var itemNames: ({
        launcher: "Launcher", workspaces: "Workspaces", cpu: "Processor", memory: "Memory", vram: "Graphics memory",
        temperature: "Temperature", volume: "Volume", brightness: "Brightness", updates: "Updates",
        containers: "Containers", network: "Network and Bluetooth", battery: "Battery", clock: "Clock",
        tray: "Icons of running apps", logout: "Log out, restart, shut down"
    })

    component Items: Section {
        id: items
        property string side: "left"
        readonly property string path: "bar." + side
        readonly property string decidedBy: Settings.decidedBy(path)
        readonly property var names: side === "left" ? Settings.barLeft : Settings.barRight
        readonly property var otherSide: side === "left" ? Settings.barRight : Settings.barLeft
        readonly property string otherPath: side === "left" ? "bar.right" : "bar.left"
        note: decidedBy !== "" ? "Set in " + decidedBy + ", in ~/.config/veonar" : ""

        function move(i, by) {
            const list = [...names]
            list.splice(i + by, 0, list.splice(i, 1)[0])
            Settings.set(path, list)
        }

        Repeater {
            model: items.names

            RowLayout {
                id: item
                required property string modelData
                required property int index
                Layout.fillWidth: true
                enabled: items.decidedBy === "" && !Settings.broken
                opacity: enabled ? 1 : 0.4
                spacing: 6

                Label { Layout.fillWidth: true; text: root.itemNames[item.modelData] ?? item.modelData; elide: Text.ElideRight }
                Button { text: "↑"; enabled: item.index > 0; onClicked: items.move(item.index, -1) }
                Button { text: "↓"; enabled: item.index < items.names.length - 1; onClicked: items.move(item.index, 1) }
                Button {
                    text: items.side === "left" ? "To the right" : "To the left"
                    enabled: Settings.decidedBy(items.otherPath) === ""
                    onClicked: {
                        const rest = items.names.filter((n, i) => i !== item.index)
                        // next to the middle, on both sides
                        const other = items.side === "left" ? [item.modelData, ...items.otherSide] : [...items.otherSide, item.modelData]
                        Settings.setAll({ [items.path]: rest, [items.otherPath]: other })
                    }
                }
                Button { text: "Hide"; onClicked: Settings.set(items.path, items.names.filter((n, i) => i !== item.index)) }
            }
        }
    }

    Component {
        id: barPage

        ColumnLayout {
            id: bar
            spacing: 18
            readonly property var hidden: Settings.allItems.filter(n => !Settings.barLeft.includes(n) && !Settings.barRight.includes(n))

            Option {
                title: "Height"
                paths: ["bar.height"]
                Stepper { value: Theme.barHeight; min: 24; max: 60; step: 2; onChanged: value => Settings.set("bar.height", value) }
            }
            Option {
                title: "Window title in the middle"
                paths: ["bar.title"]
                Toggle { on: Settings.barTitle; onToggled: Settings.set("bar.title", !Settings.barTitle) }
            }
            Option {
                id: clock
                title: "Clock"
                note: "Now: " + Qt.formatDateTime(new Date(), Settings.clock)
                paths: ["clock"]
                Choice {
                    choices: [[Settings.defaultClock, "Long"], ["ddd dd MMM  HH:mm", "Short"], ["HH:mm", "Time"], ["h:mm AP", "12 hours"]]
                    value: Settings.clock
                    onChosen: value => Settings.set("clock", value)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                enabled: clock.decidedBy === "" && !Settings.broken
                opacity: enabled ? 1 : 0.4
                spacing: 8
                Field {
                    id: format
                    Layout.fillWidth: true
                    placeholder: "Your own format"
                    readonly property string current: Settings.clock
                    onCurrentChanged: text = current
                    Component.onCompleted: text = current
                    onAccepted: if (text.trim() !== "") Settings.set("clock", text)
                }
                Button { text: "Use"; visible: format.text !== Settings.clock; onClicked: format.accepted() }
            }
            Label {
                Layout.fillWidth: true
                text: "dddd weekday · dd day · MMMM month · yyyy year · HH:mm 24 hours · h:mm AP 12 hours"
                color: Theme.fgDim
                font.pixelSize: Theme.fontSize
                wrapMode: Text.Wrap
            }

            Separator {}
            Items { title: "Left"; side: "left" }
            Items { title: "Right"; side: "right" }

            Section {
                title: "Hidden"
                visible: bar.hidden.length > 0
                Repeater {
                    model: bar.hidden

                    RowLayout {
                        id: hiddenItem
                        required property string modelData
                        Layout.fillWidth: true
                        spacing: 6
                        Label { Layout.fillWidth: true; text: root.itemNames[hiddenItem.modelData] ?? hiddenItem.modelData }
                        Button {
                            text: "Show"
                            enabled: Settings.decidedBy("bar.right") === "" && !Settings.broken
                            onClicked: Settings.set("bar.right", [hiddenItem.modelData, ...Settings.barRight])
                        }
                    }
                }
            }
            Button {
                text: "Veonar's order"
                visible: ["bar.left", "bar.right"].some(p => Settings.pick(Settings.chosen, p) !== undefined)
                onClicked: Settings.setAll({ "bar.left": undefined, "bar.right": undefined })
            }
        }
    }

    // ---------------- Apps ----------------
    // The command of an app as text, for a shell
    function commandOf(entry) {
        return entry.command.map(w => /^[\w@%+=:,.\/-]+$/.test(w) ? w : "'" + w.replace(/'/g, "'\\''") + "'").join(" ")
    }
    function entries(kind) {
        const is = { terminal: e => e.categories.includes("TerminalEmulator"),
                     browser: e => e.categories.includes("WebBrowser"),
                     // not every file manager says that it's one
                     fileManager: e => e.categories.includes("FileManager") || /^(nemo|thunar|pcmanfm(-qt)?|org\.gnome\.Nautilus|org\.kde\.dolphin)$/i.test(e.id),
                     any: e => true }[kind]
        return [...DesktopEntries.applications.values].filter(e => !e.noDisplay && !e.runInTerminal && e.command.length > 0 && is(e))
            .sort((a, b) => a.name.localeCompare(b.name))
    }
    // An app's name if we know the command, or else the command
    function nameOf(command) {
        if (command === false) return "Nothing"
        if (!command) return ""
        const plain = command.replace(/^uwsm app -- /, "")
        return entries("any").find(e => commandOf(e) === plain)?.name ?? entries("any").find(e => e.command[0].split("/").pop() === plain)?.name ?? plain
    }

    component AppOption: Option {
        id: appOption
        property string group: "apps"
        property string key
        property string kind: "any"
        paths: [group + "." + key]
        readonly property var command: root.inUse(group, key, "")
        note: typeof command === "string" ? command : ""
        Label { text: root.nameOf(appOption.command); color: Theme.fgBright; Layout.maximumWidth: 220; elide: Text.ElideRight }
        Button {
            text: "Change…"
            onClicked: root.picking = { path: appOption.paths[0], title: appOption.title, kind: appOption.kind, magic: appOption.group === "magic" }
        }
    }

    Component {
        id: appsPage

        ColumnLayout {
            spacing: 18

            Section {
                title: "What the shortcuts open"
                AppOption { title: "Terminal"; key: "terminal"; kind: "terminal" }
                AppOption { title: "Browser"; key: "browser"; kind: "browser" }
                AppOption { title: "Files"; key: "fileManager"; kind: "fileManager" }
            }
            Separator {}
            Section {
                title: "Magic workspaces"
                note: "These apps start with the desktop: log out and in again to see a change."
                AppOption { title: "Alt + 1"; group: "magic"; key: "1" }
                AppOption { title: "Alt + 2"; group: "magic"; key: "2" }
                AppOption { title: "Alt + 3"; group: "magic"; key: "3" }
                AppOption { title: "Alt + 4"; group: "magic"; key: "4" }
            }
        }
    }

    // ---------------- Input ----------------
    Component {
        id: inputPage

        ColumnLayout {
            id: input
            spacing: 18
            function value(key, fallback) { return root.inUse("input", key, fallback) }

            Section { title: "Keyboard" }
            Option {
                title: "Wait before a held key repeats"
                paths: ["input.repeatDelay"]
                Stepper { value: input.value("repeatDelay", 200); min: 100; max: 1000; step: 50; unit: " ms"; onChanged: value => Settings.set("input.repeatDelay", value) }
            }
            Option {
                title: "Repeats per second"
                paths: ["input.repeatRate"]
                Stepper { value: input.value("repeatRate", 70); min: 10; max: 120; step: 5; onChanged: value => Settings.set("input.repeatRate", value) }
            }
            Field { Layout.fillWidth: true; placeholder: "Try it here" }

            Separator {}
            Section { title: "Mouse and touchpad" }
            Option {
                title: "Pointer speed"
                note: "0 is normal"
                paths: ["input.mouseSpeed"]
                Stepper {
                    value: Math.round(input.value("mouseSpeed", 0) * 10)
                    min: -10; max: 10
                    onChanged: value => Settings.set("input.mouseSpeed", value / 10)
                }
            }
            Option {
                title: "Natural scrolling on the touchpad"
                note: "The page follows your fingers"
                paths: ["input.naturalScroll"]
                Toggle {
                    on: input.value("naturalScroll", true)
                    onToggled: Settings.set("input.naturalScroll", !input.value("naturalScroll", true))
                }
            }
            Label {
                Layout.fillWidth: true
                text: "If your hypr.lua changes one of these in “setup”, that wins. The keyboard layout is a setting of the whole system: localectl."
                color: Theme.fgDim
                font.pixelSize: Theme.fontSize
                wrapMode: Text.Wrap
            }
        }
    }

    // ---------------- choosing an app ----------------
    Rectangle {
        anchors.fill: parent
        visible: !!root.picking
        color: Qt.rgba(0, 0, 0, 0.5)
        TapHandler { onTapped: root.picking = null }

        Rectangle {
            anchors.centerIn: parent
            width: 460
            height: Math.min(520, parent.height - 40)
            radius: Theme.sectionRadius
            color: Theme.bg1
            border.width: 2
            border.color: Theme.green
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds }    // not through to the one behind

            ColumnLayout {
                id: picker
                anchors { fill: parent; margins: 16 }
                spacing: 10

                readonly property var choices: {
                    if (!root.picking) return []
                    const words = search.text.toLowerCase()
                    const apps = root.entries(root.picking.kind).filter(e => e.name.toLowerCase().includes(words))
                        .map(e => ({ name: e.name, icon: e.icon, entry: e }))
                    if (words !== "") return apps
                    const first = [{ name: "Veonar's default", icon: "", value: undefined }]
                    if (root.picking.magic) first.push({ name: "Nothing", icon: "", value: false })
                    return first.concat(apps)
                }

                function choose(choice) {
                    if (!choice) return
                    const { path, kind, magic } = root.picking
                    let value = choice.value
                    // the terminal is started in several ways: only the program, without options
                    if (choice.entry) value = kind === "terminal" ? choice.entry.command[0] : (magic ? "uwsm app -- " : "") + root.commandOf(choice.entry)
                    Settings.set(path, value)
                    root.picking = null
                }

                Label { text: root.picking?.title ?? ""; font.bold: true; color: Theme.green }
                Field {
                    id: search
                    Layout.fillWidth: true
                    placeholder: "Search"
                    onAccepted: picker.choose(picker.choices[apps.currentIndex])
                    Keys.onDownPressed: apps.incrementCurrentIndex()
                    Keys.onUpPressed: apps.decrementCurrentIndex()
                }
                ListView {
                    id: apps
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: picker.choices
                    onModelChanged: currentIndex = 0

                    delegate: Rectangle {
                        id: app
                        required property var modelData
                        required property int index
                        width: apps.width
                        height: 36
                        radius: Theme.pillRadius
                        color: ListView.isCurrentItem ? Theme.bg3 : appHover.hovered ? Theme.bg2 : "transparent"

                        IconImage {
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 22
                            visible: app.modelData.icon !== ""
                            source: app.modelData.icon !== "" ? Quickshell.iconPath(app.modelData.icon, "application-x-executable") : ""
                        }
                        Label {
                            anchors { left: parent.left; right: parent.right; leftMargin: 40; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            text: app.modelData.name
                            elide: Text.ElideRight
                        }
                        HoverHandler { id: appHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: picker.choose(app.modelData) }
                    }
                }
            }
        }
    }
    onPickingChanged: {
        search.text = ""
        if (picking) search.focusInput()
        else forceActiveFocus()
    }
}
