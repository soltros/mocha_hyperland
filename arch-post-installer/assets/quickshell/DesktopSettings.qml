pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    readonly property var values: {
        try {
            return JSON.parse(settingsFile.text()) || {};
        } catch (error) {
            return {};
        }
    }

    readonly property var defaultPanel: [
        ["workspaces", "window"],
        ["clock"],
        ["tv", "media", "tray", "network", "bluetooth", "status", "battery", "audio", "uptime", "disk", "brightness",
         "power_profile", "microphone", "vpn", "keyboard", "notifications", "idle_inhibitor", "system_updates", "tailscale"]
    ]
    readonly property var panel: {
        const configured = values.panel;
        if (!Array.isArray(configured) || configured.length !== defaultPanel.length)
            return defaultPanel;
        const known = new Set();
        defaultPanel.forEach(zone => zone.forEach(widget => known.add(widget)));
        const seen = new Set();
        const zones = defaultPanel.map((_, index) => {
            const zone = configured[index];
            return Array.isArray(zone) ? zone.filter(widget => {
                if (!known.has(widget) || seen.has(widget))
                    return false;
                seen.add(widget);
                return true;
            }) : [];
        });
        defaultPanel.forEach((zone, index) => zone.forEach(widget => {
            if (!seen.has(widget))
                zones[index].push(widget);
        }));
        return zones;
    }

    function widgetEnabled(key) {
        const optional = ["uptime", "disk", "brightness", "power_profile", "microphone", "vpn",
            "keyboard", "notifications", "idle_inhibitor", "system_updates", "tailscale"].includes(key);
        return option(key, optional ? 0 : 1) !== 0;
    }

    function terminalCommand(args) {
        const preferred = typeof values.terminal === "string" ? values.terminal.trim() : "";
        const terminal = preferred || Quickshell.env("TERMINAL")?.trim() || "kitty";
        return ["sh", "-c", 'exec ' + terminal + ' -e "$@"', "mocha-terminal"].concat(args);
    }

    function option(key, fallback) {
        const value = values.shell?.[key];
        return typeof value === "number" ? value : fallback;
    }

    function placement(screen) {
        return values.bars?.[screen?.name] ?? "Top";
    }

    function panelThickness(screen) {
        const edge = placement(screen);
        return Math.round((edge === "Left" || edge === "Right" ? 88 : Theme.barHeight) * barScale(screen));
    }

    function barScale(screen) {
        const value = values.bar_scales?.[screen?.name];
        return typeof value === "number" ? Math.max(60, Math.min(150, value)) / 100 : 1;
    }

    property FileView settingsFile: FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
            + "/hyprland-settings/settings.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
}
