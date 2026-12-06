import QtQuick
import Quickshell.Io

BarSection {
    id: root

    property bool powered: false

    interactive: true
    tooltipText: "Bluetooth: " + (powered ? "on" : "off") + " · open Bluetooth settings"

    Process {
        id: statusProcess

        command: ["bluetoothctl", "show"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.powered = /Powered:\s*yes/i.test(text)
        }
    }

    Process {
        id: settingsProcess

        command: DesktopSettings.terminalCommand(["sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\" exec hyprland-settings \"$@\"", "hyprland-settings", "--section", "bluetooth"])
        running: false
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: if (!statusProcess.running) statusProcess.running = true
    }

    BarIcon {
        text: root.powered ? String.fromCodePoint(0xF00AF) : String.fromCodePoint(0xF00B2)
        color: root.powered ? Theme.mauve : Theme.overlay0
    }

    onClicked: if (!settingsProcess.running) settingsProcess.running = true
}
