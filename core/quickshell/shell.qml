//@ pragma UseQApplication
// Required for Tray.qml's QsMenuAnchor (native DBusMenu popups, e.g. the
// NetworkManager applet's context menu) — without this, opening a menu just
// warns "quickshell was not started in QApplication mode" and does nothing.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "./widgets"
import "./modules"

ShellRoot {
    // Notification popups.
    Notifications {}

    // Logout menu, toggled via `qs ipc call logout toggle`.
    LogoutMenu {}

    // Lock screen, opened via `qs ipc call lock activate`.
    LockScreen {}

    // Launcher: apps, clipboard and emoji, toggled via `qs ipc call launcher toggle`.
    LauncherOverlay {}

    // Shortcut cheatsheet, toggled via `qs ipc call cheatsheet toggle` (SUPER+/).
    Cheatsheet {}

    // Quick settings: Wi-Fi, VPN, Bluetooth, power; `qs ipc call quicksettings toggle` (SUPER+N).
    QuickSettings {}

    // The settings window, `qs ipc call settings open` (SUPER+,).
    SettingsWindow {}

    // Firefox profile manager, opened via `qs ipc call firefox open`.
    FirefoxProfiles {}

    // One wallpaper window per monitor, on the background layer.
    Variants {
        model: Quickshell.screens

        Wallpaper {}
    }

    // One bar per monitor. Variants iterates over connected screens.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData

            // full width at the top, above normal windows
            anchors { top: true; left: true; right: true }
            implicitHeight: Theme.barHeight + 5   // +top margin only; Hyprland's own gaps handle the rest below
            color: "transparent"

            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell-bar"

            // ===== LEFT =====
            Rectangle {
                id: leftSection
                anchors { left: parent.left; leftMargin: 10; top: parent.top; topMargin: 5 }
                height: Theme.barHeight
                width: leftRow.implicitWidth + 4
                radius: Theme.sectionRadius
                color: "transparent"

                RowLayout {
                    id: leftRow
                    anchors.centerIn: parent
                    spacing: Theme.sectionGap * 3

                    Repeater {
                        model: Settings.barLeft
                        BarItem {}
                    }
                }
            }

            // ===== CENTER =====
            Rectangle {
                id: centerSection
                // centerSection is shorter (24px) than the left/right boxes (30px), so its
                // topMargin needs the extra half-difference to share the same vertical center.
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 5 + (Theme.barHeight - height) / 2 }
                visible: Settings.barTitle && activeWindow.rawTitle.length > 0   // no focused window => no pill at all
                height: Theme.barHeight - 6   // unified with the other pills' height (24px)
                width: centerRow.implicitWidth + 30
                radius: Theme.sectionRadius
                color: Theme.bg2

                RowLayout {
                    id: centerRow
                    anchors.centerIn: parent
                    spacing: Theme.sectionGap

                    ActiveWindow { id: activeWindow }
                }
            }

            // ===== RIGHT =====
            Rectangle {
                id: rightSection
                anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: 5 }
                height: Theme.barHeight
                width: rightRow.implicitWidth + 4
                radius: Theme.sectionRadius
                color: "transparent"

                RowLayout {
                    id: rightRow
                    anchors.centerIn: parent
                    spacing: Theme.sectionGap

                    Repeater {
                        model: Settings.barRight
                        BarItem {}
                    }
                }
            }
        }
    }
}
