import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

BarSection {
    id: root
    required property var barWindow

    interactive: true
    tooltipText: "Applications and session"
    onClicked: {
        popup.visible = !popup.visible;
        if (popup.visible && !apps.running)
            apps.running = true;
        search.forceActiveFocus();
    }

    property var entries: []
    property string query: ""

    Process {
        id: apps
        command: ["sh", "-c", "for f in /usr/share/applications/*.desktop /var/lib/flatpak/exports/share/applications/*.desktop \"$HOME\"/.local/share/applications/*.desktop \"$HOME\"/.local/share/flatpak/exports/share/applications/*.desktop; do [ -f \"$f\" ] || continue; awk -F= 'BEGIN{inside=0;n=\"\";no=0} /^\\[Desktop Entry\\]/{inside=1;next} /^\\[/{inside=0} inside && $1==\"Name\"{n=substr($0,6)} inside && $1==\"NoDisplay\" && $2==\"true\"{no=1} END{if(n!=\"\"&&!no)print n \"\\t\" FILENAME}' \"$f\"; done"]
        stdout: StdioCollector {
            onStreamFinished: root.entries = text.trim().split("\n").filter(Boolean).map(line => {
                const fields = line.split("\t");
                const path = fields.slice(1).join("\t");
                return { name: fields[0], desktopId: path.split("/").pop().replace(/\.desktop$/, "") };
            }).sort((a, b) => a.name.localeCompare(b.name));
        }
    }

    Process {
        id: launch
    }

    function startApp(desktopId) {
        launch.command = ["sh", "-c", "gtk-launch \"$1\" >/dev/null 2>&1 </dev/null &", "mocha-app", desktopId];
        launch.running = true;
        popup.visible = false;
    }

    function session(actionName) {
        const commands = ({
            lock: "loginctl lock-session",
            logout: "hyprctl dispatch exit",
            suspend: "systemctl suspend",
            shutdown: "systemctl poweroff"
        });
        if (commands[actionName]) {
            launch.command = ["sh", "-c", commands[actionName]];
            launch.running = true;
            popup.visible = false;
        }
    }

    BarPopup {
        id: popup
        barWindow: root.barWindow
        widget: root
        implicitWidth: 370
        implicitHeight: 510

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8

            TextField {
                id: search
                Layout.fillWidth: true
                placeholderText: "Search applications"
                onTextChanged: root.query = text.toLowerCase()
                Keys.onEscapePressed: popup.visible = false
            }

            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: root.entries.filter(entry => entry.name.toLowerCase().includes(root.query))
                delegate: ItemDelegate {
                    required property var modelData
                    width: appList.width
                    text: modelData.name
                    onClicked: root.startApp(modelData.desktopId)
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.surface1 }

            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: [{key:"lock",label:"Lock"},{key:"suspend",label:"Sleep"},{key:"logout",label:"Log out"},{key:"shutdown",label:"Power off"}]
                    Button {
                        required property var modelData
                        text: modelData.label
                        onClicked: modelData.key === "shutdown" ? shutdownDialog.open() : root.session(modelData.key)
                    }
                }
            }
        }

        Dialog {
            id: shutdownDialog
            title: "Power off this computer?"
            modal: true
            standardButtons: Dialog.Yes | Dialog.Cancel
            onAccepted: root.session("shutdown")
            Text {
                text: "Your session will end and the computer will shut down."
                color: Theme.text
            }
        }
    }
}
