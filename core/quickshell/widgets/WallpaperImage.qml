import QtQuick
import Quickshell
import "../"

// The wallpaper picture, shared by the desktop (Wallpaper.qml) and the lock screen.
// Uses the first of these that loads:
//   1. ~/.config/veonar/wallpaper                 the user's own: an image, or a link to one.
//                                                 After changing it, reload the shell (Ctrl+Alt+R)
//   2. the one chosen in the settings window      changes at once
//   3. /usr/share/veonar/wallpapers/default.png   Veonar's default
Image {
    id: root

    readonly property var candidates: [
        Settings.ownWallpaper ? Settings.folder + "/wallpaper" : "",
        Settings.wallpaper,
        "/usr/share/veonar/wallpapers/default.png"
    ].filter(path => path !== "")
    property int candidate: 0
    onCandidatesChanged: candidate = 0

    source: "file://" + candidates[Math.min(candidate, candidates.length - 1)].split("/").map(encodeURIComponent).join("/")
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    retainWhileLoading: true    // no gap while the next one loads
    onStatusChanged: if (status === Image.Error && candidate < candidates.length - 1) candidate++
}
