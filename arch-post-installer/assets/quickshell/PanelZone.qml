pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root

    required property var widgetIds
    required property var components
    required property real barWidth

    visible: implicitWidth > 0

    Repeater {
        model: root.widgetIds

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
                case "tray": return item.items.length > 0;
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
            Layout.maximumWidth: modelData === "window" ? root.barWidth * 0.23
                : modelData === "media" ? root.barWidth * 0.19 : Number.POSITIVE_INFINITY
        }
    }
}
