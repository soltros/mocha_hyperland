import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    required property var modelData
    required property var mediaManager
    required property var stats

    readonly property real barScale: {
        try {
            const percent = JSON.parse(settingsFile.text()).bar_scales?.[root.screen?.name];
            return typeof percent === "number" ? Math.max(60, Math.min(150, percent)) / 100 : 1;
        } catch (error) {
            return 1;
        }
    }

    FileView {
        id: settingsFile

        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
            + "/hyprland-settings/settings.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    screen: modelData
    // The Rectangle below draws the background; painting it here too would
    // double up a translucent color.
    color: "transparent"
    implicitHeight: exclusiveZone
    exclusiveZone: Math.round(Theme.barHeight * barScale)
    // Ask niri to blur the wallpaper behind the translucent bar.
    BackgroundEffect.blurRegion: Niri.available && !Config.transparentBar ? blurRegion : null

    anchors {
        top: true
        left: true
        right: true
    }

    Region {
        id: blurRegion

        item: background
    }

    Rectangle {
        id: background

        anchors.fill: parent
        visible: !Config.transparentBar
        color: Theme.barBackground
    }

    Item {
        width: parent.width / root.barScale
        height: parent.height / root.barScale
        scale: root.barScale
        transformOrigin: Item.TopLeft

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 5
            anchors.rightMargin: 5
            spacing: 4

            Loader {
                sourceComponent: Niri.available ? niriWorkspaces : hyprlandWorkspaces

                Component {
                    id: niriWorkspaces

                    NiriWorkspaces {
                        screen: root.screen
                    }
                }

                Component {
                    id: hyprlandWorkspaces

                    Workspaces {
                        screen: root.screen
                    }
                }
            }

            ActiveWindow {
                screen: root.screen
            }

            Item {
                Layout.fillWidth: true
            }

            TvModeButton {}

            Media {
                manager: root.mediaManager
            }

            Tray {
                hostWindow: root
            }

            NetworkIndicator {}

            BluetoothIndicator {}

            SystemStatus {
                stats: root.stats
            }

            Battery {
                stats: root.stats
            }

            Audio {}
        }

        Clock {
            barWindow: root
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
