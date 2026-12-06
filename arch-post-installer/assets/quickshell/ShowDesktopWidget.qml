pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

BarSection {
    id: root

    property bool showingDesktop: false
    property var savedClients: []
    property var moveQueue: []
    property bool targetDesktopState: false
    property int failedMoves: 0
    property string operationStatus: ""

    interactive: true
    tooltipText: operationStatus || (showingDesktop ? "Restore windows" : "Show desktop")
    onClicked: {
        if (clients.running || action.running)
            return;
        operationStatus = "";
        if (showingDesktop)
            restoreWindows();
        else
            clients.running = true;
    }

    function restoreWindows() {
        const commands = savedClients.map(client =>
            client.workspace + ",address:" + client.address);
        beginMoves(commands, false);
    }

    function beginMoves(commands, targetState) {
        moveQueue = commands;
        targetDesktopState = targetState;
        failedMoves = 0;
        if (moveQueue.length === 0) {
            operationStatus = targetState ? "No windows to hide" : "No windows to restore";
            return;
        }
        runNextMove();
    }

    function runNextMove() {
        if (moveQueue.length === 0) {
            showingDesktop = targetDesktopState;
            operationStatus = failedMoves ? failedMoves + " window move(s) failed" : "";
            return;
        }
        const move = moveQueue[0];
        moveQueue = moveQueue.slice(1);
        action.command = ["hyprctl", "dispatch", "movetoworkspacesilent", move];
        action.running = true;
    }

    Process {
        id: clients
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.savedClients = JSON.parse(text)
                        .filter(client => client.mapped && !client.hidden && Number(client.workspace?.id) > 0)
                        .map(client => ({
                            address: client.address,
                            workspace: client.workspace.id
                        }));
                    root.beginMoves(root.savedClients.map(client =>
                        "special:mocha-desktop,address:" + client.address), true);
                } catch (error) {
                    root.operationStatus = "Couldn't read Hyprland's window list";
                    root.savedClients = [];
                }
            }
        }
        onExited: code => {
            if (code !== 0)
                root.operationStatus = "Couldn't read Hyprland's window list";
        }
    }

    Process {
        id: action
        onExited: code => {
            if (code !== 0)
                root.failedMoves += 1;
            root.runNextMove();
        }
    }

    BarIcon {
        text: String.fromCodePoint(root.showingDesktop ? 0xF06E8 : 0xF10B2)
        color: root.showingDesktop ? Theme.mauve : Theme.blue
    }
}
