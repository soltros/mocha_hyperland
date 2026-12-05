pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    // Hyprland monitor IDs are assigned from 0 as outputs are discovered.
    // The user's TV is monitor 2.
    property int tvMonitorId: 2
    property bool active: false
    readonly property bool allowed: DesktopSettings.option("tv_enabled", 1) !== 0

    onAllowedChanged: if (!allowed && active) setMode(false)
    readonly property var tvMonitor: Hyprland.monitors.values.find(monitor => monitor.id === tvMonitorId) ?? null

    function setMode(enabled) {
        if (enabled && !allowed)
            return;

        const monitors = Hyprland.monitors.values;
        const tv = tvMonitor;
        if (tv === null) {
            console.warn("TV mode: monitor ID " + tvMonitorId + " is not available");
            return;
        }

        active = enabled;
        for (let i = 0; i < monitors.length; i++) {
            const monitor = monitors[i];
            const shouldBeOn = enabled ? monitor === tv : monitor !== tv;
            Hyprland.dispatch("dpms " + (shouldBeOn ? "on " : "off ") + monitor.name);
        }

        if (enabled) {
            Hyprland.dispatch("focusmonitor " + tv.name);
            Hyprland.dispatch("exec steam -gamepadui");
        } else {
            const desktopMonitor = monitors.find(monitor => monitor !== tv);
            if (desktopMonitor !== undefined)
                Hyprland.dispatch("focusmonitor " + desktopMonitor.name);
        }
    }

    function toggle() {
        setMode(!active);
    }

    Timer {
        interval: 1500
        repeat: false
        running: true
        onTriggered: if (root.allowed && root.tvMonitor !== null && !root.active) root.setMode(false)
    }

    IpcHandler {
        target: "tvMode"

        function toggle(): void {
            root.toggle();
        }
    }
}
