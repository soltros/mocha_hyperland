pragma Singleton

import Quickshell

Singleton {
    id: root

    readonly property bool enabled: DesktopSettings.widgetEnabled("notifications")
    property var entries: []
    readonly property int unread: entries.filter(entry => entry.unread).length

    onEnabledChanged: if (!enabled) clear()

    function remember(notification) {
        if (!enabled || notification.transient || notification.hints?.value !== undefined)
            return;
        const id = notification.id;
        const previous = entries.filter(entry => entry.id !== id);
        const entry = {
            id,
            app: String(notification.appName ?? "").substring(0, 120),
            summary: String(notification.summary ?? "").substring(0, 200),
            body: String(notification.body ?? "").substring(0, 600),
            time: new Date(),
            unread: true
        };
        entries = [entry].concat(previous).slice(0, 50);
    }

    function markRead() {
        if (unread > 0)
            entries = entries.map(entry => Object.assign({}, entry, { unread: false }));
    }

    function clear() {
        entries = [];
    }
}
