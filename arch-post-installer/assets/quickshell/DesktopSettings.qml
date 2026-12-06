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
    readonly property bool globalWorkspaces: values.workspace_global !== false
    readonly property bool globalWindowTitle: values.window_global !== false
    property int appMenuToggleSerial: 0

    function requestAppMenuToggle() {
        appMenuToggleSerial++;
    }

    readonly property var defaultPanel: [
        ["workspaces", "window"],
        ["clock"],
        ["tv", "media", "tray", "network", "bluetooth", "status", "battery", "audio", "uptime", "disk", "brightness",
         "power_profile", "microphone", "vpn", "keyboard", "notifications", "idle_inhibitor", "system_updates", "tailscale",
         "app_menu", "clipboard", "weather"]
    ]
    readonly property var panelProfiles: {
        if (Array.isArray(values.panels))
            return values.panels;
        const legacyWidgets = Array.isArray(values.panel) && values.panel.length === 3 ? values.panel : defaultPanel;
        return [{
            id: "legacy-main",
            name: "Main panel",
            output: "*",
            position: "Per display",
            length: 100,
            thickness: Theme.barHeight,
            hide_behavior: "Always visible",
            enabled: true,
            widgets: legacyWidgets
        }];
    }
    readonly property var panel: panelProfiles[0]?.widgets ?? [[], [], []]
    readonly property var panelInstances: {
        const result = [];
        const screens = Quickshell.screens;
        panelProfiles.forEach(panel => {
            if (panel.enabled === false)
                return;
            screens.forEach(screen => {
                if (panel.output !== "*" && panel.output !== screen.name)
                    return;
                const edge = panel.position === "Per display" ? (values.bars?.[screen.name] ?? "Top") : panel.position;
                if (edge === "Hidden")
                    return;
                const instancePanel = Object.assign({}, panel);
                if (panel.position === "Per display")
                    instancePanel.thickness = edge === "Left" || edge === "Right" ? 88 : Theme.barHeight;
                const previous = result.filter(instance =>
                    instance.screen.name === screen.name && instance.position === edge);
                const stackOffset = previous.reduce((total, instance) =>
                    total + Math.round((Number(instance.panel.thickness) || Theme.barHeight) * barScale(screen)), 0);
                result.push({ screen: screen, panel: instancePanel, position: edge, stackIndex: previous.length, stackOffset: stackOffset });
            });
        });
        return result;
    }

    function widgetEnabled(key) {
        if (key === "show_desktop")
            return false;
        const optional = ["uptime", "disk", "brightness", "power_profile", "microphone", "vpn",
            "keyboard", "notifications", "idle_inhibitor", "system_updates", "tailscale",
            "app_menu", "clipboard", "weather"].includes(key);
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
        const panel = panelProfiles.find(item =>
            item.enabled !== false && (item.output === "*" || item.output === screen?.name));
        return panel?.position && panel.position !== "Per display" ? panel.position : values.bars?.[screen?.name] ?? "Top";
    }

    function panelThickness(screen) {
        const panel = panelProfiles.find(item =>
            item.enabled !== false && (item.output === "*" || item.output === screen?.name));
        const edge = panel?.position === "Per display" ? (values.bars?.[screen?.name] ?? "Top") : panel?.position;
        const thickness = panel?.position === "Per display"
            ? (edge === "Left" || edge === "Right" ? 88 : Theme.barHeight)
            : panel?.thickness ?? Theme.barHeight;
        return Math.round(thickness * barScale(screen));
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
