import QtQuick
import Quickshell

// The wallpaper picture, shared by the desktop (Wallpaper.qml) and the lock screen.
// Uses the first of these that loads:
//   1. ~/.config/veonar/wallpaper                 the user's own: an image, or a link to one
//   2. /usr/share/veonar/wallpapers/default.png   Veonar's default (installer, step system)
// After changing it, reload the shell (Ctrl+Alt+R).
Image {
    id: root

    readonly property var candidates: [
        Quickshell.env("HOME") + "/.config/veonar/wallpaper",
        "/usr/share/veonar/wallpapers/default.png"
    ]
    property int candidate: 0

    source: "file://" + candidates[candidate]
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    onStatusChanged: if (status === Image.Error && candidate < candidates.length - 1) candidate++
}
