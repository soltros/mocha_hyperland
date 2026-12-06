import QtQuick
import Quickshell.Io

BarSection {
    id: root

    property string connectionType: ""
    property int networkState: -1
    readonly property bool connected: networkState >= 50
    readonly property string connectionLabel: {
        if (networkState < 0)
            return "Unavailable";
        if (!connected)
            return networkState === 40 ? "Connecting" : "Disconnected";
        if (connectionType === "802-11-wireless")
            return "Wi-Fi connected";
        if (connectionType === "802-3-ethernet")
            return "Ethernet connected";
        return "Connected";
    }

    interactive: true
    tooltipText: "Network: " + connectionLabel + " · open Network settings"

    Process {
        id: statusProcess

        command: ["busctl", "--system", "get-property", "org.freedesktop.NetworkManager",
            "/org/freedesktop/NetworkManager", "org.freedesktop.NetworkManager",
            "PrimaryConnectionType", "State"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const type = text.match(/^s "([^"]*)"$/m);
                const state = text.match(/^u (\d+)$/m);
                root.connectionType = type ? type[1] : "";
                root.networkState = state ? Number(state[1]) : -1;
            }
        }
    }

    Process {
        id: settingsProcess

        command: DesktopSettings.terminalCommand(["sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\" exec hyprland-settings \"$@\"", "hyprland-settings", "--section", "network"])
        running: false
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: if (!statusProcess.running) statusProcess.running = true
    }

    BarIcon {
        text: {
            if (!root.connected)
                return String.fromCodePoint(0xF0C9C);
            if (root.connectionType === "802-11-wireless")
                return String.fromCodePoint(0xF05A9);
            if (root.connectionType === "802-3-ethernet")
                return String.fromCodePoint(0xF0200);
            return String.fromCodePoint(0xF0C9D);
        }
        color: root.connected ? Theme.blue : Theme.overlay0
    }

    onClicked: if (!settingsProcess.running) settingsProcess.running = true
}
