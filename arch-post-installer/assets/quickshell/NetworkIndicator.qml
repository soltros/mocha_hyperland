import QtQuick
import Quickshell.Io

BarSection {
    id: root

    property bool connected: false
    property string connectionState: "unknown"

    interactive: true
    tooltipText: "Network: " + connectionState + " · open Network settings"

    Process {
        id: statusProcess

        command: ["nmcli", "-t", "-f", "STATE", "general"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                root.connectionState = text.trim() || "unknown";
                root.connected = root.connectionState.startsWith("connected");
            }
        }
    }

    Process {
        id: settingsProcess

        command: ["kitty", "-e", "sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\" exec hyprland-settings \"$@\"", "hyprland-settings", "--section", "network"]
        running: false
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: if (!statusProcess.running) statusProcess.running = true
    }

    Text {
        text: "●"
        color: root.connected ? Theme.green : Theme.overlay0
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    Text {
        text: "NET"
        color: Theme.blue
        font.family: Theme.fontFamily
        font.pixelSize: 11
        font.bold: true
    }

    onClicked: if (!settingsProcess.running) settingsProcess.running = true
}
