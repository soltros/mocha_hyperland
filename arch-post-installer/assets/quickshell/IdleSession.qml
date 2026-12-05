pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property bool allowed: DesktopSettings.widgetEnabled("idle_inhibitor")
    readonly property bool active: allowed && remainingSeconds > 0
    property double deadline: 0
    property int remainingSeconds: 0

    onAllowedChanged: if (!allowed) stop()

    function start(minutes) {
        if (!allowed || minutes <= 0)
            return;
        deadline = Date.now() + minutes * 60000;
        updateRemaining();
    }

    function stop() {
        deadline = 0;
        remainingSeconds = 0;
    }

    function updateRemaining() {
        remainingSeconds = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
    }

    Timer {
        interval: 1000
        running: root.active
        repeat: true
        onTriggered: root.updateRemaining()
    }
}
