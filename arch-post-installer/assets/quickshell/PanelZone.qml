pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

GridLayout {
    id: root

    required property var widgetIds
    required property var components
    required property real barWidth
    required property bool vertical
    property real spacing: 4
    readonly property var visibleWidgetIds: widgetIds.filter(widgetId =>
        widgetId !== "tray" || DesktopSettings.option("tray_mode", 0) !== 2)

    columns: vertical ? 1 : Math.max(1, visibleWidgetIds.length)
    rowSpacing: spacing
    columnSpacing: spacing

    Repeater {
        model: root.visibleWidgetIds

        Loader {
            id: widget

            required property string modelData
            sourceComponent: root.components[modelData] ?? null
            active: DesktopSettings.widgetEnabled(modelData)
            visible: {
                if (!item)
                    return false;
                switch (modelData) {
                case "window": return item.title.length > 0;
                case "tv": return TvMode.allowed && TvMode.tvMonitor !== null;
                case "media": return item.player !== null;
                case "tray": return item.items.length > 0 && DesktopSettings.option("tray_mode", 0) !== 2;
                case "battery":
                case "audio":
                case "brightness":
                case "uptime":
                case "disk":
                case "power_profile":
                case "microphone":
                case "vpn":
                case "keyboard": return item.available;
                default: return true;
                }
            }
            clip: root.vertical
            Layout.fillWidth: root.vertical
            Layout.preferredWidth: visible ? implicitWidth : 0
            Layout.preferredHeight: visible ? implicitHeight : 0
            Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter
            Layout.maximumWidth: root.vertical ? root.barWidth : modelData === "window" ? root.barWidth * 0.23
                : modelData === "media" ? root.barWidth * 0.19 : Number.POSITIVE_INFINITY
        }
    }
}
