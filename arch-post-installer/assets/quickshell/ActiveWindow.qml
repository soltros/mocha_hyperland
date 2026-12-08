import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

BarSection {
    id: root

    required property var screen
    // Avoid touching the Hyprland singleton under niri; it would try to connect.
    readonly property var hyprMonitor: Niri.available ? null : Hyprland.monitorFor(screen)
    readonly property var focusedNiriWindow: Niri.available
        ? (DesktopSettings.globalWindowTitle
            ? Niri.windows[Niri.focusedWindowId] ?? null
            : Niri.focusedWindowOn(screen.name))
        : null
    readonly property var toplevel: Niri.available ? focusedNiriWindow : Hyprland.activeToplevel
    readonly property string appId: {
        if (toplevel === null)
            return "";
        if (Niri.available)
            return String(toplevel.app_id ?? toplevel.appId ?? "").toLowerCase();
        const ipc = toplevel.lastIpcObject ?? {};
        return String(ipc.class ?? ipc.initialClass ?? toplevel.wayland?.appId ?? "").toLowerCase();
    }
    readonly property bool belongsHere: toplevel !== null
        && (DesktopSettings.globalWindowTitle || (Niri.available ? true : toplevel.monitor === hyprMonitor))
    readonly property string title: belongsHere ? toplevel.title ?? "" : ""
    readonly property int appIcon: DesktopSettings.appIconFor(appId)
    readonly property bool useBraveIcon: appId.includes("brave")
    readonly property real maxWidgetWidth: Math.round(screen.width * 0.22)
    readonly property int iconSlotWidth: 20
    property bool iconOnly: false
    readonly property int titleMaximumWidth: Math.max(0,
        Math.round(maxWidgetWidth - horizontalPadding * 2 - iconSlotWidth - spacing))

    visible: title.length > 0
    clip: true
    Layout.preferredWidth: Math.min(implicitWidth,
        iconOnly ? iconSlotWidth + horizontalPadding * 2 : maxWidgetWidth)
    Layout.maximumWidth: iconOnly ? iconSlotWidth + horizontalPadding * 2 : maxWidgetWidth
    tooltipText: title

    Text {
        visible: !root.useBraveIcon
        Layout.preferredWidth: root.iconSlotWidth
        Layout.minimumWidth: root.iconSlotWidth
        Layout.maximumWidth: root.iconSlotWidth
        text: String.fromCodePoint(root.appIcon)
        color: Theme.mauve
        font.family: "Symbols Nerd Font Mono"
        font.pixelSize: 17
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Image {
        visible: root.useBraveIcon
        source: Qt.resolvedUrl("icons/BraveGlyph.svg")
        sourceSize.width: 20
        sourceSize.height: 20
        Layout.preferredWidth: root.iconSlotWidth
        Layout.minimumWidth: root.iconSlotWidth
        Layout.maximumWidth: root.iconSlotWidth
        Layout.preferredHeight: 20
        fillMode: Image.PreserveAspectFit
        smooth: true
    }

    Text {
        visible: !root.iconOnly
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: Math.min(implicitWidth, root.titleMaximumWidth)
        Layout.maximumWidth: root.titleMaximumWidth
        text: root.title
        color: Theme.text
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: 13
        font.bold: true
    }
}
