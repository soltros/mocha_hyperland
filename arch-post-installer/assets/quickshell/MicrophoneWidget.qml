import QtQuick
import Quickshell.Services.Pipewire

BarSection {
    id: root

    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool available: source !== null && source.ready && source.audio !== null
    readonly property bool muted: available && source.audio.muted

    visible: available
    interactive: available
    tooltipText: available ? ((source.description || source.name || "Microphone")
        + (muted ? " · muted" : " · unmuted") + " · click to toggle mute") : "No default microphone"

    PwObjectTracker {
        objects: root.source ? [root.source] : []
    }

    onClicked: if (available) source.audio.muted = !muted

    BarIcon {
        text: String.fromCodePoint(root.muted ? 0xF036D : 0xF036C)
        color: root.muted ? Theme.red : Theme.teal
    }
}
