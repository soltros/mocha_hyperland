import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

BarSection {
    id: root
    property var barWindow: null

    required property string kind
    property string profile: ""
    property var vpnNames: []
    property var vpnConnections: []
    property var activeVpnIds: []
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
        vpn: ["nmcli", "-t", "--escape", "no", "-f", "UUID,TYPE,NAME", "connection", "show"],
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
                + " · click to manage saved VPN profiles";
        default:
            return "Keyboard layout: " + layoutName + (canCycle ? " · click for next layout" : "");
        }
    }

    function sample(text) {
        if (kind === "power_profile") {
            profile = text.trim();
        } else if (kind === "vpn") {
            vpnConnections = text.split("\n").map(line => {
                const fields = line.split(":");
                return fields.length >= 3 ? { uuid: fields[0], type: fields[1], name: fields.slice(2).join(":") } : null;
            }).filter(connection => connection && ["vpn", "wireguard"].includes(connection.type.toLowerCase()));
            vpnNames = vpnConnections.filter(connection => activeVpnIds.includes(connection.uuid)).map(connection => connection.name);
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
        id: activeVpnSampler
        command: ["nmcli", "-t", "-f", "UUID", "connection", "show", "--active"]
        running: root.kind === "vpn"
        stdout: StdioCollector {
            onStreamFinished: {
                root.activeVpnIds = text.trim().split("\n").filter(Boolean);
                root.vpnNames = root.vpnConnections.filter(connection => root.activeVpnIds.includes(connection.uuid))
                    .map(connection => connection.name);
            }
        }
    }

    Process {
        id: vpnAction
        onExited: {
            if (!sampler.running) sampler.running = true;
            if (!activeVpnSampler.running) activeVpnSampler.running = true;
        }
    }

    Process {
        id: action
        onExited: if (root.kind === "keyboard" && !sampler.running) sampler.running = true
    }

    Timer {
        interval: root.kind === "keyboard" ? 2500 : 10000
        running: true
        repeat: true
        onTriggered: {
            if (!sampler.running) sampler.running = true;
            if (root.kind === "vpn" && !activeVpnSampler.running) activeVpnSampler.running = true;
        }
    }

    onClicked: {
        if (action.running)
            return;
        if (kind === "keyboard") {
            if (!canCycle)
                return;
            action.command = ["hyprctl", "switchxkblayout", keyboard, "next"];
        } else if (kind === "vpn") {
            vpnPopup.visible = !vpnPopup.visible;
            if (!sampler.running) sampler.running = true;
            if (!activeVpnSampler.running) activeVpnSampler.running = true;
            return;
        } else {
            const section = kind === "vpn" ? "network" : "power";
            action.command = DesktopSettings.terminalCommand(["sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\" exec hyprland-settings \"$@\"",
                "hyprland-settings", "--section", section]);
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

    BarPopup {
        id: vpnPopup
        visible: false
        barWindow: root.barWindow
        widget: root
        implicitWidth: 340
        implicitHeight: Math.min(380, 76 + root.vpnConnections.length * 48)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            Text {
                text: "NetworkManager VPN"
                color: Theme.text
                font.family: Theme.fontFamily
                font.bold: true
            }
            Text {
                visible: root.vpnConnections.length === 0
                text: "No imported VPN or WireGuard profiles"
                color: Theme.subtext0
            }
            ListView {
                id: vpnList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: root.vpnConnections
                delegate: ItemDelegate {
                    required property var modelData
                    width: vpnList.width
                    text: modelData.name + (root.activeVpnIds.includes(modelData.uuid) ? " · Connected" : "")
                    onClicked: {
                        if (vpnAction.running) return;
                        vpnAction.command = root.activeVpnIds.includes(modelData.uuid)
                            ? ["nmcli", "connection", "down", "uuid", modelData.uuid]
                            : ["nmcli", "connection", "up", "uuid", modelData.uuid];
                        vpnAction.running = true;
                    }
                }
            }
        }
    }
}
