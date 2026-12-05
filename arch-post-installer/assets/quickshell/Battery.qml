import QtQuick
import Quickshell.Services.UPower

BarSection {
    id: root

    required property var stats
    readonly property var battery: UPower.displayDevice
    readonly property bool hasUPower: battery !== null && battery.ready && battery.isPresent && battery.isLaptopBattery
    readonly property bool available: hasUPower || stats.batteryAvailable
    // UPower percentages are reported from 0 to 1.
    readonly property int percent: hasUPower ? Math.round(battery.percentage * 100) : stats.batteryPercent
    readonly property bool charging: available && (hasUPower ? battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.PendingCharge : stats.batteryStatus === "Charging")
    readonly property bool fullyCharged: available && (hasUPower ? battery.state === UPowerDeviceState.FullyCharged : stats.batteryStatus === "Full")
    readonly property color levelColor: charging || fullyCharged ? Theme.green : percent <= 15 ? Theme.red : percent <= 30 ? Theme.yellow : Theme.green

    visible: available
    tooltipText: {
        if (!available)
            return "";

        const prefix = "Battery: " + percent + "%";

        if (fullyCharged)
            return prefix + " — fully charged";
        if (!hasUPower)
            return prefix + " — " + stats.batteryStatus.toLowerCase();
        if (charging)
            return battery.timeToFull > 0 ? prefix + " — charging, " + formatDuration(battery.timeToFull) + " until full" : prefix + " — charging";
        if (battery.timeToEmpty > 0)
            return prefix + " — " + formatDuration(battery.timeToEmpty) + " remaining";

        return prefix + " — " + UPowerDeviceState.toString(battery.state).toLowerCase();
    }

    function formatDuration(seconds) {
        const totalMinutes = Math.round(seconds / 60);
        const hours = Math.floor(totalMinutes / 60);
        const minutes = totalMinutes % 60;
        return hours > 0 ? hours + "h " + minutes + "m" : minutes + "m";
    }

    BarIcon {
        readonly property int level: Math.max(0, Math.min(10, Math.floor(root.percent / 10)))

        text: {
            if (root.charging)
                return String.fromCodePoint(0xF0084);
            if (level === 0)
                return String.fromCodePoint(0xF008E);
            if (level === 10)
                return String.fromCodePoint(0xF0079);
            // Battery icons for 10% through 90% are consecutive in Nerd Fonts.
            return String.fromCodePoint(0xF0079 + level);
        }
        color: root.levelColor
    }

    Text {
        text: root.percent + "%"
        color: Theme.text
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
        font.weight: Theme.monoBoldFontWeight
    }
}
