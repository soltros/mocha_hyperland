import QtQuick
import Quickshell.Io

BarSection {
    id: root

    property string state: ""
    readonly property bool connected: state === "Running"

    interactive: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    tooltipText: "Tailscale: " + (connected ? "Connected" : state === "Starting" ? "Connecting" : "Disconnected")
        + " · left-click shows online devices · right-click shows all devices"

    onClicked: mouse => {
        const terminal = mouse.button === Qt.RightButton ? allDevices : onlineDevices;
        if (!terminal.running)
            terminal.running = true;
    }

    Process {
        id: sampler
        command: ["sh", "-c", "command -v tailscale >/dev/null 2>&1 || exit 127; exec tailscale status --json --peers=false"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.state = JSON.parse(text).BackendState ?? "";
                } catch (error) {
                    root.state = "";
                }
            }
        }
        stderr: StdioCollector {}
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: if (!sampler.running) sampler.running = true
    }

    Process {
        id: onlineDevices
        command: DesktopSettings.terminalCommand(["sh", "-c", "tailscale status | grep -v offline; printf '\\nPress Enter to close. '; IFS= read -r reply"])
    }

    Process {
        id: allDevices
        command: DesktopSettings.terminalCommand(["sh", "-c", "tailscale status; printf '\\nPress Enter to close. '; IFS= read -r reply"])
    }

    BarIcon {
        text: String.fromCodePoint(0xF15FC)
        color: root.connected ? Theme.green : Theme.overlay0
    }

    Text {
        text: root.connected ? "On" : root.state === "Starting" ? "…" : "Off"
        color: root.connected ? Theme.text : Theme.subtext0
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
    }
}
