pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The user's own shell settings: ~/.config/veonar/shell.json, applied as soon as it's saved.
// Everything is optional; what isn't in the file keeps Veonar's default. All settings, with
// their defaults: shell-example.json.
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

    FileView {
        path: Quickshell.env("HOME") + "/.config/veonar/shell.json"
        watchChanges: true
        blockLoading: true    // read it before the bar appears, so nothing jumps at startup
        printErrors: false    // having no file is normal
        onFileChanged: reload()
        onLoaded: root.load(text())
        onLoadFailed: root.apply({})
    }

    function load(text) {
        let data
        try {
            // lines starting with // are comments
            data = JSON.parse(text.replace(/^\s*\/\/.*$/gm, "") || "{}")
        } catch (e) {
            report(["not valid JSON, nothing changed (" + e.message + ")"])
            return
        }
        if (!isObject(data)) {
            report(["must be a { … } block, nothing changed"])
            return
        }
        apply(data)
    }

    function isObject(v) { return typeof v === "object" && v !== null && !Array.isArray(v) }

    function apply(data) {
        const problems = []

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
        unknown("", data, ["bar", "fontSize", "iconSize", "clock", "colors"])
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

        if (problems.length > 0) report(problems)
    }

    function report(problems) {
        for (const p of problems) console.warn("shell.json:", p)
        Quickshell.execDetached(["notify-send", "--app-name=Veonar", "Problem in shell.json", problems.join("\n")])
    }
}
