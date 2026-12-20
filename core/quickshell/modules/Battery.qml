import QtQuick
import Quickshell.Services.UPower
import "../"
import "../widgets"

// Laptop battery, from UPower (no polling). Hidden on machines without one;
// wireless mice/keyboards with their own battery don't count.
// While discharging: yellow at 20%, blinking red at 10%.
// Click switches the power profile (power-profiles-daemon): balanced → performance
// (if the hardware has it) → power saver. A second icon shows any profile but balanced.
Pill {
    id: root

    readonly property var battery: UPower.displayDevice
    readonly property int percent: battery ? Math.round(battery.percentage * 100) : 0   // UPower gives 0–1 here
    readonly property bool discharging: battery !== null && battery.state === UPowerDeviceState.Discharging
    readonly property bool charging: battery !== null && battery.state === UPowerDeviceState.Charging

    shown: battery !== null && battery.ready && battery.isLaptopBattery
    accent: Theme.aqua
    onClicked: nextProfile()
    critical: shown && discharging && percent <= 10
    warning: shown && discharging && percent <= 20 && !critical
    content: icon() + " " + percent + "%" + profileIcon()

    // Material Design battery glyphs: f007a = 10% … f0082 = 90%, f0079 = full
    function icon() {
        if (charging) return String.fromCodePoint(0xf0084)
        const step = Math.round(percent / 10)
        if (step >= 10) return String.fromCodePoint(0xf0079)
        return String.fromCodePoint(0xf0079 + Math.max(1, step))
    }

    function profileIcon() {
        if (PowerProfiles.profile === PowerProfile.PowerSaver)  return " " + String.fromCodePoint(0xf032a)   // leaf
        if (PowerProfiles.profile === PowerProfile.Performance) return " " + String.fromCodePoint(0xf04c5)   // speedometer
        return ""
    }

    function nextProfile() {
        if (PowerProfiles.profile === PowerProfile.Balanced)
            PowerProfiles.profile = PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver
        else if (PowerProfiles.profile === PowerProfile.Performance)
            PowerProfiles.profile = PowerProfile.PowerSaver
        else
            PowerProfiles.profile = PowerProfile.Balanced
    }
}
