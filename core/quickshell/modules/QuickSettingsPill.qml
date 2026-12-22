import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import "../"
import "../widgets"

// Network, VPN and Bluetooth as icons. Click for the quick settings (QuickSettings.qml).
Pill {
    id: root
    accent: Theme.blue
    label.font.pixelSize: Theme.fontSize + 2
    content: [networkIcon, Vpn.active ? glyph(0xf0582) : "", bluetoothIcon].filter(t => t !== "").join("  ")
    onClicked: Quickshell.execDetached(["qs", "ipc", "call", "quicksettings", "toggle"])

    readonly property var devices: Networking.devices.values
    readonly property var cable: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var adapter: Bluetooth.defaultAdapter

    function glyph(code) { return String.fromCodePoint(code) }

    readonly property string networkIcon: {
        if (cable) return glyph(0xf0200)
        if (wifiNetwork) return glyph([0xf091f, 0xf0922, 0xf0925, 0xf0928][Math.min(3, Math.floor(wifiNetwork.signalStrength * 4))])
        if (wifi && Networking.wifiEnabled) return glyph(0xf092f)    // on, but not connected
        return glyph(0xf05aa)
    }
    readonly property string bluetoothIcon: {
        if (!adapter) return ""
        if (!adapter.enabled) return glyph(0xf00b2)
        return glyph(adapter.devices.values.some(d => d.connected) ? 0xf00b1 : 0xf00af)
    }
}
