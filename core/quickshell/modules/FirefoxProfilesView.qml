import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import "../"
import "firefox-settings.js" as Catalog

// What's inside the profile manager window (FirefoxProfiles.qml). All work is done by
// bin/veonar-firefox; this only shows its JSON (`list --json`, `show`) and runs its commands.
Rectangle {
    id: root
    color: Theme.bg1
    focus: true

    signal closeRequested()

    property string program: "veonar-firefox"
    property var profiles: []          // list --json
    property string selected: ""
    property var profile: null         // show ID
    property var desc: null            // its description, with edits that are being written
    property bool unsaved: false       // desc has edits that aren't in the file yet
    property string message: ""
    property bool failed: false
    property string dialog: ""         // "", "create", "import", "wipe"
    property var dialogData: ({})

    readonly property bool busy: queue.length > 0 || runner.running
    readonly property string busyText: runner.running ? runner.job?.label ?? "" : ""
    readonly property var currentDefault: profiles.find(p => p.default) ?? null

    Component.onCompleted: refresh()

    Keys.onEscapePressed: {
        if (dialog !== "") dialog = ""
        else closeRequested()
    }

    // ---- running veonar-firefox, one command after the other --------------------
    property var queue: []

    // job: { args: [..] or a function that returns them, input, label, done(ok, output) }
    function run(job) {
        queue = queue.concat([job])
        next()
    }

    function next() {
        if (runner.running || queue.length === 0) return
        const job = queue[0]
        queue = queue.slice(1)
        const args = typeof job.args === "function" ? job.args() : job.args
        if (!args) { next(); return }
        runner.job = job
        runner.input = typeof job.input === "function" ? job.input() : job.input ?? ""
        runner.code = -1
        runner.waiting = 3
        runner.command = [program].concat(args)
        runner.stdinEnabled = true
        runner.running = true
    }

    Process {
        id: runner
        property var job: null
        property string input: ""
        property int code: -1
        property int waiting: 0     // exit, stdout and stderr, in any order

        function part() {
            if (--waiting > 0) return
            const job = runner.job
            runner.job = null
            const ok = code === 0
            if (!ok) root.say(errors.text.trim().replace(/^error: /gm, "") || "veonar-firefox failed", true)
            if (job?.done) job.done(ok, output.text)
            Qt.callLater(root.next)
        }

        onStarted: {
            if (input !== "") write(input)
            stdinEnabled = false    // end of input: questions get no answer instead of waiting
        }
        onExited: (exitCode) => { code = exitCode; part() }
        stdout: StdioCollector { id: output; onStreamFinished: runner.part() }
        stderr: StdioCollector { id: errors; onStreamFinished: runner.part() }
    }

    // ---- state -------------------------------------------------------------------
    function say(text, isError) {
        message = text
        failed = isError === true
    }

    property string lastList: ""
    function refresh() {
        run({ args: ["list", "--json"], done: (ok, out) => {
            if (!ok) return
            if (out !== lastList) {
                lastList = out
                profiles = JSON.parse(out)
            }
            if (!profiles.some(p => p.id === selected))
                selected = (currentDefault ?? profiles[0])?.id ?? ""
            load()
        } })
    }

    property string lastShown: ""
    function load() {
        const id = selected
        if (id === "") { profile = null; desc = null; lastShown = ""; return }
        run({ args: () => unsaved ? null : ["show", id], done: (ok, out) => {
            if (id !== selected || unsaved) return
            if (!ok) { profile = null; desc = null; lastShown = ""; return }
            if (out === lastShown) return     // nothing new: leave the page alone
            lastShown = out
            profile = JSON.parse(out)
            desc = profile.description
        } })
    }

    function select(id) {
        if (id === selected) return
        if (unsaved) {      // first write the edits of the profile that is shown
            run({ args: () => { select(id); return null } })
            return
        }
        selected = id
        profile = null
        desc = null
        lastShown = ""
        page.contentY = 0
        say("")
        load()
    }

    // Firefox is opened and closed, and files edited, outside this window.
    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: if (!root.busy && !root.unsaved) root.refresh()
    }

    function edit(change) {
        if (!desc || !profile) return
        const copy = JSON.parse(JSON.stringify(desc))
        change(copy)
        desc = copy
        if (unsaved) return         // the waiting write takes this edit along
        unsaved = true
        const id = selected
        run({
            args: () => { unsaved = false; return ["write", id, profile.hash] },
            input: () => JSON.stringify(desc),
            done: (ok, out) => {
                if (ok && profile?.id === id) profile = Object.assign({}, profile, { hash: out.trim() })
                if (!ok) lastShown = ""      // back to what's in the file
                if (!unsaved) refresh()
            }
        })
    }

    function setPref(pref, value, always) {
        edit(d => {
            delete d.settings[pref]
            delete d.enforced[pref]
            if (value !== undefined) d[always ? "enforced" : "settings"][pref] = value
        })
    }

    // A command on the selected profile, then a fresh look at everything.
    function act(args, label, success) {
        say("")
        run({ args: args, label: label, done: (ok, out) => {
            if (ok) say(success ?? out.trim())
            refresh()
        } })
    }

    function launch(id) {
        Quickshell.execDetached([program, "open", id])
        say("")
    }

    function makeDefault() {
        const old = currentDefault
        if (old && old.used) {
            dialogData = { title: "Make “" + desc.name + "” the default?",
                text: "“Firefox” in the launcher then opens it, with the logins and history it has now.\n\n"
                    + "The old default, “" + old.name + "”, is deleted for good: its logins, history, bookmarks, cookies and add-ons.",
                word: old.id, button: "Delete " + old.id + " and switch", fileOption: true,
                args: ["default", selected, "--yes"], label: "Switching the default…" }
            dialog = "wipe"
        } else {
            act(["default", selected], "Switching the default…", "“Firefox” in the launcher now opens “" + desc.name + "”.")
        }
    }

    function removeProfile() {
        dialogData = { title: "Remove “" + (desc?.name ?? selected) + "”?",
            text: "This deletes its logins, history, bookmarks, cookies and add-ons for good."
                + (profile?.default ? "\n\nIt is the default: “Firefox” in the launcher then starts with a fresh profile." : ""),
            word: selected, button: "Delete " + selected, fileOption: true,
            args: ["remove", selected, "--yes"], label: "Removing…" }
        dialog = "wipe"
    }

    // What is left of a profile that was removed before, or never created
    function removeFile() {
        dialogData = { title: "Delete the settings of “" + (desc?.name ?? selected) + "”?",
            text: "There is no Firefox data for this profile, only its settings file. Without it, the profile is gone from this list."
                + (profile?.link ? "\n\nThe file is a link: only the link is deleted, not the file it points to." : ""),
            word: "", button: "Delete settings", fileOption: false,
            args: ["remove", selected, "--yes", "--file"], label: "Removing…" }
        dialog = "wipe"
    }

    function slug(name) {
        return name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+/, "").slice(0, 31).replace(/-+$/, "")
    }
    function idProblem(id) {
        if (!/^[a-z0-9][a-z0-9-]{0,30}$/.test(id)) return "Use small letters, digits and -"
        if (profiles.some(p => p.id === id)) return "There is a profile with this ID already"
        return ""
    }

    // The "New profile" dialog, filled in with a copy of the selected one.
    function clone() {
        let name = desc.name + " copy"
        for (let n = 2; idProblem(slug(name)) !== "" && n < 100; n++) name = desc.name.slice(0, 20) + " copy " + n
        say("")
        dialogData = { name: name, from: "clone" }
        dialog = "create"
    }

    function create(id, name, from) {
        dialog = ""
        act(from === "clone" ? ["clone", selected, id, "--name", name]
                : ["create", id, "--name", name].concat(from ? ["--from", from] : []), "Creating, add-ons are being downloaded…",
            "“" + name + "” is ready.")
        selectWhenThere(id)
    }
    function selectWhenThere(id) {
        // after the refresh that `act` queues, also when only an add-on failed
        run({ args: () => null })
        pendingSelect = id
    }
    property string pendingSelect: ""
    onProfilesChanged: if (pendingSelect !== "" && profiles.some(p => p.id === pendingSelect)) {
        const id = pendingSelect
        pendingSelect = ""
        select(id)
    }

    function previewImport(path) {
        say("")
        run({ args: ["import", path, "--json"], label: "Reading the file…", done: (ok, out) => {
            if (!ok) return
            dialogData = JSON.parse(out)
            dialog = "import"
        } })
    }

    function pathOf(url) { return decodeURIComponent(url.toString().replace(/^file:\/\//, "")) }

    FileDialog {
        id: importPicker
        title: "Import a Firefox profile"
        fileMode: FileDialog.OpenFile
        nameFilters: ["Profile files (*.json)", "All files (*)"]
        onAccepted: root.previewImport(root.pathOf(selectedFile))
    }
    FileDialog {
        id: exportPicker
        title: "Export this profile"
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: ["Profile files (*.json)"]
        // --yes: the dialog has asked about replacing a file
        onAccepted: root.act(["export", root.selected, root.pathOf(selectedFile), "--yes"], "Exporting…")
    }

    // ---- building blocks -----------------------------------------------------------
    component Label: Text {
        color: Theme.fg
        textFormat: Text.PlainText
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize + 1
    }

    component Button: Rectangle {
        id: button
        property string text
        property color accent: Theme.fg
        property bool filled: false
        signal clicked()
        implicitWidth: buttonText.implicitWidth + 24
        implicitHeight: 30
        radius: Theme.pillRadius
        activeFocusOnTab: true
        opacity: enabled ? 1 : 0.4
        color: filled ? (hover.hovered ? Qt.lighter(accent, 1.1) : accent) : (hover.hovered ? Theme.bg3 : Theme.bg2)
        border.width: activeFocus ? 2 : 0
        border.color: Theme.fgBright
        Keys.onPressed: (event) => {
            if (![Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) return
            event.accepted = true
            button.clicked()
        }

        Label {
            id: buttonText
            anchors.centerIn: parent
            text: button.text
            color: button.filled ? Theme.bg0 : button.accent
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: button.clicked() }
    }

    component Toggle: Rectangle {
        id: toggle
        property bool on: false
        signal toggled()
        implicitWidth: 42
        implicitHeight: 22
        radius: 11
        activeFocusOnTab: true
        color: on ? Theme.green : Theme.bg3
        border.width: activeFocus ? 2 : 0
        border.color: Theme.fgBright
        Keys.onSpacePressed: toggled()

        Rectangle {
            width: 16
            height: 16
            radius: 8
            y: 3
            x: toggle.on ? 23 : 3
            color: toggle.on ? Theme.bg0 : Theme.fg
            Behavior on x { NumberAnimation { duration: 120 } }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: toggle.toggled() }
    }

    // A row of values, one of them chosen
    component Choice: Row {
        id: choice
        property var choices: []
        property var value
        signal chosen(var value)
        spacing: 4

        Repeater {
            model: choice.choices

            Rectangle {
                id: option
                required property var modelData
                readonly property bool active: modelData[0] === choice.value
                implicitWidth: optionText.implicitWidth + 18
                implicitHeight: 26
                radius: Theme.pillRadius
                activeFocusOnTab: true
                color: active ? Theme.green : optionHover.hovered ? Theme.bg3 : Theme.bg2
                border.width: activeFocus ? 2 : 0
                border.color: Theme.fgBright
                Keys.onSpacePressed: choice.chosen(modelData[0])

                Label {
                    id: optionText
                    anchors.centerIn: parent
                    text: option.modelData[1]
                    color: option.active ? Theme.bg0 : Theme.fg
                    font.pixelSize: Theme.fontSize
                }
                HoverHandler { id: optionHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: choice.chosen(option.modelData[0]) }
            }
        }
    }

    component Field: Rectangle {
        id: field
        property alias text: input.text
        property string placeholder
        signal accepted()
        function focusInput() { input.forceActiveFocus() }
        implicitHeight: 34
        radius: Theme.pillRadius
        color: Theme.bg2
        border.width: 1
        border.color: input.activeFocus ? Theme.green : Theme.bg3

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: Theme.fg
            selectionColor: Theme.green
            selectedTextColor: Theme.bg0
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize + 1
            activeFocusOnTab: true
            onAccepted: field.accepted()
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            x: 10
            visible: input.text === ""
            text: field.placeholder
            color: Theme.fgDim
        }
    }

    component Section: ColumnLayout {
        property string title
        property string note
        Layout.fillWidth: true
        spacing: 8

        Label {
            text: parent.title
            color: Theme.green
            font.pixelSize: Theme.fontSize + 3
            font.bold: true
        }
        Label {
            Layout.fillWidth: true
            visible: text !== ""
            text: parent.note
            color: Theme.fgDim
            font.pixelSize: Theme.fontSize
            wrapMode: Text.Wrap
        }
    }

    // One line with a text and something to do with it
    component Line: RowLayout {
        id: lineItem
        property string text
        property string sub
        property string action: "Remove"
        signal acted()
        Layout.fillWidth: true
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Label { Layout.fillWidth: true; text: lineItem.text; elide: Text.ElideRight }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: lineItem.sub
                color: Theme.fgDim
                font.pixelSize: Theme.fontSize
                elide: Text.ElideRight
            }
        }
        Button { visible: lineItem.action !== ""; text: lineItem.action; onClicked: lineItem.acted() }
    }

    component SettingRow: RowLayout {
        id: row
        required property var modelData
        readonly property string pref: modelData.pref
        readonly property bool always: root.desc?.enforced[pref] !== undefined
        readonly property bool inFile: always || root.desc?.settings[pref] !== undefined
        readonly property var value: root.desc?.enforced[pref] ?? root.desc?.settings[pref] ?? modelData.normal
        Layout.fillWidth: true
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label { Layout.fillWidth: true; text: row.modelData.title; elide: Text.ElideRight }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: {
                    const known = row.modelData.choices?.some(c => c[0] === row.value) ?? typeof row.value === "boolean"
                    return known ? row.modelData.text ?? "" : "Own value: " + row.value
                }
                color: Theme.fgDim
                font.pixelSize: Theme.fontSize
                wrapMode: Text.Wrap
            }
        }

        Choice {
            visible: row.modelData.choices !== undefined
            choices: row.modelData.choices ?? []
            value: row.value
            onChosen: (value) => root.setPref(row.pref, value, row.always)
        }
        Toggle {
            visible: row.modelData.choices === undefined
            on: (row.value === true) !== (row.modelData.invert === true)
            onToggled: root.setPref(row.pref, row.value !== true, row.always)
        }

        // Set at every start, whatever was changed in Firefox
        Rectangle {
            id: lock
            implicitWidth: 56
            implicitHeight: 24
            radius: Theme.pillRadius
            activeFocusOnTab: true
            color: row.always ? Theme.orange : lockHover.hovered ? Theme.bg3 : "transparent"
            border.width: activeFocus ? 2 : 1
            border.color: activeFocus ? Theme.fgBright : row.always ? Theme.orange : Theme.bg3
            Keys.onSpacePressed: root.setPref(row.pref, row.value, !row.always)
            Label {
                anchors.centerIn: parent
                text: "Always"
                font.pixelSize: Theme.fontSize - 1
                color: row.always ? Theme.bg0 : Theme.fgDim
            }
            HoverHandler { id: lockHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.setPref(row.pref, row.value, !row.always) }
        }

        // Out of the file again
        Label {
            Layout.preferredWidth: 46
            text: "Reset"
            color: resetHover.hovered ? Theme.red : Theme.fgDim
            opacity: row.inFile ? 1 : 0
            enabled: row.inFile
            HoverHandler { id: resetHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.setPref(row.pref, undefined, false) }
        }
    }

    // ---- window --------------------------------------------------------------------
    RowLayout {
        anchors.fill: parent
        spacing: 0
        enabled: root.dialog === ""

        // profiles
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 230
            color: Theme.bg0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.profiles

                    delegate: Rectangle {
                        id: entry
                        required property var modelData
                        readonly property bool current: modelData.id === root.selected
                        width: list.width
                        height: 48
                        radius: 8
                        activeFocusOnTab: true
                        color: current ? Theme.bg3 : entryHover.hovered ? Theme.bg2 : "transparent"
                        border.width: activeFocus ? 2 : 0
                        border.color: Theme.green
                        Keys.onSpacePressed: root.select(modelData.id)
                        Keys.onReturnPressed: root.select(modelData.id)

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 12
                            width: parent.width - 24
                            spacing: 2
                            Label { width: parent.width; text: entry.modelData.name; elide: Text.ElideRight; font.bold: entry.current }
                            Label {
                                width: parent.width
                                elide: Text.ElideRight
                                font.pixelSize: Theme.fontSize - 1
                                color: entry.modelData.problem ? Theme.red : entry.modelData.default ? Theme.green : Theme.fgDim
                                text: entry.modelData.problem ? "Problem with its file"
                                    : [entry.modelData.default ? "Default" : "", entry.modelData.open ? "Open" : "",
                                       entry.modelData.created ? "" : "Not created yet"].filter(t => t).join(" · ") || entry.modelData.id
                            }
                        }
                        HoverHandler { id: entryHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.select(entry.modelData.id) }
                    }
                }

                Button {
                    Layout.fillWidth: true
                    text: "New profile"
                    accent: Theme.green
                    filled: true
                    onClicked: { root.say(""); root.dialogData = {}; root.dialog = "create" }
                }
                Button { Layout.fillWidth: true; text: "Import…"; onClicked: importPicker.open() }
            }
        }

        // the selected one
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                visible: root.desc !== null
                spacing: 8

                Field {
                    id: nameField
                    Layout.fillWidth: true
                    placeholder: "Name"
                    readonly property string saved: root.desc?.name ?? ""
                    onSavedChanged: text = saved
                    onAccepted: {
                        const name = text.trim()
                        if (name === "") text = saved
                        else if (name !== saved) root.edit(d => d.name = name)
                    }
                }
                Button { visible: nameField.text.trim() !== nameField.saved; text: "Rename"; accent: Theme.green; onClicked: nameField.accepted() }
                Button {
                    visible: root.profile?.created ?? false
                    text: "Open"
                    accent: Theme.green
                    filled: true
                    onClicked: root.launch(root.selected)
                }
                Button {
                    visible: !(root.profile?.created ?? true)
                    enabled: !root.busy
                    text: "Create"
                    accent: Theme.green
                    filled: true
                    onClicked: root.act(["create", root.selected], "Creating, add-ons are being downloaded…", "“" + root.desc.name + "” is ready.")
                }
                Button {
                    visible: (root.profile?.created ?? false) && !root.profile.default
                    enabled: !root.busy
                    text: "Make default"
                    onClicked: root.makeDefault()
                }
                Button { text: "Clone…"; onClicked: root.clone() }
                Button {
                    text: "Export…"
                    onClicked: {
                        exportPicker.currentFolder = "file://" + Quickshell.env("HOME")
                        exportPicker.selectedFile = "file://" + Quickshell.env("HOME") + "/" + root.selected + ".json"
                        exportPicker.open()
                    }
                }
                Button {
                    text: "Remove"
                    accent: Theme.red
                    onClicked: root.profile.created ? root.removeProfile() : root.removeFile()
                }
            }

            // a file that can't be read, so there is nothing else to show
            Button {
                readonly property var entry: root.profiles.find(p => p.id === root.selected)
                visible: root.desc === null && (entry?.problem ?? "") !== "" && !entry.created
                text: "Delete its file"
                accent: Theme.red
                onClicked: root.removeFile()
            }

            // edits that Firefox doesn't have yet
            Rectangle {
                Layout.fillWidth: true
                visible: root.profile?.notApplied ?? false
                implicitHeight: 44
                radius: 8
                color: Theme.bg2
                border.width: 1
                border.color: Theme.yellow

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    Label {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.profile?.open ? "Close this Firefox to bring your changes in." : "Your changes are saved, but not in Firefox yet."
                    }
                    Button {
                        enabled: !(root.profile?.open ?? true) && !root.busy
                        text: "Apply"
                        accent: Theme.yellow
                        filled: true
                        onClicked: root.act(["apply", root.selected], "Applying, add-ons may be downloaded…", "Applied. Firefox uses it from the next start.")
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.busyText || root.message
                color: root.busyText ? Theme.yellow : root.failed ? Theme.red : Theme.green
                wrapMode: Text.Wrap
                maximumLineCount: 8
                elide: Text.ElideRight
            }

            Label {
                Layout.fillWidth: true
                visible: root.desc === null && root.profiles.length === 0 && !root.busy
                text: "No profiles yet. “Firefox” in the launcher makes the default one at its first start, or make one here."
                color: Theme.fgDim
                wrapMode: Text.Wrap
            }

            Flickable {
                id: page
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                visible: root.desc !== null
                contentWidth: width
                contentHeight: content.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: content
                    width: page.width - 8
                    spacing: 22

                    Section {
                        visible: (root.profile?.changes.length ?? 0) > 0
                        title: "Changed in Firefox"
                        note: "Not in the file. Save what a fresh or exported profile should have too; the rest stays in Firefox as it is."

                        Repeater {
                            model: root.profile?.changes ?? []

                            Line {
                                required property var modelData
                                text: modelData.text
                                sub: modelData.title
                                action: ["default", "addon-gone"].includes(modelData.kind) ? "Remove from file" : "Save"
                                onActed: root.act(["save", root.selected, modelData.id], "", "Saved.")
                            }
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        text: "“Always” sets a value again at every start. Without it, you can change it in Firefox and your change stays."
                        color: Theme.fgDim
                        font.pixelSize: Theme.fontSize
                        wrapMode: Text.Wrap
                    }

                    Section {
                        title: "Look"

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Label { Layout.fillWidth: true; text: "Colors" }
                                Label {
                                    Layout.fillWidth: true
                                    text: "For Firefox's own window and pages, not for websites"
                                    color: Theme.fgDim
                                    font.pixelSize: Theme.fontSize
                                    wrapMode: Text.Wrap
                                }
                            }
                            Choice {
                                choices: [["veonar", "Veonar dark"], ["firefox", "Firefox dark"]]
                                value: root.desc?.look ?? "firefox"
                                onChosen: value => root.edit(d => d.look = value)
                            }
                        }
                    }

                    Repeater {
                        model: Catalog.groups

                        Section {
                            id: group
                            required property var modelData
                            title: modelData.name
                            Repeater { model: group.modelData.settings; SettingRow {} }
                        }
                    }

                    Section {
                        title: "Add-ons"
                        note: "Installed from addons.mozilla.org when you apply. Veonar's policy brings uBlock Origin into every profile."

                        Repeater {
                            model: root.desc?.addons ?? []

                            Line {
                                required property string modelData
                                text: Catalog.addonNames[modelData] ?? modelData
                                sub: Catalog.addonNames[modelData] ? modelData : ""
                                onActed: root.edit(d => d.addons = d.addons.filter(a => a !== modelData))
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Field {
                                id: addonField
                                Layout.fillWidth: true
                                placeholder: "Add-on ID, such as addon@darkreader.org (about:support lists them)"
                                onAccepted: {
                                    const id = text.trim()
                                    if (!/^[A-Za-z0-9_@{][A-Za-z0-9._@{}+-]{0,127}$/.test(id)) { root.say("That is not an add-on ID.", true); return }
                                    if (!root.desc.addons.includes(id)) root.edit(d => d.addons.push(id))
                                    text = ""
                                }
                            }
                            Button { text: "Add"; enabled: addonField.text.trim() !== ""; onClicked: addonField.accepted() }
                        }
                    }

                    Section {
                        visible: root.desc?.toolbar !== undefined || root.desc?.containers !== undefined
                        title: "From Firefox"
                        note: "Arrange these in Firefox, then save them under “Changed in Firefox”."

                        Line {
                            visible: root.desc?.toolbar !== undefined
                            text: "Toolbar layout"
                            sub: "Taken out of the file, Firefox keeps the one it has"
                            onActed: root.edit(d => delete d.toolbar)
                        }
                        Line {
                            visible: root.desc?.containers !== undefined
                            text: "Containers: " + ((root.desc?.containers ?? []).map(c => c.name).join(", ") || "none")
                            sub: "Only used for a new profile"
                            onActed: root.edit(d => delete d.containers)
                        }
                    }

                    Section {
                        id: others
                        readonly property var rows: root.otherSettings(root.desc)
                        visible: rows.length > 0
                        title: "Other settings"
                        note: "Names from about:config."

                        Repeater {
                            model: others.rows

                            Line {
                                required property var modelData
                                text: modelData.pref
                                sub: JSON.stringify(modelData.value) + (modelData.always ? " · always" : "")
                                onActed: root.setPref(modelData.pref, undefined, false)
                            }
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        text: root.profile ? "File: " + root.profile.file : ""
                        color: Theme.fgDim
                        font.pixelSize: Theme.fontSize
                        elide: Text.ElideMiddle
                    }
                }
            }
            Item { Layout.fillHeight: true; visible: !page.visible }
        }
    }

    function otherSettings(d) {
        if (!d) return []
        const rows = []
        for (const [part, always] of [[d.settings, false], [d.enforced, true]])
            for (const pref of Object.keys(part))
                if (!Catalog.known[pref] && !Catalog.quiet.includes(pref))
                    rows.push({ pref: pref, value: part[pref], always: always })
        return rows
    }

    // ---- dialogs -------------------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        visible: root.dialog !== ""
        color: Qt.alpha(Theme.bg0, 0.8)
        TapHandler {}                 // nothing behind it
        HoverHandler {}

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(560, parent.width - 40)
            height: Math.min(dialogLoader.implicitHeight + 40, parent.height - 40)
            radius: Theme.sectionRadius
            color: Theme.bg1
            border.width: 2
            border.color: root.dialog === "wipe" ? Theme.red : Theme.green

            Loader {
                id: dialogLoader
                anchors.fill: parent
                anchors.margins: 20
                sourceComponent: ({ create: createDialog, import: importDialog, wipe: wipeDialog })[root.dialog] ?? null
            }
        }
    }

    component DialogTitle: Label {
        Layout.fillWidth: true
        color: Theme.fgBright
        font.pixelSize: Theme.fontSize + 5
        font.bold: true
        wrapMode: Text.Wrap
    }

    Component {
        id: wipeDialog

        ColumnLayout {
            spacing: 14
            DialogTitle { text: root.dialogData.title }
            Label { Layout.fillWidth: true; text: root.dialogData.text; wrapMode: Text.Wrap }
            RowLayout {
                Layout.fillWidth: true
                visible: root.dialogData.fileOption
                spacing: 12
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Label { Layout.fillWidth: true; text: "Delete its settings file too" }
                    Label {
                        Layout.fillWidth: true
                        text: "Off: the profile stays in the list, to create a fresh one from its settings"
                        color: Theme.fgDim
                        font.pixelSize: Theme.fontSize
                        wrapMode: Text.Wrap
                    }
                }
                Toggle { id: fileToggle; objectName: "fileToggle"; onToggled: on = !on }
            }
            Label { Layout.fillWidth: true; visible: word.visible; text: "Type " + root.dialogData.word + " to confirm:"; color: Theme.fgDim }
            Field {
                id: word
                objectName: "word"
                visible: root.dialogData.word !== ""
                Layout.fillWidth: true
                Component.onCompleted: focusInput()
                onAccepted: if (wipeButton.enabled) wipeButton.clicked()
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8
                Button { text: "Cancel"; onClicked: root.dialog = "" }
                Button {
                    id: wipeButton
                    enabled: word.text === root.dialogData.word
                    text: root.dialogData.button
                    accent: Theme.red
                    filled: true
                    onClicked: {
                        const data = root.dialogData, withFile = fileToggle.on
                        root.dialog = ""
                        root.act(data.args.concat(withFile ? ["--file"] : []), data.label)
                    }
                }
            }
        }
    }

    Component {
        id: createDialog

        ColumnLayout {
            id: form
            spacing: 14
            property string from: root.dialogData.from ?? "default"
            readonly property bool copy: from === "clone"
            readonly property int notSaved: root.profile?.changes.length ?? 0
            readonly property string newId: root.slug(newName.text)
            readonly property string problem: newName.text.trim() === "" ? "" : root.idProblem(newId)

            DialogTitle { text: root.dialogData.from ? "Clone “" + root.desc?.name + "”" : "New profile" }
            Field {
                id: newName
                Layout.fillWidth: true
                placeholder: "Name, such as Work"
                text: root.dialogData.name ?? ""
                Component.onCompleted: focusInput()
                onAccepted: if (createButton.enabled) createButton.clicked()
            }
            Label {
                Layout.fillWidth: true
                text: form.problem || (form.newId ? "ID: " + form.newId : "It gets its own logins, history, add-ons and launcher entry.")
                color: form.problem ? Theme.red : Theme.fgDim
                wrapMode: Text.Wrap
            }
            Label { text: "Start with"; color: Theme.fgDim }
            Choice {
                choices: [["default", "Veonar's defaults"], ["", "Plain Firefox"]].concat(
                    root.profile && root.desc ? [["clone", "A copy of " + (root.desc.name.length > 18 ? root.selected : root.desc.name)]] : [])
                value: form.from
                onChosen: (value) => form.from = value
            }
            Label {
                Layout.fillWidth: true
                visible: form.copy
                text: "Copies its settings, add-ons, toolbar, containers and pinned tabs, not its logins or history."
                    + (form.notSaved > 0 ? "\n\nThe " + (form.notSaved === 1 ? "change" : form.notSaved + " changes")
                        + " under “Changed in Firefox” " + (form.notSaved === 1 ? "is" : "are") + " copied too." : "")
                color: Theme.fgDim
                wrapMode: Text.Wrap
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8
                Button { text: "Cancel"; onClicked: root.dialog = "" }
                Button {
                    id: createButton
                    enabled: form.newId !== "" && form.problem === ""
                    text: "Create"
                    accent: Theme.green
                    filled: true
                    onClicked: root.create(form.newId, newName.text.trim(), form.from)
                }
            }
        }
    }

    Component {
        id: importDialog

        ColumnLayout {
            id: importForm
            spacing: 12
            readonly property var d: root.dialogData.description
            readonly property string problem: root.idProblem(importId.text)
            readonly property var lines: {
                const out = []
                const line = (pref, value, always) => {
                    const s = Catalog.known[pref]
                    if (Catalog.quiet.includes(pref)) return
                    const label = s?.choices?.find(c => c[0] === value)?.[1]
                        ?? (s && typeof value === "boolean" ? ((value !== (s.invert === true)) ? "on" : "off") : JSON.stringify(value))
                    out.push({ text: (s ? s.title : pref) + ": " + label + (always ? " (always)" : ""), other: !s })
                }
                for (const [k, v] of Object.entries(d.settings)) line(k, v, false)
                for (const [k, v] of Object.entries(d.enforced)) line(k, v, true)
                for (const a of d.addons) out.push({ text: "Add-on: " + (Catalog.addonNames[a] ?? a), other: !Catalog.addonNames[a] })
                if (d.toolbar) out.push({ text: "Its toolbar layout", other: false })
                if (d.containers?.length) out.push({ text: "Containers: " + d.containers.map(c => c.name).join(", "), other: false })
                return out.sort((a, b) => b.other - a.other)
            }

            DialogTitle { text: "Import “" + importForm.d.name + "”" }
            Label {
                Layout.fillWidth: true
                text: "It becomes a new profile with what is listed here. "
                    + (importForm.lines.some(l => l.other) ? "The orange ones are not known to Veonar and can weaken Firefox: only import files from people you trust." : "")
                wrapMode: Text.Wrap
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: Math.min(280, contentHeight)
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: importForm.lines
                delegate: Label {
                    required property var modelData
                    width: ListView.view.width
                    text: modelData.text
                    color: modelData.other ? Theme.orange : Theme.fg
                    wrapMode: Text.WrapAnywhere
                }
            }
            Label { text: "ID for the new profile"; color: Theme.fgDim }
            Field { id: importId; Layout.fillWidth: true; text: root.dialogData.id }
            Label { visible: text !== ""; text: importForm.problem; color: Theme.red }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8
                Button { text: "Cancel"; onClicked: root.dialog = "" }
                Button {
                    enabled: importForm.problem === ""
                    text: "Import"
                    accent: Theme.green
                    filled: true
                    onClicked: {
                        const id = importId.text, name = importForm.d.name
                        root.dialog = ""
                        root.act(["import", root.dialogData.file, "--as", id, "--yes"], "Importing, add-ons are being downloaded…", "“" + name + "” is ready.")
                        root.selectWhenThere(id)
                    }
                }
            }
        }
    }
}
