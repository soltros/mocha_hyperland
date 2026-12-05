import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications

Scope {
    id: root

    readonly property bool quiet: DesktopSettings.option("quiet", 0) !== 0
    onQuietChanged: if (quiet) close(false)

    property var activeNotification: null
    property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null

    function focusedScreenName() {
        if (Niri.available)
            return Niri.focusedOutput;
        const monitor = Hyprland.focusedMonitor;
        return monitor !== null ? monitor.name : "";
    }

    function focusedScreen() {
        const preferred = DesktopSettings.values.notification_output;
        const screen = Quickshell.screens.find(output => output.name === preferred);
        if (screen)
            return screen;
        const name = focusedScreenName();
        for (let i = 0; i < Quickshell.screens.length; i++) {
            if (Quickshell.screens[i].name === name)
                return Quickshell.screens[i];
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }

    function receive(notification) {
        NotificationHistory.remember(notification);
        if (quiet) {
            notification.dismiss();
            return;
        }
        if (activeNotification !== null && activeNotification !== notification)
            activeNotification.dismiss();

        notification.tracked = true;
        targetScreen = focusedScreen();
        activeNotification = notification;
        popup.restartTimeout();
    }

    function close(expired) {
        const notification = activeNotification;
        activeNotification = null;
        if (notification === null)
            return;
        if (expired)
            notification.expire();
        else
            notification.dismiss();
    }

    NotificationServer {
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: notification => root.receive(notification)
    }

    NotificationPopup {
        id: popup

        screen: root.targetScreen
        notification: root.activeNotification
        onDismissRequested: root.close(false)
        onExpireRequested: root.close(true)
        onClosedExternally: root.activeNotification = null
    }
}
