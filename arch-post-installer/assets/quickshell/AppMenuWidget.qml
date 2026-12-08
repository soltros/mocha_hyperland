pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io

BarSection {
    id: root
    required property var barWindow

    property var entries: []
    property string query: ""
    property string activeCategory: "All apps"
    property string launchError: ""

    function toggleMenu() {
        popup.visible = !popup.visible;
        if (popup.visible && !apps.running && entries.length === 0)
            apps.running = true;
        if (popup.visible)
            search.forceActiveFocus();
    }

    Connections {
        target: DesktopSettings

        function onAppMenuToggleSerialChanged() {
            root.toggleMenu();
        }
    }

    interactive: true
    framed: false
    horizontalPadding: 4
    tooltipText: "Applications and session"
    onClicked: root.toggleMenu()

    readonly property var categories: [
        { label: "All apps", icon: 0xF0415 },
        { label: "Internet", icon: 0xF059F },
        { label: "Development", icon: 0xF0A1E },
        { label: "Office", icon: 0xF03E9 },
        { label: "Graphics", icon: 0xF03E7 },
        { label: "Multimedia", icon: 0xF040A },
        { label: "Games", icon: 0xF040B },
        { label: "Utilities", icon: 0xF0486 },
        { label: "System", icon: 0xF0493 }
    ]

    readonly property var filteredEntries: entries.filter(entry => {
        const matchesQuery = entry.name.toLowerCase().includes(query.trim().toLowerCase());
        return matchesQuery && (activeCategory === "All apps" || query.trim().length > 0
            || categoryFor(entry.categories) === activeCategory);
    })

    function categoryFor(categoriesText) {
        const value = (categoriesText || "").toLowerCase();
        if (value.includes("network") || value.includes("webbrowser")) return "Internet";
        if (value.includes("development") || value.includes("ide")) return "Development";
        if (value.includes("office")) return "Office";
        if (value.includes("graphics") || value.includes("photography")) return "Graphics";
        if (value.includes("audio") || value.includes("video") || value.includes("multimedia")) return "Multimedia";
        if (value.includes("game")) return "Games";
        if (value.includes("settings") || value.includes("system") || value.includes("administration")) return "System";
        return "Utilities";
    }

    Process {
        id: apps
        command: ["sh", "-c", "for f in /usr/share/applications/*.desktop /var/lib/flatpak/exports/share/applications/*.desktop \"$HOME\"/.local/share/applications/*.desktop \"$HOME\"/.local/share/flatpak/exports/share/applications/*.desktop; do [ -f \"$f\" ] || continue; awk -F= 'BEGIN{inside=0;n=\"\";cat=\"\";icon=\"\";no=0} /^\\[Desktop Entry\\]/{inside=1;next} /^\\[/{inside=0} inside && $1==\"Name\" && n==\"\"{n=substr($0,6)} inside && $1==\"Categories\"{cat=substr($0,12)} inside && $1==\"Icon\"{icon=substr($0,6)} inside && $1==\"NoDisplay\" && $2==\"true\"{no=1} END{if(n!=\"\"&&!no)print n \"\\t\" FILENAME \"\\t\" cat \"\\t\" icon}' \"$f\"; done"]
        stdout: StdioCollector {
            onStreamFinished: root.entries = text.trim().split("\n").filter(Boolean).map(line => {
                const fields = line.split("\t");
                const desktopFile = fields[1] || "";
                const desktopId = desktopFile.split("/").pop().replace(/\.desktop$/, "");
                const iconIdentity = [desktopId, fields[2] || "", fields.slice(3).join("\t"), fields[0] || ""].join(" ").toLowerCase();
                return {
                    name: fields[0] || "Application",
                    desktopId: desktopId,
                    categories: fields[2] || "",
                    iconGlyph: DesktopSettings.appIconFor(iconIdentity),
                    braveIcon: iconIdentity.includes("brave")
                };
            }).sort((a, b) => a.name.localeCompare(b.name));
        }
        onExited: code => {
            if (code !== 0)
                root.launchError = "Could not read installed applications";
        }
    }

    Process {
        id: launch
        stderr: StdioCollector { id: launchErrors }
        onExited: code => {
            if (code !== 0)
                root.launchError = launchErrors.text.trim() || "Application could not be launched";
        }
    }

    function startApp(desktopId) {
        if (!desktopId)
            return;
        launchError = "";
        launch.command = ["gtk-launch", desktopId];
        launch.running = true;
        popup.visible = false;
    }

    function session(actionName) {
        const commands = ({
            lock: ["loginctl", "lock-session"],
            logout: ["hyprctl", "dispatch", "exit"],
            suspend: ["systemctl", "suspend"],
            shutdown: ["systemctl", "poweroff"]
        });
        if (!commands[actionName])
            return;
        launchError = "";
        launch.command = commands[actionName];
        launch.running = true;
        popup.visible = false;
    }

    // The launcher trigger mirrors the bar's small workspace-dot motif.
    Grid {
        columns: 3
        rows: 3
        spacing: 2
        Repeater {
            model: 9
            Rectangle {
                required property int index
                width: 4
                height: 4
                radius: 2
                color: index === 4 ? Theme.mauve : Theme.blue
            }
        }
    }

    BarPopup {
        id: popup
        barWindow: root.barWindow
        widget: root
        implicitWidth: 590
        implicitHeight: 540

        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 14

            ColumnLayout {
                Layout.preferredWidth: 146
                Layout.fillHeight: true
                spacing: 9

                Text {
                    text: "MOCHA"
                    color: Theme.mauve
                    font.family: Theme.monoFontFamily
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 1.5
                }
                Text {
                    text: "Applications"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 19
                    font.bold: true
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.surface1 }

                Repeater {
                    model: root.categories
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: 9
                        color: root.activeCategory === modelData.label ? Theme.surface1
                            : categoryMouse.containsMouse ? Theme.mantle : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 9
                            anchors.rightMargin: 8
                            spacing: 9
                            Text {
                                text: String.fromCodePoint(modelData.icon)
                                color: root.activeCategory === modelData.label ? Theme.mauve : Theme.subtext0
                                font.family: "Symbols Nerd Font Mono"
                                font.pixelSize: 15
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.label
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                        }
                        MouseArea {
                            id: categoryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activeCategory = modelData.label
                        }
                    }
                }
                Item { Layout.fillHeight: true }
                Text {
                    text: "Powered by your desktop"
                    color: Theme.overlay0
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }

            Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Theme.surface1 }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: root.query.trim().length ? "Search results" : root.activeCategory
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 18
                        font.bold: true
                    }
                    Text {
                        text: String(root.filteredEntries.length)
                        color: Theme.overlay0
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 11
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    radius: 10
                    color: Theme.surface0
                    border.width: search.activeFocus ? 1 : 0
                    border.color: Theme.blue
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 8
                        Text {
                            text: String.fromCodePoint(0xF0349)
                            color: Theme.blue
                            font.family: "Symbols Nerd Font Mono"
                            font.pixelSize: 16
                        }
                        TextField {
                            id: search
                            Layout.fillWidth: true
                            placeholderText: "Search applications"
                            placeholderTextColor: Theme.overlay0
                            color: Theme.text
                            selectedTextColor: Theme.base
                            selectionColor: Theme.mauve
                            background: null
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            onTextChanged: root.query = text
                            Keys.onEscapePressed: popup.visible = false
                            Keys.onReturnPressed: if (root.filteredEntries.length)
                                root.startApp(root.filteredEntries[0].desktopId)
                        }
                        Text {
                            text: "ESC"
                            color: Theme.overlay0
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 9
                        }
                    }
                }

                ListView {
                    id: appList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 3
                    model: root.filteredEntries
                    delegate: Rectangle {
                        required property var modelData
                        width: appList.width
                        height: 48
                        radius: 9
                        color: appMouse.containsMouse ? Theme.surface0 : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 10
                            spacing: 10
                            Rectangle {
                                Layout.preferredWidth: 34
                                Layout.preferredHeight: 34
                                radius: 9
                                color: Theme.mantle
                                Image {
                                    visible: modelData.braveIcon
                                    anchors.centerIn: parent
                                    source: Qt.resolvedUrl("icons/BraveGlyph.svg")
                                    sourceSize.width: 22
                                    sourceSize.height: 22
                                    width: 22
                                    height: 22
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                }
                                Text {
                                    visible: !modelData.braveIcon
                                    anchors.centerIn: parent
                                    text: String.fromCodePoint(modelData.iconGlyph)
                                    color: Theme.mauve
                                    font.family: "Symbols Nerd Font Mono"
                                    font.pixelSize: 20
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: root.categoryFor(modelData.categories)
                                    color: Theme.overlay0
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                            }
                            Text {
                                text: String.fromCodePoint(0xF0142)
                                color: appMouse.containsMouse ? Theme.mauve : "transparent"
                                font.family: "Symbols Nerd Font Mono"
                                font.pixelSize: 14
                            }
                        }
                        MouseArea {
                            id: appMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.startApp(modelData.desktopId)
                        }
                    }
                }

                Text {
                    visible: root.filteredEntries.length === 0
                    Layout.fillWidth: true
                    text: apps.running ? "Loading applications…" : "No matching applications"
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.surface1 }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Item { Layout.fillWidth: true }
                    Repeater {
                        model: [
                            { key: "lock", label: "Lock", icon: 0xF033E },
                            { key: "suspend", label: "Sleep", icon: 0xF04B2 },
                            { key: "logout", label: "Log out", icon: 0xF0343 },
                            { key: "shutdown", label: "Power off", icon: 0xF0902 }
                        ]
                        delegate: MochaButton {
                            required property var modelData
                            iconOnly: true
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 34
                            text: String.fromCodePoint(modelData.icon)
                            Accessible.name: modelData.label
                            ToolTip.visible: hovered
                            ToolTip.text: modelData.label
                            onClicked: modelData.key === "shutdown" ? shutdownDialog.open()
                                : root.session(modelData.key)
                        }
                    }
                    Item { Layout.fillWidth: true }
                }
                Text {
                    visible: root.launchError.length > 0
                    Layout.fillWidth: true
                    text: root.launchError
                    color: Theme.red
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }
        }

        Dialog {
            id: shutdownDialog
            title: "Power off this computer?"
            modal: true
            width: 380
            palette.button: Theme.surface0
            palette.buttonText: Theme.text
            background: Rectangle {
                color: Theme.base
                border.color: Theme.surface1
                radius: 12
            }
            contentItem: Text {
                text: "Your session will end and the computer will shut down."
                color: Theme.text
                font.family: Theme.fontFamily
                wrapMode: Text.Wrap
            }
            footer: RowLayout {
                MochaButton {
                    text: "Cancel"
                    quiet: true
                    onClicked: shutdownDialog.reject()
                }
                MochaButton {
                    text: "Power off"
                    onClicked: shutdownDialog.accept()
                }
            }
            onAccepted: root.session("shutdown")
        }
    }
}
