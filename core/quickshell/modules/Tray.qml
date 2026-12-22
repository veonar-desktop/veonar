import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.DBusMenu
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../"

// Tray icons of running apps. Hidden when there are none.
//
// Some only have a menu (e.g. the NetworkManager applet): activate() does nothing for them, so
// a click opens the menu. It's a native Qt menu: shell.qml needs `//@ pragma UseQApplication`
// for it, and its colors come from Qt's theme (QT_QPA_PLATFORMTHEME in core/hypr/config.lua).
Rectangle {
    id: root

    readonly property bool shown: SystemTray.items.values.length > 0   // read by BarItem.qml

    implicitHeight: Theme.barHeight - 6
    implicitWidth: trayRow.implicitWidth + 16
    radius: Theme.pillRadius
    color: Theme.bg2

    RowLayout {
        id: trayRow
        anchors.centerIn: parent
        spacing: 10

        Repeater {
            model: SystemTray.items

            IconImage {
                id: trayIcon
                required property SystemTrayItem modelData
                implicitSize: Theme.iconSize
                // a theme icon; the theme comes from QS_ICON_THEME in core/hypr/config.lua
                source: modelData.icon
                Layout.alignment: Qt.AlignVCenter

                QsMenuAnchor {
                    id: menuAnchor
                    menu: trayIcon.modelData.menu
                    anchor.item: trayIcon
                    anchor.edges: Edges.Bottom
                    anchor.gravity: Edges.Bottom
                    anchor.adjustment: PopupAdjustment.Slide
                    anchor.margins.top: 4
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (ev) => {
                        if (trayIcon.modelData.hasMenu) {
                            menuAnchor.open()
                        } else if (ev.button === Qt.LeftButton) {
                            trayIcon.modelData.activate()
                        } else {
                            trayIcon.modelData.secondaryActivate()
                        }
                    }
                    onWheel: (w) => trayIcon.modelData.scroll(w.angleDelta.y, false)
                }
            }
        }
    }
}
