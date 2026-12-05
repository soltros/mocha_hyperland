import QtQuick
import Quickshell.Io

BarSection {
    id: root

    required property string kind
    property string profile: ""
    property var vpnNames: []
    property string keyboard: ""
    property string layoutCode: ""
    property string layoutName: ""
    property bool canCycle: false

    readonly property bool available: kind === "vpn" ? samplerSucceeded
        : kind === "power_profile" ? profile.length > 0 : keyboard.length > 0
    property bool samplerSucceeded: false

    readonly property var profileLabels: ({
        "power-saver": "Power Saver", balanced: "Balanced", performance: "Performance"
    })
    readonly property var profileIcons: ({
        "power-saver": 0xF032A, balanced: 0xF05D1, performance: 0xF140B
    })
    readonly property var sampleCommands: ({
        power_profile: ["powerprofilesctl", "get"],
        vpn: ["nmcli", "-t", "--escape", "yes", "-f", "TYPE,NAME", "connection", "show", "--active"],
        keyboard: ["hyprctl", "-j", "devices"]
    })

    visible: available
    interactive: available && (kind !== "keyboard" || canCycle)
    tooltipText: {
        switch (kind) {
        case "power_profile":
            return "Power profile: " + (profileLabels[profile] ?? profile) + " · open Power settings";
        case "vpn":
            return (vpnNames.length ? "VPN connected: " + vpnNames.join(", ") : "No NetworkManager VPN connected")
                + " · open Network settings";
        default:
            return "Keyboard layout: " + layoutName + (canCycle ? " · click for next layout" : "");
        }
    }

    function sample(text) {
        if (kind === "power_profile") {
            profile = text.trim();
        } else if (kind === "vpn") {
            vpnNames = text.split("\n")
                .map(line => line.match(/^(vpn|wireguard):(.*)$/))
                .filter(Boolean)
                .map(match => match[2].replace(/\\([:\\])/g, "$1"));
        } else {
            try {
                const keyboards = JSON.parse(text).keyboards ?? [];
                const device = keyboards.find(keyboard => keyboard.main) ?? keyboards[0];
                keyboard = device?.name ?? "";
                layoutName = device?.active_keymap ?? "";
                const layouts = (device?.layout ?? "").split(",").map(layout => layout.trim()).filter(Boolean);
                const active = layouts[device?.active_layout_index ?? 0];
                layoutCode = active ? active.toUpperCase() : layoutName.substring(0, 3).toUpperCase();
                canCycle = layouts.length > 1;
            } catch (error) {
                keyboard = "";
                canCycle = false;
            }
        }
    }

    Process {
        id: sampler
        command: root.sampleCommands[root.kind]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.sample(text)
        }
        onExited: code => root.samplerSucceeded = code === 0
    }

    Process {
        id: action
        onExited: if (root.kind === "keyboard" && !sampler.running) sampler.running = true
    }

    Timer {
        interval: root.kind === "keyboard" ? 2500 : 10000
        running: true
        repeat: true
        onTriggered: if (!sampler.running) sampler.running = true
    }

    onClicked: {
        if (action.running)
            return;
        if (kind === "keyboard") {
            if (!canCycle)
                return;
            action.command = ["hyprctl", "switchxkblayout", keyboard, "next"];
        } else {
            const section = kind === "vpn" ? "network" : "power";
            action.command = ["kitty", "-e", "sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\" exec hyprland-settings \"$@\"",
                "hyprland-settings", "--section", section];
        }
        action.running = true;
    }

    BarIcon {
        text: String.fromCodePoint(root.kind === "power_profile" ? (root.profileIcons[root.profile] ?? 0xF05D1)
            : root.kind === "keyboard" ? 0xF097B : root.vpnNames.length ? 0xF0CCC : 0xF099C)
        color: root.kind === "vpn" ? (root.vpnNames.length ? Theme.green : Theme.overlay0)
            : root.kind === "keyboard" ? Theme.blue
            : root.profile === "power-saver" ? Theme.green : root.profile === "performance" ? Theme.peach : Theme.yellow
    }

    Text {
        visible: root.kind === "keyboard"
        text: root.layoutCode
        color: Theme.text
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
        font.weight: Theme.monoBoldFontWeight
    }
}
