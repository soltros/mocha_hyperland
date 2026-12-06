import QtQuick
import Quickshell.Io

BarSection {
    id: root

    property bool showingDesktop: false
    property var savedClients: []

    interactive: true
    tooltipText: showingDesktop ? "Restore windows" : "Show desktop"
    onClicked: if (!clients.running && !action.running) {
        if (showingDesktop) {
            action.command = restoreCommands();
            action.running = true;
        } else {
            clients.running = true;
        }
    }

    function restoreCommands() {
        const commands = [];
        savedClients.forEach(client => commands.push(
            "hyprctl dispatch movetoworkspacesilent " + client.workspace + ",address:" + client.address));
        commands.push("hyprctl dispatch togglespecialworkspace mocha-desktop");
        return ["sh", "-c", commands.join("; ")];
    }

    Process {
        id: clients
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.savedClients = JSON.parse(text)
                        .filter(client => client.mapped && !client.hidden && client.workspace?.id > 0)
                        .map(client => ({ address: client.address, workspace: client.workspace.id }));
                    if (root.savedClients.length) {
                        action.command = ["sh", "-c", root.savedClients.map(client =>
                            "hyprctl dispatch movetoworkspacesilent special:mocha-desktop,address:" + client.address)
                            .concat(["hyprctl dispatch togglespecialworkspace mocha-desktop"]).join("; ")];
                        action.running = true;
                    }
                } catch (error) {
                    root.savedClients = [];
                }
            }
        }
    }

    Process {
        id: action
        onExited: code => root.showingDesktop = code === 0 ? !root.showingDesktop : root.showingDesktop
    }

    BarIcon {
        text: String.fromCodePoint(root.showingDesktop ? 0xF06E8 : 0xF10B2)
        color: root.showingDesktop ? Theme.mauve : Theme.blue
    }
}
