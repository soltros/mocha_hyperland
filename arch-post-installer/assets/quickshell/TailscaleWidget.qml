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
    property string connectionError: ""

    property string state: ""
    readonly property bool connected: state === "Running"

    interactive: false
    tooltipText: "Tailscale: " + (connected ? "Connected" : state === "Starting" ? "Connecting" : "Disconnected")
        + " · left-click shows online devices · right-click shows all devices"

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
        stderr: StdioCollector { id: samplerErrors }
        onExited: code => {
            if (code !== 0) {
                root.state = "Stopped";
                root.connectionError = samplerErrors.text.trim();
            } else {
                root.connectionError = "";
            }
        }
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
        stderr: StdioCollector { id: sendErrors }
        onExited: code => root.actionMessage = code === 0 ? "File sent"
            : sendErrors.text.trim() || "Send failed · check the device name and tailnet connection"
    }

    Process {
        id: receiveFiles
        command: DesktopSettings.terminalCommand(["sh", "-c",
            "mkdir -p \"$HOME/Downloads\" && tailscale file get \"$HOME/Downloads\"; result=$?; printf '\\nPress Enter to close. '; IFS= read -r reply; exit \"$result\""])
        onExited: code => root.actionMessage = code === 0 ? "Received files in Downloads" : "Receive failed"
    }

    function sendSelected() {
        const selected = filePicker.selectedFile;
        if (!selected)
            return;
        const path = selected && selected.toLocalFile
            ? selected.toLocalFile()
            : decodeURIComponent(selected.toString().replace(/^file:\/\//, ""));
        const target = sendTarget.trim().replace(/:+$/, "");
        if (!path || !target || sendFile.running)
            return;
        sendFile.command = ["tailscale", "file", "cp", path, target + ":"];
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
        id: tailscaleIcon
        text: String.fromCodePoint(0xF15FC)
        color: root.connected ? Theme.green : Theme.red
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                const terminal = mouse.button === Qt.RightButton ? allDevices : onlineDevices;
                if (!terminal.running)
                    terminal.running = true;
            }
        }
    }

    Text {
        text: String.fromCodePoint(0xF0485)
        color: Theme.blue
        font.family: "Symbols Nerd Font Mono"
        font.pixelSize: 15
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.PointingHandCursor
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
            Text {
                visible: !root.connected
                Layout.fillWidth: true
                text: root.connectionError || "Tailscale is disconnected. Connect to your tailnet before sending or receiving files."
                color: Theme.red
                font.family: Theme.fontFamily
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
            TextField {
                id: deviceName
                Layout.fillWidth: true
                placeholderText: "Device name from your tailnet"
                placeholderTextColor: Theme.overlay0
                text: root.sendTarget
                color: Theme.text
                selectionColor: Theme.mauve
                selectedTextColor: Theme.base
                background: Rectangle {
                    radius: 8
                    color: Theme.surface0
                    border.width: deviceName.activeFocus ? 1 : 0
                    border.color: Theme.blue
                }
                onTextChanged: root.sendTarget = text
            }
            RowLayout {
                Layout.fillWidth: true
                MochaButton {
                    text: sendFile.running ? "Sending…" : "Choose file and send"
                    enabled: root.connected && !sendFile.running && root.sendTarget.trim().length > 0
                    onClicked: filePicker.open()
                }
                MochaButton {
                    text: receiveFiles.running ? "Receiving…" : "Receive files"
                    enabled: root.connected && !receiveFiles.running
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
