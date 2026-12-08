import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

BarSection {
    id: root

    required property var screen
    // Avoid touching the Hyprland singleton under niri; it would try to connect.
    readonly property var hyprMonitor: Niri.available ? null : Hyprland.monitorFor(screen)
    readonly property var focusedNiriWindow: Niri.available
        ? (DesktopSettings.globalWindowTitle
            ? Niri.windows[Niri.focusedWindowId] ?? null
            : Niri.focusedWindowOn(screen.name))
        : null
    readonly property var toplevel: Niri.available ? focusedNiriWindow : Hyprland.activeToplevel
    readonly property string appId: {
        if (toplevel === null)
            return "";
        if (Niri.available)
            return String(toplevel.app_id ?? toplevel.appId ?? "").toLowerCase();
        const ipc = toplevel.lastIpcObject ?? {};
        return String(ipc.class ?? ipc.initialClass ?? toplevel.wayland?.appId ?? "").toLowerCase();
    }
    readonly property bool belongsHere: toplevel !== null
        && (DesktopSettings.globalWindowTitle || (Niri.available ? true : toplevel.monitor === hyprMonitor))
    readonly property string title: belongsHere ? toplevel.title ?? "" : ""
    readonly property int appIcon: iconForApp(appId)
    readonly property bool useBraveIcon: appId.includes("brave")
    property bool iconOnly: false
    property int titleMaximumWidth: Math.max(1000, Math.round(screen.width * 0.5))

    // Nerd Font glyphs keyed by the app IDs/classes reported by Hyprland and niri.
    // These cover the apps installed on this machine; related apps share their
    // matching Nerd Font family icon where Nerd Fonts has no app-specific logo.
    function iconForApp(identity) {
        const id = String(identity).toLowerCase();
        if (id.includes("chrom") || id.includes("browserclaw")) return 0xe743; // nf-dev-chrome
        if (id.includes("firefox") || id.includes("waterfox")) return 0xe745; // nf-dev-firefox
        if (id.includes("thunderbird")) return 0xf0e0; // nf-fa-envelope
        if (id.includes("kitty")) return 0xf011b; // nf-md-cat
        if (id.includes("alacritty") || id.includes("foot") || id.includes("terminal") || id.includes("konsole")) return 0xf120; // nf-fa-terminal
        if (id.includes("thunar") || id.includes("filemanager") || id.includes("file-roller")) return 0xf07c; // nf-fa-folder-open
        if (id.includes("steam") || id.startsWith("steam_app_") || id.includes("wine") || id.includes("proton") || id.includes("epicgameslauncher") || id.includes("jagexlauncher")) return 0xf1b6; // nf-fa-steam
        if (id.includes("discord")) return 0xf1ff; // nf-fa-discord
        if (id.includes("telegram")) return 0xf2c6; // nf-fa-telegram
        if (id.includes("signal")) return 0xf075; // nf-fa-comment
        if (id.includes("spotify") || id.includes("aonsoku")) return 0xf1bc; // nf-fa-spotify
        if (id.includes("chatgpt") || id.includes("codex") || id.includes("hermes") || id.includes("antigravity")) return 0xf06a9; // nf-md-robot
        if (id.includes("gimp")) return 0xf338; // nf-linux-gimp
        if (id.includes("pinta") || id.includes("krita")) return 0xf1fc; // nf-fa-paint_brush
        if (id.includes("libreoffice") || id.includes("soffice")) return 0xf36c; // nf-linux-libreoffice
        if (id.includes("mpv") || id.includes("vlc") || id.includes("vacuumtube") || id.includes("jellyfin")) return 0xf008; // nf-fa-film
        if (id.includes("retroarch") || id.includes("xenia") || id.includes("emu") || id.includes("game") || id.includes("recomp") || id.includes("launcher")) return 0xf11b; // nf-fa-gamepad
        if (id.includes("bitwarden") || id.includes("keepass")) return 0xf023; // nf-fa-lock
        if (id.includes("btop") || id.includes("htop") || id.includes("systemmonitor")) return 0xf080; // nf-fa-bar-chart
        if (id.includes("browser") || id.includes("webview")) return 0xf0ac; // nf-fa-globe
        if (id.includes("code") || id.includes("geany") || id.includes("fresh") || id.includes("vim") || id.includes("termsmith") || id.includes("openscad") || id.includes("cmake") || id.includes("designer") || id.includes("linguist") || id.includes("assistant")) return 0xe796; // nf-dev-code
        if (id.includes("settings") || id.includes("control") || id.includes("preferences")) return 0xf013; // nf-fa-cog
        if (id.includes("network") || id.includes("vpn") || id.includes("tailscale") || id.includes("nm-connection")) return 0xf0e8; // nf-fa-sitemap
        if (id.includes("volume") || id.includes("audio") || id.includes("pipewire") || id.includes("pipemixer")) return 0xf028; // nf-fa-volume_up
        if (id.includes("gparted") || id.includes("partition") || id.includes("virtualbox") || id.includes("virt-manager") || id.includes("lstopo")) return 0xf0a0; // nf-fa-hdd_o
        if (id.includes("qbittorrent") || id.includes("nicotine") || id.includes("hellonzb")) return 0xf019; // nf-fa-download
        if (id.includes("screenshot") || id.includes("spectacle")) return 0xf030; // nf-fa-camera
        if (id.includes("bluesky") || id.includes("reddit") || id.includes("threads") || id.includes("social")) return 0xf075; // nf-fa-comment
        if (id.includes("zettlr") || id.includes("writer") || id.includes("document")) return 0xf15c; // nf-fa-file_text
        if (id.includes("printer") || id.includes("cups")) return 0xf02f; // nf-fa-print
        if (id.includes("flatseal") || id.includes("discover") || id.includes("kvantum") || id.includes("kmenuedit")) return 0xf013; // nf-fa-cog
        return 0xf0614; // nf-md-application_outline
    }

    visible: title.length > 0
    Layout.maximumWidth: titleMaximumWidth + horizontalPadding * 2
    tooltipText: title

    Text {
        visible: !root.useBraveIcon
        text: String.fromCodePoint(root.appIcon)
        color: Theme.mauve
        font.family: "Symbols Nerd Font Mono"
        font.pixelSize: 17
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Image {
        visible: root.useBraveIcon
        source: Quickshell.iconPath("brave-browser", "application-x-executable")
        sourceSize.width: 20
        sourceSize.height: 20
        Layout.preferredWidth: 20
        Layout.preferredHeight: 20
        fillMode: Image.PreserveAspectFit
        smooth: true
    }

    Text {
        visible: !root.iconOnly
        Layout.maximumWidth: root.titleMaximumWidth
        text: root.title
        color: Theme.text
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: 13
        font.bold: true
    }
}
