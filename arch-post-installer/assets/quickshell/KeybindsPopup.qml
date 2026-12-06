pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    property bool shown: false

    function toggle() {
        shown = !shown;
    }

    IpcHandler {
        target: "keybinds"

        function toggle(): void {
            root.toggle();
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: popup

            required property var modelData
            screen: modelData
            visible: root.shown
            color: "transparent"
            exclusiveZone: 0
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "hyprshell-keybinds"
            mask: Region {
                item: card
                radius: card.radius
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                id: card

                anchors.centerIn: parent
                width: Math.min(760, parent.width - 48)
                height: Math.min(650, parent.height - 48)
                radius: 18
                color: Theme.base
                border.width: 1
                border.color: Theme.surface1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 28
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true

                        ColumnLayout {
                            spacing: 2

                            Text {
                                text: "Keyboard shortcuts"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 23
                                font.bold: true
                            }

                            Text {
                                text: "Hyprland · Catppuccin Mocha"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "SUPER + ]  to close"
                            color: Theme.overlay0
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 11
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.surface1 }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 2
                        columnSpacing: 28
                        rowSpacing: 8

                        Repeater {
                            model: [
                                { key: "SUPER + ENTER", action: "Open preferred terminal" },
                                { key: "SUPER + SPACE", action: "Open app launcher" },
                                { key: "CTRL + SUPER + SPACE", action: "Open applications menu" },
                                { key: "SUPER + E", action: "Open file manager" },
                                { key: "SUPER + Q", action: "Close focused window" },
                                { key: "SUPER + M", action: "Log out of Hyprland" },
                                { key: "SUPER + L", action: "Lock screen" },
                                { key: "SUPER + SHIFT + L", action: "Lock and suspend" },
                                { key: "SUPER + W", action: "Change tiled window split direction" },
                                { key: "SUPER + V", action: "Toggle floating window" },
                                { key: "SUPER + F", action: "Toggle fullscreen" },
                                { key: "SUPER + ARROWS", action: "Focus window by direction" },
                                { key: "SUPER + 1…0", action: "Switch workspace 1…10" },
                                { key: "SUPER + SHIFT + 1…0", action: "Move window to workspace" },
                                { key: "SUPER + SHIFT + ← / →", action: "Move window to other monitor" },
                                { key: "SUPER + F12", action: "Toggle TV mode + Steam Big Picture" },
                                { key: "PRINT SCREEN", action: "Select, annotate, and save a region" },
                                { key: "SUPER + ]", action: "Show or hide this help" },
                                { key: "SUPER + DRAG", action: "Move window with mouse" },
                                { key: "SUPER + RIGHT DRAG", action: "Resize window with mouse" },
                                { key: "SUPER + ALT + LEFT DRAG", action: "Resize window (trackpad-friendly)" },
                                { key: "VOLUME KEYS", action: "Change volume or mute" },
                                { key: "BRIGHTNESS KEYS", action: "Change display brightness" }
                            ]

                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 12

                                Text {
                                    Layout.preferredWidth: 225
                                    text: modelData.key
                                    color: Theme.mauve
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.action
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                }
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.surface1 }

                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: "TV mode: " + (TvMode.active ? "ON" : "OFF") + "  ·  Super + F12"
                        color: TvMode.active ? Theme.green : Theme.subtext0
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
