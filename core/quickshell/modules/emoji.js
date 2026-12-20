.pragma library
// Emoji list for LauncherOverlay.qml: the launcher's own favorites first, then everything
// else from emoji-list.txt. Without that file only the favorites show.

const bare = c => c.replace(/\uFE0F/g, "")   // same emoji with or without the variation selector

// Lines look like:  😀 grinning face
function merge(favorites, listFile) {
    const official = new Map()
    for (const line of listFile.split("\n")) {
        const m = line.match(/^(\S+) (.+)$/)
        if (m && !line.startsWith("# ")) official.set(bare(m[1]), { char: m[1], name: m[2].trim() })
    }
    const seen = new Set()
    const result = []
    for (const f of favorites) {
        const key = bare(f.char)
        if (seen.has(key)) continue
        seen.add(key)
        const o = official.get(key)
        result.push({ char: f.char, name: f.name, search: (f.name + " " + (o ? o.name : "")).toLowerCase() })
    }
    for (const [key, o] of official)
        if (!seen.has(key)) result.push({ char: o.char, name: o.name, search: o.name.toLowerCase() })
    return result
}

// Every typed word must appear, in any order: "heart red" finds "red heart".
function filter(list, query) {
    const words = query.toLowerCase().split(/\s+/).filter(w => w !== "")
    return words.length === 0 ? list : list.filter(e => words.every(w => e.search.includes(w)))
}
