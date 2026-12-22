pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The user's own shell settings: ~/.config/veonar/shell.json, applied as soon as it's saved.
// Everything is optional; what isn't in the file keeps Veonar's default. All settings, with
// their defaults: shell-example.json.
//
// What is chosen in the settings window (modules/SettingsView.qml) is in a file of its own,
// settings.json. Nobody writes that by hand, and nothing here ever writes shell.json. Where both
// have a value, shell.json wins. Hyprland reads settings.json too: core/hypr/settings.lua.
//
// A wrong value is skipped and a broken file changes nothing; both show a notification.
// Sizes and colors are written into Theme, the rest is read from here.
Singleton {
    id: root

    // names: see modules/BarItem.qml
    readonly property var allItems: ["launcher", "workspaces", "cpu", "memory", "vram", "temperature", "volume",
        "brightness", "updates", "containers", "network", "battery", "clock", "tray", "logout"]
    readonly property var defaultLeft: ["launcher", "workspaces"]
    readonly property var defaultRight: ["cpu", "memory", "vram", "temperature", "volume", "brightness", "updates",
        "containers", "network", "battery", "clock", "tray", "logout"]
    readonly property string defaultClock: "dddd, MMMM dd, yyyy (HH:mm)"

    property var barLeft: defaultLeft
    property var barRight: defaultRight
    property bool barTitle: true
    property string clock: defaultClock

    readonly property var colorNames: ["bg0", "bg1", "bg2", "bg3", "fg", "fgDim", "fgBright", "green", "greenBr", "aqua",
        "aquaDim", "blue", "purple", "orange", "yellow", "yellowBr", "red", "redBr", "redDark", "cream"]
    property var themeDefaults: null   // Theme's own values, kept before the first change

    // ---------------- the files ----------------
    readonly property string folder: Quickshell.env("HOME") + "/.config/veonar"
    property var byHand: ({})      // shell.json
    property var chosen: ({})      // settings.json
    property bool broken: false    // settings.json can't be read: then it isn't written either
    property var desktop: ({})     // what Hyprland uses now, and what the user's hypr.lua decides

    FileView {
        path: root.folder + "/shell.json"
        watchChanges: true
        blockLoading: true    // read it before the bar appears, so nothing jumps at startup
        printErrors: false    // having no file is normal
        onFileChanged: reload()
        onLoaded: {
            const data = root.parse("shell.json", text())
            if (data) { root.byHand = data; root.apply() }
        }
        onLoadFailed: { root.byHand = {}; root.apply() }
    }

    FileView {
        id: chosenFile
        path: root.folder + "/settings.json"
        watchChanges: true
        blockLoading: true
        blockWrites: true       // written when setText returns: a reload never reads an older version
        atomicWrites: false     // the file may be a link into the user's own repository
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const data = root.parse("settings.json", text())
            root.broken = !data
            if (data) { root.chosen = data; root.apply() }
        }
        onLoadFailed: { root.broken = false; root.chosen = {}; root.apply() }
        onSaveFailed: error => root.report("settings.json", ["could not be saved"])
    }

    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/veonar-desktop.json"
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.desktop = JSON.parse(text()) } catch (e) {} }    // half written: it changes again
    }

    Process { running: true; command: ["mkdir", "-p", root.folder] }

    function parse(name, text) {
        let data
        try {
            // lines starting with // are comments
            data = JSON.parse(text.replace(/^\s*\/\/.*$/gm, "") || "{}")
        } catch (e) {
            report(name, ["not valid JSON, nothing changed (" + e.message + ")"])
            return null
        }
        if (isObject(data)) return data
        report(name, ["must be a { … } block, nothing changed"])
        return null
    }

    // ---------------- for the settings window ----------------
    // path: "fontSize" or "bar.height". undefined takes the value out again.
    function pick(data, path) {
        const [group, key] = path.split(".")
        return key === undefined ? data[group] : isObject(data[group]) ? data[group][key] : undefined
    }
    function set(path, value) { setAll({ [path]: value }) }
    function setAll(values) {
        if (broken) return
        const data = JSON.parse(JSON.stringify(chosen))
        for (const path of Object.keys(values)) {
            const [group, key] = path.split(".")
            const inside = key === undefined ? data : isObject(data[group]) ? data[group] : (data[group] = {})
            const name = key ?? group
            if (values[path] === undefined) delete inside[name]
            else inside[name] = values[path]
            if (key !== undefined && Object.keys(inside).length === 0) delete data[group]
        }
        chosen = data
        apply()
        chosenFile.setText(JSON.stringify(data, null, 4) + "\n")
        if (Object.keys(values).some(path => /^(apps|magic|input|colors)\./.test(path))) hyprlandReload.restart()
    }
    // The user's file that decides this setting, or ""
    function decidedBy(path) {
        if (pick(byHand, path) !== undefined) return "shell.json"
        if (path === "wallpaper" && ownWallpaper) return "the file “wallpaper”"
        return desktop.byHand?.[path] ? "hypr.lua" : ""
    }

    // Hyprland only watches its own files. A moment later, for the steps of a held button
    Timer { id: hyprlandReload; interval: 400; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }

    // ---------------- other values ----------------
    // ~/.config/veonar/wallpaper, by hand, wins over the chosen one (widgets/WallpaperImage.qml)
    property bool ownWallpaper: true    // until we know: trying it costs nothing
    property string wallpaper: ""
    function checkWallpaper() { wallpaperProc.running = true }
    Process {
        id: wallpaperProc
        running: true
        command: ["test", "-e", root.folder + "/wallpaper"]
        onExited: code => root.ownWallpaper = code === 0
    }

    // In a shell: the user's terminal, with a class for the window rules (core/hypr/terminal.lua)
    readonly property string floatTerminal: desktop.terminal?.float ?? "kitty --class kitty-float "
    readonly property string upgradeTerminal: desktop.terminal?.upgrade ?? "kitty --class kitty-system-upgrade veonar-upgrade"

    function isObject(v) { return typeof v === "object" && v !== null && !Array.isArray(v) }

    function apply() {
        const problems = []
        const data = Object.assign({}, chosen, byHand)
        for (const name of ["bar", "colors"])
            if (isObject(chosen[name]) && (byHand[name] === undefined || isObject(byHand[name])))
                data[name] = Object.assign({}, chosen[name], byHand[name])

        function section(name) {
            const v = data[name]
            if (v === undefined) return {}
            if (isObject(v)) return v
            problems.push(name + " must be a { … } block")
            return {}
        }
        function unknown(where, from, known) {
            for (const key of Object.keys(from))
                if (!known.includes(key)) problems.push("unknown setting: " + where + key)
        }
        function number(name, v, fallback, min, max) {
            if (v === undefined) return fallback
            if (typeof v === "number" && v >= min && v <= max) return Math.round(v)
            problems.push(name + " must be a number from " + min + " to " + max)
            return fallback
        }
        function names(name, v, fallback) {
            if (v === undefined) return fallback
            if (!Array.isArray(v)) {
                problems.push(name + " must be a [ … ] list")
                return fallback
            }
            for (const n of v)
                if (!allItems.includes(n)) problems.push(name + ": there is no \"" + n + "\"")
            return v.filter(n => allItems.includes(n))
        }

        if (themeDefaults === null) {
            const kept = {}
            for (const key of colorNames.concat(["barHeight", "fontSize", "iconSize"])) kept[key] = Theme[key]
            themeDefaults = kept
        }

        const bar = section("bar")
        const colors = section("colors")
        unknown("", byHand, ["bar", "fontSize", "iconSize", "clock", "colors"])
        unknown("bar.", bar, ["height", "left", "right", "title"])
        unknown("colors.", colors, colorNames)

        // Only replaced if different: a new list restarts every pill, and the update check with it.
        const left = names("bar.left", bar.left, defaultLeft)
        const right = names("bar.right", bar.right, defaultRight)
        if (JSON.stringify(left) !== JSON.stringify(barLeft)) barLeft = left
        if (JSON.stringify(right) !== JSON.stringify(barRight)) barRight = right

        if (bar.title !== undefined && typeof bar.title !== "boolean") problems.push("bar.title must be true or false")
        barTitle = typeof bar.title === "boolean" ? bar.title : true
        if (data.clock !== undefined && typeof data.clock !== "string") problems.push("clock must be a text in quotes")
        clock = typeof data.clock === "string" ? data.clock : defaultClock

        Theme.barHeight = number("bar.height", bar.height, themeDefaults.barHeight, 24, 60)
        Theme.fontSize = number("fontSize", data.fontSize, themeDefaults.fontSize, 8, 24)
        Theme.iconSize = number("iconSize", data.iconSize, themeDefaults.iconSize, 8, 32)

        for (const name of colorNames) {
            const v = colors[name]
            const valid = typeof v === "string" && /^#[0-9a-f]{6}$/i.test(v)
            if (v !== undefined && !valid) problems.push("colors." + name + " must look like \"#a9b665\"")
            Theme[name] = valid ? v : themeDefaults[name]
        }

        wallpaper = typeof chosen.wallpaper === "string" ? chosen.wallpaper : ""

        // Both files are read again and again: say the same thing once
        if (problems.length > 0 && problems.join() !== lastProblems) report("shell.json", problems)
        lastProblems = problems.join()
    }
    property string lastProblems: ""

    function report(name, problems) {
        for (const p of problems) console.warn(name + ":", p)
        Quickshell.execDetached(["notify-send", "--app-name=Veonar", "Problem in " + name, problems.join("\n")])
    }
}
