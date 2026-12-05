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
    readonly property bool rightBar: placement === "Right"
    readonly property bool verticalBar: placement === "Left" || rightBar
    readonly property real dockInset: 5
    readonly property real dockPadding: 6

    function popupPosition(target, popupWidth, popupHeight, gap) {
        const center = mapFromItem(target, target.width / 2, target.height / 2);
        if (verticalBar) {
            const y = Math.max(0, Math.min(height - popupHeight, center.y - popupHeight / 2));
            return Qt.point(rightBar ? -popupWidth - gap : width + gap, y);
        }
        const x = Math.max(0, Math.min(width - popupWidth, center.x - popupWidth / 2));
        return Qt.point(x, bottomBar ? -popupHeight - gap : height + gap);
    }

    visible: placement !== "Hidden"
    screen: modelData
    // The Rectangle below draws the background; painting it here too would
    // double up a translucent color.
    color: "transparent"
    implicitWidth: verticalBar ? exclusiveZone : 0
    implicitHeight: verticalBar ? 0 : exclusiveZone
    exclusiveZone: DesktopSettings.panelThickness(modelData)
    // Ask niri to blur the wallpaper behind the translucent bar.
    BackgroundEffect.blurRegion: Niri.available && !Config.transparentBar ? blurRegion : null

    anchors {
        top: root.verticalBar || !root.bottomBar
        bottom: root.verticalBar || root.bottomBar
        left: !root.verticalBar || !root.rightBar
        right: !root.verticalBar || root.rightBar
    }

    Region {
        id: blurRegion

        item: background
    }

    Rectangle {
        id: background

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.verticalBar ? root.dockInset * root.barScale : 0
        anchors.rightMargin: anchors.leftMargin
        height: root.verticalBar ? Math.min(parent.height, (viewport.height + 2 * root.dockPadding) * root.barScale) : parent.height
        visible: !Config.transparentBar
        readonly property real defaultRadius: root.verticalBar ? 15 : DesktopSettings.option("bar_rounding", 0)
        readonly property real topRadius: edgeRadius("bar_rounding_top")
        readonly property real bottomRadius: edgeRadius("bar_rounding_bottom")

        function edgeRadius(key) {
            const radius = Math.max(0, Math.min(24, DesktopSettings.option(key, defaultRadius)));
            return Math.min(width / 2, height / 2, radius * root.barScale);
        }

        topLeftRadius: topRadius
        topRightRadius: topRadius
        bottomLeftRadius: bottomRadius
        bottomRightRadius: bottomRadius
        color: Theme.barBackground
        border.width: root.verticalBar ? 1 : 0
        border.color: Theme.sectionBorder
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
    Component { id: hyprlandWorkspaces; Workspaces { screen: root.screen; compact: root.verticalBar } }
    Component { id: windowWidget; ActiveWindow { screen: root.screen; iconOnly: root.verticalBar; titleMaximumWidth: Math.round(root.screen.width * 0.23) } }
    Component { id: clockWidget; Clock { barWindow: root } }
    Component { id: tvWidget; TvModeButton {} }
    Component { id: mediaWidget; Media { manager: root.mediaManager; iconOnly: root.verticalBar } }
    Component { id: trayWidget; Tray { hostWindow: root } }
    Component { id: networkWidget; NetworkIndicator {} }
    Component { id: bluetoothWidget; BluetoothIndicator {} }
    Component { id: statusWidget; SystemStatus { stats: root.stats; vertical: root.verticalBar } }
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

        Flickable {
            id: viewport

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - (root.verticalBar ? 2 * (root.dockInset + root.dockPadding) : 10))
            height: root.verticalBar ? Math.min(Math.max(0, parent.height - 2 * root.dockPadding), barLayout.implicitHeight) : parent.height
            clip: root.verticalBar
            interactive: root.verticalBar && contentHeight > height
            contentWidth: width
            contentHeight: root.verticalBar ? Math.max(height, barLayout.implicitHeight) : height
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds

            GridLayout {
                id: barLayout

                width: viewport.width
                height: viewport.contentHeight
                columns: root.verticalBar ? 1 : 5
                rowSpacing: root.widgetSpacing
                columnSpacing: root.widgetSpacing

                PanelZone {
                    id: startZone
                    widgetIds: DesktopSettings.panel[0]
                    components: root.components
                    barWidth: barLayout.width
                    vertical: root.verticalBar
                    Layout.fillWidth: root.verticalBar
                    Layout.alignment: root.verticalBar ? Qt.AlignHCenter : Qt.AlignVCenter
                    spacing: root.widgetSpacing
                }

                Rectangle {
                    visible: !root.verticalBar || (startZone.implicitHeight > 0 && centerZone.implicitHeight > 0)
                    Layout.fillWidth: !root.verticalBar
                    Layout.preferredHeight: root.verticalBar ? 1 : 0
                    Layout.preferredWidth: root.verticalBar ? 30 : 0
                    Layout.alignment: Qt.AlignHCenter
                    color: root.verticalBar ? Theme.surface1 : "transparent"
                }

                PanelZone {
                    id: centerZone
                    widgetIds: DesktopSettings.panel[1]
                    components: root.components
                    barWidth: barLayout.width
                    vertical: root.verticalBar
                    Layout.fillWidth: root.verticalBar
                    Layout.alignment: root.verticalBar ? Qt.AlignHCenter : Qt.AlignVCenter
                    spacing: root.widgetSpacing
                }

                Rectangle {
                    visible: !root.verticalBar || (endZone.implicitHeight > 0 && (centerZone.implicitHeight > 0 || startZone.implicitHeight > 0))
                    Layout.fillWidth: !root.verticalBar
                    Layout.preferredHeight: root.verticalBar ? 1 : 0
                    Layout.preferredWidth: root.verticalBar ? 30 : 0
                    Layout.alignment: Qt.AlignHCenter
                    color: root.verticalBar ? Theme.surface1 : "transparent"
                }

                PanelZone {
                    id: endZone
                    widgetIds: DesktopSettings.panel[2]
                    components: root.components
                    barWidth: barLayout.width
                    vertical: root.verticalBar
                    Layout.fillWidth: root.verticalBar
                    Layout.alignment: root.verticalBar ? Qt.AlignHCenter : Qt.AlignVCenter
                    spacing: root.widgetSpacing
                }
            }
        }
    }
}
