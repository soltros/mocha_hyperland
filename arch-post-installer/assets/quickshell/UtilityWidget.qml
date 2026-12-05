import QtQuick
import Quickshell.Io

BarSection {
    id: root

    required property string kind
    property string reading: ""
    readonly property bool available: reading.length > 0
    readonly property var commands: ({
        uptime: ["cat", "/proc/uptime"],
        disk: ["df", "-P", "/"],
        brightness: ["brightnessctl", "-m", "info"]
    })
    readonly property var labels: ({ uptime: "System uptime", disk: "Root filesystem used", brightness: "Screen brightness" })
    readonly property var icons: ({ uptime: 0xF0954, disk: 0xF02CA, brightness: 0xF00DF })

    visible: available
    interactive: kind === "brightness"
    tooltipText: labels[kind] + ": " + reading + (kind === "brightness" ? " · scroll to adjust" : "")

    function parse(text) {
        if (kind === "uptime") {
            const minutes = Math.floor(Number.parseFloat(text) / 60);
            if (!Number.isFinite(minutes))
                return "";
            if (minutes >= 1440)
                return Math.floor(minutes / 1440) + "d " + Math.floor(minutes % 1440 / 60) + "h";
            if (minutes >= 60)
                return Math.floor(minutes / 60) + "h " + minutes % 60 + "m";
            return minutes + "m";
        }
        const match = text.match(/\b\d+%/);
        return match ? match[0] : "";
    }

    Process {
        id: sampler

        command: root.commands[root.kind]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.reading = root.parse(text)
        }
    }

    Process {
        id: adjustment
        onExited: if (!sampler.running) sampler.running = true
    }

    Timer {
        interval: root.kind === "brightness" ? 5000 : 30000
        running: true
        repeat: true
        onTriggered: if (!sampler.running) sampler.running = true
    }

    onWheel: wheel => {
        if (kind === "brightness" && wheel.angleDelta.y !== 0 && !adjustment.running) {
            adjustment.command = ["brightnessctl", "-n", "set", wheel.angleDelta.y > 0 ? "+5%" : "5%-"];
            adjustment.running = true;
        }
    }

    BarIcon {
        text: String.fromCodePoint(root.icons[root.kind])
        color: root.kind === "brightness" ? Theme.yellow : root.kind === "disk" ? Theme.teal : Theme.blue
    }

    Text {
        text: root.reading
        color: Theme.text
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
        font.weight: Theme.monoBoldFontWeight
    }
}
