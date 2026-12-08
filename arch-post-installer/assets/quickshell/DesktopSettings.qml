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

    // Return app-specific Nerd Font glyphs from window classes or desktop files.
    function appIconFor(identity) {
        const id = String(identity).toLowerCase();
        if (id.includes("brave") || id.includes("chrom") || id.includes("browserclaw")) return 0xe743; // nf-dev-chrome
        if (id.includes("firefox") || id.includes("waterfox")) return 0xe745; // nf-dev-firefox
        if (id.includes("thunderbird")) return 0xf0e0; // nf-fa-envelope
        if (id.includes("kitty")) return 0xf011b; // nf-md-cat
        if (id.includes("alacritty") || id.includes("foot") || id.includes("terminal") || id.includes("konsole")) return 0xf120; // nf-fa-terminal
        if (id.includes("thunar") || id.includes("filemanager") || id.includes("file-roller") || id.includes("silo")) return 0xf07c; // nf-fa-folder-open
        if (id.includes("steam")) return 0xf1b6; // nf-fa-steam
        if (id.includes("wine") || id.includes("proton") || id.includes("epicgameslauncher") || id.includes("jagexlauncher") || id.includes("recomp") || id.includes("launcher") || id.includes("retroarch") || id.includes("xenia") || id.includes("emu") || id.includes("game")) return 0xf11b; // nf-fa-gamepad
        if (id.includes("discord")) return 0xf1ff; // nf-fa-discord
        if (id.includes("telegram")) return 0xf2c6; // nf-fa-telegram
        if (id.includes("signal")) return 0xf075; // nf-fa-comment
        if (id.includes("spotify") || id.includes("aonsoku")) return 0xf1bc; // nf-fa-spotify
        if (id.includes("chatgpt") || id.includes("codex") || id.includes("hermes") || id.includes("antigravity")) return 0xf06a9; // nf-md-robot
        if (id.includes("gimp")) return 0xf338; // nf-linux-gimp
        if (id.includes("pinta") || id.includes("krita")) return 0xf1fc; // nf-fa-paint_brush
        if (id.includes("libreoffice") || id.includes("soffice")) return 0xf36c; // nf-linux-libreoffice
        if (id.includes("mpv") || id.includes("vlc") || id.includes("vacuumtube") || id.includes("jellyfin")) return 0xf008; // nf-fa-film
        if (id.includes("bitwarden") || id.includes("keepass")) return 0xf023; // nf-fa-lock
        if (id.includes("btop") || id.includes("htop") || id.includes("systemmonitor")) return 0xf080; // nf-fa-bar-chart
        if (id.includes("browser") || id.includes("webview")) return 0xf0ac; // nf-fa-globe
        if (id.includes("code") || id.includes("geany") || id.includes("fresh") || id.includes("vim") || id.includes("termsmith") || id.includes("openscad") || id.includes("cmake") || id.includes("designer") || id.includes("linguist") || id.includes("assistant")) return 0xe796; // nf-dev-code
        if (id.includes("settings") || id.includes("control") || id.includes("preferences") || id.includes("flatseal") || id.includes("discover") || id.includes("kvantum") || id.includes("kmenuedit")) return 0xf013; // nf-fa-cog
        if (id.includes("network") || id.includes("vpn") || id.includes("tailscale") || id.includes("nm-connection")) return 0xf0e8; // nf-fa-sitemap
        if (id.includes("volume") || id.includes("audio") || id.includes("pipewire") || id.includes("pipemixer")) return 0xf028; // nf-fa-volume_up
        if (id.includes("gparted") || id.includes("partition") || id.includes("virtualbox") || id.includes("virt-manager") || id.includes("lstopo")) return 0xf0a0; // nf-fa-hdd_o
        if (id.includes("qbittorrent") || id.includes("nicotine") || id.includes("hellonzb")) return 0xf019; // nf-fa-download
        if (id.includes("screenshot") || id.includes("spectacle")) return 0xf030; // nf-fa-camera
        if (id.includes("bluesky") || id.includes("reddit") || id.includes("threads") || id.includes("social")) return 0xf075; // nf-fa-comment
        if (id.includes("zettlr") || id.includes("writer") || id.includes("document")) return 0xf15c; // nf-fa-file_text
        if (id.includes("printer") || id.includes("cups")) return 0xf02f; // nf-fa-print
        return 0xf0614; // nf-md-application_outline
    }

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
