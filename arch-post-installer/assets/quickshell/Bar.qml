pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    // Variants supplies this role to bound delegates only when it is declared.
    required property var modelData
    required property var screenData
    required property var panelData
    required property string panelPosition
    required property int stackIndex
    required property real stackOffset
    required property var mediaManager
    required property var stats

    readonly property real barScale: DesktopSettings.barScale(screenData)
    readonly property string placement: panelPosition
    readonly property bool bottomBar: placement === "Bottom"
    readonly property bool rightBar: placement === "Right"
    readonly property bool verticalBar: placement === "Left" || rightBar
    readonly property real panelThickness: Math.round((Number(panelData.thickness) || Theme.barHeight) * barScale)
    readonly property real panelLength: Math.max(20, Math.min(100, Number(panelData.length) || 100)) / 100
    readonly property string hideBehavior: panelData.hide_behavior || "Always visible"
    readonly property bool automaticHide: hideBehavior !== "Always visible"
    property bool pointerInside: false
    property bool activeWindowOverlaps: false
    readonly property bool panelShown: !automaticHide || pointerInside
        || (hideBehavior === "Intellihide" && !activeWindowOverlaps)
    readonly property real dockInset: 5
    readonly property real dockPadding: 6

    function refreshIntellihide(text) {
        try {
            const parts = text.split("\n__MOCHA_MONITORS__\n");
            const window = JSON.parse(parts[0]);
            const monitors = JSON.parse(parts[1]);
            const monitor = monitors.find(item => item.name === screenData.name);
            if (!monitor || !window.at || !window.size || window.monitor !== monitor.id) {
                activeWindowOverlaps = false;
                return;
            }
            const scale = monitor.scale || 1;
            const width = monitor.width / scale;
            const height = monitor.height / scale;
            const left = window.at[0] - monitor.x;
            const top = window.at[1] - monitor.y;
            const right = left + window.size[0];
            const bottom = top + window.size[1];
            const thickness = panelThickness;
            const length = (verticalBar ? height : width) * panelLength;
            const segmentStart = ((verticalBar ? height : width) - length) / 2;
            const segmentEnd = segmentStart + length;
            let overlaps = false;
            if (placement === "Top" || placement === "Bottom") {
                const along = right > segmentStart && left < segmentEnd;
                overlaps = along && (placement === "Top" ? top <= thickness && bottom > 0
                    : bottom >= height - thickness && top < height);
            } else {
                const along = bottom > segmentStart && top < segmentEnd;
                overlaps = along && (placement === "Left" ? left <= thickness && right > 0
                    : right >= width - thickness && left < width);
            }
            activeWindowOverlaps = overlaps;
        } catch (error) {
            activeWindowOverlaps = false;
        }
    }

    function popupPosition(target, popupWidth, popupHeight, gap) {
        const center = mapFromItem(target, target.width / 2, target.height / 2);
        if (verticalBar) {
            const y = Math.max(0, Math.min(height - popupHeight, center.y - popupHeight / 2));
            return Qt.point(rightBar ? -popupWidth - gap : width + gap, y);
        }
        const x = Math.max(0, Math.min(width - popupWidth, center.x - popupWidth / 2));
        return Qt.point(x, bottomBar ? -popupHeight - gap : height + gap);
    }

    visible: true
    screen: screenData
    // The Rectangle below draws the background; painting it here too would
    // double up a translucent color.
    color: "transparent"
    implicitWidth: verticalBar ? (panelShown ? panelThickness : 2) : 0
    implicitHeight: verticalBar ? 0 : (panelShown ? panelThickness : 2)
    exclusiveZone: panelShown && !automaticHide ? stackOffset + panelThickness : 0
    // Ask niri to blur the wallpaper behind the translucent bar.
    BackgroundEffect.blurRegion: Niri.available && !Config.transparentBar ? blurRegion : null

    anchors {
        top: root.verticalBar || !root.bottomBar
        bottom: root.verticalBar || root.bottomBar
        left: !root.verticalBar || !root.rightBar
        right: !root.verticalBar || root.rightBar
    }

    margins {
        top: !root.verticalBar && !root.bottomBar ? root.stackOffset : 0
        bottom: !root.verticalBar && root.bottomBar ? root.stackOffset : 0
        left: root.verticalBar && !root.rightBar ? root.stackOffset : 0
        right: root.verticalBar && root.rightBar ? root.stackOffset : 0
    }

    Item {
        id: revealArea
        anchors.centerIn: parent
        width: root.verticalBar ? 2 : parent.width * root.panelLength
        height: root.verticalBar ? parent.height * root.panelLength : 2

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    root.pointerInside = true;
                    hideTimer.stop();
                } else {
                    hideTimer.restart();
                }
            }
        }
    }

    Timer {
        id: hideTimer
        interval: 350
        onTriggered: root.pointerInside = false
    }

    Process {
        id: activeWindowSampler
        command: ["sh", "-c", "hyprctl -j activewindow; printf '\\n__MOCHA_MONITORS__\\n'; hyprctl -j monitors"]
        stdout: StdioCollector { onStreamFinished: root.refreshIntellihide(text) }
    }

    Timer {
        interval: 500
        running: root.hideBehavior === "Intellihide" && !Niri.available
        repeat: true
        onTriggered: if (!activeWindowSampler.running) activeWindowSampler.running = true
    }

    Region {
        id: blurRegion

        item: background
    }

    Rectangle {
        id: background

        anchors.centerIn: parent
            width: root.verticalBar ? Math.max(2, parent.width - 2 * root.dockInset * root.barScale)
                : parent.width * root.panelLength
        height: root.verticalBar ? (root.panelShown ? parent.height * root.panelLength : 2)
            : (root.panelShown ? parent.height : 2)
        visible: true
        color: Config.transparentBar ? "transparent" : Theme.barBackground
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
        border.width: root.verticalBar && !Config.transparentBar ? 1 : 0
        border.color: Theme.sectionBorder
        opacity: Math.max(0, Math.min(100, DesktopSettings.option("opacity", 100))) / 100

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    root.pointerInside = true;
                    hideTimer.stop();
                } else {
                    hideTimer.restart();
                }
            }
        }
    }

    readonly property real widgetSpacing: Math.max(0, Math.min(24, DesktopSettings.option("spacing", 4)))
    readonly property var components: ({
        workspaces: Niri.available ? niriWorkspaces : hyprlandWorkspaces,
        window: windowWidget, clock: clockWidget, tv: tvWidget, media: mediaWidget, tray: trayWidget,
        network: networkWidget, bluetooth: bluetoothWidget, status: statusWidget, battery: batteryWidget,
        audio: audioWidget, uptime: uptimeWidget, disk: diskWidget, brightness: brightnessWidget,
        power_profile: powerProfileWidget, microphone: microphoneWidget, vpn: vpnWidget,
        keyboard: keyboardWidget, notifications: notificationsWidget, idle_inhibitor: idleWidget,
        system_updates: systemUpdatesWidget, tailscale: tailscaleWidget,
        app_menu: appMenuWidget, clipboard: clipboardWidget, weather: weatherWidget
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
    Component { id: powerProfileWidget; SessionWidget { kind: "power_profile"; barWindow: root } }
    Component { id: microphoneWidget; MicrophoneWidget {} }
    Component { id: vpnWidget; SessionWidget { kind: "vpn"; barWindow: root } }
    Component { id: keyboardWidget; SessionWidget { kind: "keyboard"; barWindow: root } }
    Component { id: notificationsWidget; NotificationsWidget { barWindow: root } }
    Component { id: idleWidget; IdleWidget { barWindow: root } }
    Component { id: systemUpdatesWidget; SystemUpdatesWidget {} }
    Component { id: tailscaleWidget; TailscaleWidget { barWindow: root } }
    Component { id: appMenuWidget; AppMenuWidget { barWindow: root } }
    Component { id: clipboardWidget; ClipboardWidget { barWindow: root } }
    Component { id: weatherWidget; WeatherWidget { barWindow: root } }

    IdleInhibitor {
        window: root
        enabled: root.visible && IdleSession.active
    }

    Item {
        width: parent.width / root.barScale
        height: parent.height / root.barScale
        scale: root.barScale
        transformOrigin: Item.TopLeft
        visible: root.panelShown

        Flickable {
            id: viewport

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: root.verticalBar ? Math.max(0, parent.width - 2 * (root.dockInset + root.dockPadding))
                : Math.max(0, parent.width * root.panelLength - 10)
            height: root.verticalBar ? Math.min(Math.max(0, parent.height * root.panelLength - 2 * root.dockPadding), barLayout.implicitHeight) : parent.height
            clip: true
            interactive: root.verticalBar ? contentHeight > height : contentWidth > width
            contentWidth: root.verticalBar ? width : Math.max(width, horizontalLayout.implicitWidth)
            contentHeight: root.verticalBar ? Math.max(height, barLayout.implicitHeight) : height
            flickableDirection: root.verticalBar ? Flickable.VerticalFlick : Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds

            Item {
                id: horizontalLayout

                visible: !root.verticalBar
                width: viewport.width
                height: viewport.height
                implicitWidth: startZone.implicitWidth + centerZone.implicitWidth + endZone.implicitWidth
                    + root.widgetSpacing * 2

                PanelZone {
                    id: startZone
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    widgetIds: root.panelData.widgets[0]
                    components: root.components
                    barWidth: horizontalLayout.width
                    vertical: false
                    spacing: root.widgetSpacing
                }

                PanelZone {
                    id: centerZone
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    widgetIds: root.panelData.widgets[1]
                    components: root.components
                    barWidth: horizontalLayout.width
                    vertical: false
                    spacing: root.widgetSpacing
                }

                PanelZone {
                    id: endZone
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    widgetIds: root.panelData.widgets[2]
                    components: root.components
                    barWidth: horizontalLayout.width
                    vertical: false
                    spacing: root.widgetSpacing
                }
            }

            GridLayout {
                id: barLayout

                visible: root.verticalBar
                width: root.verticalBar ? viewport.width : Math.max(viewport.width, implicitWidth)
                height: viewport.contentHeight
                columns: root.verticalBar ? 1 : 5
                rowSpacing: root.widgetSpacing
                columnSpacing: root.widgetSpacing

                PanelZone {
                    id: verticalStartZone
                    widgetIds: root.panelData.widgets[0]
                    components: root.components
                    barWidth: barLayout.width
                    vertical: root.verticalBar
                    Layout.fillWidth: root.verticalBar
                    Layout.alignment: root.verticalBar ? Qt.AlignHCenter : Qt.AlignVCenter
                    spacing: root.widgetSpacing
                }

                Rectangle {
                    visible: root.verticalBar && verticalStartZone.implicitHeight > 0 && verticalCenterZone.implicitHeight > 0
                    Layout.fillWidth: !root.verticalBar
                    Layout.preferredHeight: root.verticalBar ? 1 : 0
                    Layout.preferredWidth: root.verticalBar ? 30 : 0
                    Layout.alignment: Qt.AlignHCenter
                    color: root.verticalBar ? Theme.surface1 : "transparent"
                }

                PanelZone {
                    id: verticalCenterZone
                    widgetIds: root.panelData.widgets[1]
                    components: root.components
                    barWidth: barLayout.width
                    vertical: root.verticalBar
                    Layout.fillWidth: root.verticalBar
                    Layout.alignment: root.verticalBar ? Qt.AlignHCenter : (Qt.AlignHCenter | Qt.AlignVCenter)
                    spacing: root.widgetSpacing
                }

                Rectangle {
                    visible: root.verticalBar && verticalEndZone.implicitHeight > 0
                        && (verticalCenterZone.implicitHeight > 0 || verticalStartZone.implicitHeight > 0)
                    Layout.fillWidth: !root.verticalBar
                    Layout.preferredHeight: root.verticalBar ? 1 : 0
                    Layout.preferredWidth: root.verticalBar ? 30 : 0
                    Layout.alignment: Qt.AlignHCenter
                    color: root.verticalBar ? Theme.surface1 : "transparent"
                }

                PanelZone {
                    id: verticalEndZone
                    widgetIds: root.panelData.widgets[2]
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
