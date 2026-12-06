pragma ComponentBehavior: Bound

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
    property string actionMessage: ""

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
        target: copy
        function onExited(code) {
            root.actionMessage = code === 0 ? "Copied to clipboard" : "Copy failed · check cliphist and wl-clipboard";
        }
    }
    Connections {
        target: qrGenerator
        function onExited(code) {
            if (code === 0) {
                root.qrVersion += 1;
                root.actionMessage = "QR code ready";
            } else {
                root.actionMessage = "QR generation failed · install qrencode";
            }
        }
    }

    function copyEntry(id) {
        actionMessage = "Copying…";
        copy.command = ["sh", "-c", "cliphist decode \"$1\" | wl-copy", "mocha-clip", id];
        copy.running = true;
        popup.visible = false;
    }

    function isPlainLink(value) {
        return /^https?:\/\/[^\s<>"']+$/i.test((value || "").trim());
    }

    function makeQr(id, preview) {
        if (!isPlainLink(preview))
            return;
        selectedText = preview;
        actionMessage = "Generating QR…";
        qrPath = "/tmp/mocha-clipboard-qr.png";
        qrGenerator.command = ["sh", "-c", "command -v qrencode >/dev/null 2>&1 || exit 127; cliphist decode \"$1\" | qrencode -o \"$2\" -s 6 -m 2", "mocha-qr", id, qrPath];
        qrGenerator.running = true;
    }

    BarIcon {
        text: String.fromCodePoint(0xF0147)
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
                delegate: Rectangle {
                    required property var modelData
                    width: entries.width
                    height: 52
                    radius: 9
                    color: entryHover.hovered ? Theme.surface0 : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 8
                        Text {
                            Layout.fillWidth: true
                            text: modelData.preview
                            color: Theme.text
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }
                        MochaButton {
                            text: "Copy"
                            onClicked: root.copyEntry(modelData.id)
                        }
                        MochaButton {
                            text: "QR"
                            visible: root.isPlainLink(modelData.preview)
                            quiet: true
                            onClicked: root.makeQr(modelData.id, modelData.preview)
                        }
                    }
                    HoverHandler {
                        id: entryHover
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
            Text {
                visible: root.actionMessage.length > 0 && !qrGenerator.running
                text: root.actionMessage
                color: root.actionMessage.includes("failed") ? Theme.red : Theme.subtext0
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }
    }
}
