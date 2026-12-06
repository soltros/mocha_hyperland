import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

BarSection {
    id: root
    property var barWindow: null
    property string sendTarget: ""
    property string actionMessage: ""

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

    Process {
        id: sendFile
        onExited: code => root.actionMessage = code === 0 ? "File sent" : "Send failed · check device name and Tailscale version"
    }

    Process {
        id: receiveFiles
        command: DesktopSettings.terminalCommand(["sh", "-c",
            "mkdir -p \"$HOME/Downloads\" && tailscale file get \"$HOME/Downloads\"; result=$?; printf '\\nPress Enter to close. '; IFS= read -r reply; exit \"$result\""])
        onExited: code => root.actionMessage = code === 0 ? "Received files in Downloads" : "Receive failed"
    }

    function sendSelected() {
        const path = decodeURIComponent(filePicker.selectedFile.toString().replace(/^file:\/\//, ""));
        if (!path || !sendTarget.trim() || sendFile.running)
            return;
        sendFile.command = ["tailscale", "file", "cp", path, sendTarget.trim() + ":"];
        sendFile.running = true;
        actionMessage = "Sending file…";
    }

    FileDialog {
        id: filePicker
        title: "Choose a file to send over Tailscale"
        fileMode: FileDialog.OpenFile
        onAccepted: root.sendSelected()
    }

    BarIcon {
        text: String.fromCodePoint(0xF15FC)
        color: root.connected ? Theme.green : Theme.red
    }

    Text {
        text: String.fromCodePoint(0xF0485)
        color: Theme.blue
        font.family: "Symbols Nerd Font Mono"
        font.pixelSize: 15
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            enabled: root.connected
            onClicked: transferPopup.visible = !transferPopup.visible
        }
        HoverHandler {}
    }

    BarPopup {
        id: transferPopup
        barWindow: root.barWindow
        widget: root
        implicitWidth: 360
        implicitHeight: 220
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            Text {
                text: "Tailscale file transfer"
                color: Theme.text
                font.family: Theme.fontFamily
                font.bold: true
            }
            TextField {
                id: deviceName
                Layout.fillWidth: true
                placeholderText: "Device name from your tailnet"
                text: root.sendTarget
                onTextChanged: root.sendTarget = text
            }
            RowLayout {
                Layout.fillWidth: true
                Button {
                    text: sendFile.running ? "Sending…" : "Choose file and send"
                    enabled: !sendFile.running && root.sendTarget.trim().length > 0
                    onClicked: filePicker.open()
                }
                Button {
                    text: receiveFiles.running ? "Receiving…" : "Receive files"
                    enabled: !receiveFiles.running
                    onClicked: receiveFiles.running = true
                }
            }
            Text {
                Layout.fillWidth: true
                text: root.actionMessage
                color: Theme.subtext0
                wrapMode: Text.Wrap
            }
            Text {
                Layout.fillWidth: true
                text: "Received files are saved to ~/Downloads."
                color: Theme.overlay0
                font.pixelSize: 11
            }
        }
    }
}
