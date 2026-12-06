import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io

BarSection {
    id: root
    required property var barWindow
    property var history: []
    property string selectedText: ""
    property string qrPath: ""
    property int qrVersion: 0

    interactive: true
    tooltipText: "Clipboard history and QR code"
    onClicked: {
        popup.visible = !popup.visible;
        if (popup.visible && !historyProcess.running)
            historyProcess.running = true;
    }

    Process {
        id: historyProcess
        command: ["sh", "-c", "command -v cliphist >/dev/null 2>&1 || exit 127; cliphist list"]
        stdout: StdioCollector {
            onStreamFinished: root.history = text.trim().split("\n").filter(Boolean).map(line => {
                const match = line.match(/^(\d+)\s+(.*)$/);
                return match ? { id: match[1], preview: match[2] } : null;
            }).filter(Boolean);
        }
    }

    Process {
        command: ["wl-paste", "--type", "text", "--watch", "cliphist", "store"]
        running: true
    }

    Process { id: copy; }
    Process { id: qrGenerator; }
    Connections {
        target: qrGenerator
        function onExited(code) { if (code === 0) root.qrVersion += 1; }
    }

    function copyEntry(id) {
        copy.command = ["sh", "-c", "cliphist decode \"$1\" | wl-copy", "mocha-clip", id];
        copy.running = true;
        popup.visible = false;
    }

    function makeQr(id, preview) {
        selectedText = preview;
        qrPath = "/tmp/mocha-clipboard-qr.png";
        qrGenerator.command = ["sh", "-c", "command -v qrencode >/dev/null 2>&1 || exit 127; cliphist decode \"$1\" | qrencode -o \"$2\" -s 6 -m 2", "mocha-qr", id, qrPath];
        qrGenerator.running = true;
    }

    BarIcon {
        text: String.fromCodePoint(0xF0238)
        color: Theme.blue
    }

    BarPopup {
        id: popup
        barWindow: root.barWindow
        widget: root
        implicitWidth: 390
        implicitHeight: 430
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            Text {
                text: "Clipboard history"
                color: Theme.text
                font.family: Theme.fontFamily
                font.bold: true
            }
            Text {
                visible: root.history.length === 0
                text: "No history yet. Install cliphist and wl-clipboard."
                color: Theme.subtext0
                wrapMode: Text.Wrap
            }
            ListView {
                id: entries
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: root.history
                delegate: Item {
                    required property var modelData
                    width: entries.width
                    height: 48
                    RowLayout {
                        anchors.fill: parent
                        Text {
                            Layout.fillWidth: true
                            text: modelData.preview
                            color: Theme.text
                            elide: Text.ElideRight
                        }
                        Button { text: "Copy"; onClicked: root.copyEntry(modelData.id) }
                        Button { text: "QR"; onClicked: root.makeQr(modelData.id, modelData.preview) }
                    }
                }
            }
            Image {
                Layout.alignment: Qt.AlignHCenter
                id: qrImage
                visible: status === Image.Ready
                source: root.qrPath ? "file://" + root.qrPath + "?v=" + root.qrVersion : ""
                sourceSize.width: 180
                sourceSize.height: 180
                cache: false
            }
            Text {
                visible: qrGenerator.running
                text: "Generating QR…"
                color: Theme.subtext0
            }
        }
    }
}
