import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    required property var modelData
    required property var mediaManager
    required property var stats

    readonly property real barScale: DesktopSettings.barScale(modelData)
    readonly property string placement: DesktopSettings.placement(modelData)
    readonly property bool bottomBar: placement === "Bottom"

    visible: placement !== "Hidden"
    screen: modelData
    // The Rectangle below draws the background; painting it here too would
    // double up a translucent color.
    color: "transparent"
    implicitHeight: exclusiveZone
    exclusiveZone: Math.round(Theme.barHeight * barScale)
    // Ask niri to blur the wallpaper behind the translucent bar.
    BackgroundEffect.blurRegion: Niri.available && !Config.transparentBar ? blurRegion : null

    anchors {
        top: !root.bottomBar
        bottom: root.bottomBar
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
        readonly property real legacyRadius: DesktopSettings.option("bar_rounding", 0)
        readonly property real topRadius: edgeRadius("bar_rounding_top")
        readonly property real bottomRadius: edgeRadius("bar_rounding_bottom")

        function edgeRadius(key) {
            const radius = Math.max(0, Math.min(24, DesktopSettings.option(key, legacyRadius)));
            return Math.min(height / 2, radius * root.barScale);
        }

        topLeftRadius: topRadius
        topRightRadius: topRadius
        bottomLeftRadius: bottomRadius
        bottomRightRadius: bottomRadius
        color: Theme.barBackground
        opacity: Math.max(0, Math.min(100, DesktopSettings.option("opacity", 100))) / 100
    }

    readonly property real widgetSpacing: Math.max(0, Math.min(24, DesktopSettings.option("spacing", 4)))
    readonly property var components: ({
        workspaces: Niri.available ? niriWorkspaces : hyprlandWorkspaces,
        window: windowWidget, clock: clockWidget, tv: tvWidget, media: mediaWidget, tray: trayWidget,
        network: networkWidget, bluetooth: bluetoothWidget, status: statusWidget, battery: batteryWidget,
        audio: audioWidget, uptime: uptimeWidget, disk: diskWidget, brightness: brightnessWidget,
        power_profile: powerProfileWidget, microphone: microphoneWidget, vpn: vpnWidget,
        keyboard: keyboardWidget, notifications: notificationsWidget, idle_inhibitor: idleWidget,
        system_updates: systemUpdatesWidget, tailscale: tailscaleWidget
    })

    Component { id: niriWorkspaces; NiriWorkspaces { screen: root.screen } }
    Component { id: hyprlandWorkspaces; Workspaces { screen: root.screen } }
    Component { id: windowWidget; ActiveWindow { screen: root.screen } }
    Component { id: clockWidget; Clock { barWindow: root } }
    Component { id: tvWidget; TvModeButton {} }
    Component { id: mediaWidget; Media { manager: root.mediaManager } }
    Component { id: trayWidget; Tray { hostWindow: root } }
    Component { id: networkWidget; NetworkIndicator {} }
    Component { id: bluetoothWidget; BluetoothIndicator {} }
    Component { id: statusWidget; SystemStatus { stats: root.stats } }
    Component { id: batteryWidget; Battery { stats: root.stats } }
    Component { id: audioWidget; Audio {} }
    Component { id: uptimeWidget; UtilityWidget { kind: "uptime" } }
    Component { id: diskWidget; UtilityWidget { kind: "disk" } }
    Component { id: brightnessWidget; UtilityWidget { kind: "brightness" } }
    Component { id: powerProfileWidget; SessionWidget { kind: "power_profile" } }
    Component { id: microphoneWidget; MicrophoneWidget {} }
    Component { id: vpnWidget; SessionWidget { kind: "vpn" } }
    Component { id: keyboardWidget; SessionWidget { kind: "keyboard" } }
    Component { id: notificationsWidget; NotificationsWidget { barWindow: root } }
    Component { id: idleWidget; IdleWidget { barWindow: root } }
    Component { id: systemUpdatesWidget; SystemUpdatesWidget {} }
    Component { id: tailscaleWidget; TailscaleWidget {} }

    IdleInhibitor {
        window: root
        enabled: root.visible && IdleSession.active
    }

    Item {
        width: parent.width / root.barScale
        height: parent.height / root.barScale
        scale: root.barScale
        transformOrigin: Item.TopLeft

        RowLayout {
            id: barLayout

            anchors.fill: parent
            anchors.leftMargin: 5
            anchors.rightMargin: 5
            spacing: root.widgetSpacing

            PanelZone {
                widgetIds: DesktopSettings.panel[0]
                components: root.components
                barWidth: barLayout.width
                spacing: root.widgetSpacing
            }

            Item { Layout.fillWidth: true }

            PanelZone {
                widgetIds: DesktopSettings.panel[1]
                components: root.components
                barWidth: barLayout.width
                spacing: root.widgetSpacing
            }

            Item { Layout.fillWidth: true }

            PanelZone {
                widgetIds: DesktopSettings.panel[2]
                components: root.components
                barWidth: barLayout.width
                spacing: root.widgetSpacing
            }
        }
    }
}
