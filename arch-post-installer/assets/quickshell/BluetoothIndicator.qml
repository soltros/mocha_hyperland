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

        command: ["kitty", "-e", "sh", "-c", "PATH=\"$HOME/.local/bin:$PATH\" exec hyprland-settings \"$@\"", "hyprland-settings", "--section", "bluetooth"]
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
        color: root.powered ? Theme.mauve : Theme.overlay0
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    Text {
        text: "BT"
        color: Theme.mauve
        font.family: Theme.fontFamily
        font.pixelSize: 11
        font.bold: true
    }

    onClicked: if (!settingsProcess.running) settingsProcess.running = true
}
