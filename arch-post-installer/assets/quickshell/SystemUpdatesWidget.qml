import QtQuick
import Quickshell.Io

BarSection {
    id: root

    property int pending: -1

    interactive: !updateTerminal.running
    tooltipText: updateTerminal.running ? "System updates are open in the terminal"
        : pending >= 0 ? pending + " package updates available · click to review"
        : "System updates · click to run Pacman, Flatpak, and Snap updates"

    onClicked: if (!updateTerminal.running) updateTerminal.running = true

    Process {
        id: checker
        command: ["sh", "-c", "command -v checkupdates >/dev/null 2>&1 || exit 127; exec checkupdates"]
        running: true
        stdout: StdioCollector { id: packages }
        stderr: StdioCollector {}
        onExited: code => {
            root.pending = code === 0 ? packages.text.trim().split("\n").filter(Boolean).length
                : code === 2 ? 0 : -1;
        }
    }

    Timer {
        interval: 1800000
        running: true
        repeat: true
        onTriggered: if (!checker.running && !updateTerminal.running) checker.running = true
    }

    Process {
        id: updateTerminal
        command: DesktopSettings.terminalCommand([
            "sh", "-c",
            "if command -v pacman >/dev/null 2>&1; then /usr/bin/sudo -- /usr/bin/pacman -Syu; result=$?; else result=0; fi; if [ \"$result\" -eq 0 ] && command -v flatpak >/dev/null 2>&1; then flatpak update --assumeyes; result=$?; fi; if [ \"$result\" -eq 0 ] && command -v snap >/dev/null 2>&1; then sudo snap refresh; result=$?; fi; printf '\\nPress Enter to close. '; IFS= read -r reply; exit \"$result\""
        ])
        onExited: if (!checker.running) checker.running = true
    }

    BarIcon {
        text: String.fromCodePoint(0xF06B0)
        color: root.pending > 0 ? Theme.yellow : Theme.blue
    }

    Text {
        visible: root.pending > 0
        text: root.pending
        color: Theme.text
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
    }
}
