import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire

BarSection {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool available: sink !== null && sink.audio !== null && sink.ready

    readonly property bool muted: available && sink.audio.muted
    readonly property real volume: available ? sink.audio.volume : 0

    visible: available
    interactive: true
    tooltipText: available ? sink.description + " — click to open PipeMixer; scroll to change volume" : ""

    Process {
        id: mixerProcess

        command: DesktopSettings.terminalCommand(["pipemixer"])
        running: false
    }

    BarIcon {
        text: {
            if (root.muted)
                return String.fromCodePoint(0xF075F);
            if (root.volume === 0)
                return String.fromCodePoint(0xF0581);
            if (root.volume < 0.34)
                return String.fromCodePoint(0xF057F);
            if (root.volume < 0.67)
                return String.fromCodePoint(0xF0580);
            return String.fromCodePoint(0xF057E);
        }
        color: root.muted ? Theme.red : Theme.teal
    }

    Text {
        text: root.available ? Math.round(root.volume * 100) + "%" : ""
        color: Theme.text
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
        font.weight: Theme.monoBoldFontWeight
    }

    onClicked: if (!mixerProcess.running) mixerProcess.running = true

    onWheel: wheel => {
        if (!root.available)
            return;
        const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
        root.sink.audio.volume = Math.max(0, Math.min(1.5, root.sink.audio.volume + step));
    }
}
