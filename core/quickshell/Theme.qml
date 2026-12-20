pragma Singleton
import QtQuick

// Veonar's colors (Gruvbox, dark) and sizes. Use them anywhere as Theme.bg0 etc.
//
// These are the defaults. Settings.qml puts the user's values from ~/.config/veonar/shell.json
// on top; nothing else may write here. This file knows nothing about that on purpose: the
// login screen uses it on its own (core/greeter/Theme.qml).
QtObject {
    // --- backgrounds ---
    property color bg0:      "#1d2021"  // hardest — text-on-accent
    property color bg1:      "#282828"  // left/right section bg
    property color bg2:      "#3c3836"  // center section + pill bg
    property color bg3:      "#504945"  // hover/visible ws

    // --- foregrounds ---
    property color fg:       "#d4be98"  // default text
    property color fgDim:    "#928374"  // inactive ws / passive
    property color fgBright: "#ebdbb2"

    // --- accents (which item uses them) ---
    property color green:     "#a9b665"  // launcher, clock, pulseaudio, ws-active
    property color greenBr:   "#b8bb26"  // hover green, vram, brightness
    property color aqua:      "#8ec07c"  // battery
    property color aquaDim:   "#89b482"
    property color blue:      "#83a598"  // cpu
    property color purple:    "#d3869b"  // memory
    property color orange:    "#fe8019"  // temperature, ws-visible
    property color yellow:    "#d8a657"  // backlight
    property color yellowBr:  "#fabd2f"  // warning
    property color red:       "#ea6962"
    property color redBr:     "#fb4934"  // critical
    property color redDark:   "#cc241d"  // logout, blink target
    property color cream:     "#fbf1c7"  // logout text

    // --- geometry ---
    property int   barHeight:     30
    property int   sectionRadius: 10
    property int   pillRadius:    6
    property int   pillHPad:      10
    property int   sectionGap:    4
    property int   fontSize:      12
    property int   iconSize:      16
    property string fontFamily:   "Symbols Nerd Font"

    // --- animation ---
    property int   hoverMs:       300   // fade when the mouse enters or leaves
}
