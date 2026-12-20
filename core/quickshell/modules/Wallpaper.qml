import QtQuick
import Quickshell
import Quickshell.Wayland
import "../widgets"

// The wallpaper: a window behind everything else, one per screen.
PanelWindow {
    id: wallpaper
    required property var modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: -1   // -1 = don't yield to other surfaces' exclusive zones (the bar's reserved 40px)
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}   // click-through: no input goes to this window

    WallpaperImage { anchors.fill: parent }
}
