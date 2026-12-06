import QtQuick
import QtQuick.Layouts
import Quickshell.Io

GridLayout {
    id: root

    required property var stats
    property bool vertical: false
    columns: vertical ? 1 : 2
    rowSpacing: 4
    columnSpacing: 4

    Process {
        id: btopProcess

        command: DesktopSettings.terminalCommand(["btop"])
        running: false
    }

    BarSection {
        id: cpuSection
        Layout.minimumWidth: root.vertical ? 0 : 138
        Layout.preferredWidth: root.vertical ? -1 : 138
        Layout.maximumWidth: root.vertical ? Number.POSITIVE_INFINITY : 138
        Layout.fillWidth: root.vertical
        Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter
        interactive: true
        tooltipText: "CPU: " + Math.round(root.stats.cpuPercent) + "%"
            + (root.stats.cpuTemp > 0 ? " · " + Math.round(root.stats.cpuTemp) + "°" : "")
            + (root.stats.cpuFrequency > 0 ? " · " + root.stats.cpuFrequency.toFixed(1) + " GHz" : "")
        onClicked: if (!btopProcess.running) btopProcess.running = true

        BarIcon {
            text: String.fromCodePoint(0xF061A)
            color: Theme.peach
        }

        Text {
            Layout.minimumWidth: 34
            Layout.preferredWidth: 34
            Layout.maximumWidth: 34
            horizontalAlignment: Text.AlignRight
            text: Math.round(root.stats.cpuPercent) + "%"
            color: Theme.text
            font.family: Theme.monoFontFamily
            font.pixelSize: 12
            font.weight: Theme.monoBoldFontWeight
        }

        Text {
            visible: !root.vertical && root.stats.cpuTemp > 0
            Layout.minimumWidth: 30
            Layout.preferredWidth: 30
            Layout.maximumWidth: 30
            horizontalAlignment: Text.AlignRight
            text: Math.round(root.stats.cpuTemp) + "°"
            color: Theme.subtext0
            font.family: Theme.monoFontFamily
            font.pixelSize: 12
            font.weight: Theme.monoFontWeight
        }

        Text {
            visible: !root.vertical && root.stats.cpuFrequency > 0
            Layout.minimumWidth: 30
            Layout.preferredWidth: 30
            Layout.maximumWidth: 30
            horizontalAlignment: Text.AlignRight
            text: root.stats.cpuFrequency.toFixed(1) + "G"
            color: Theme.subtext0
            font.family: Theme.monoFontFamily
            font.pixelSize: 12
            font.weight: Theme.monoFontWeight
        }
    }

    BarSection {
        Layout.fillWidth: root.vertical
        Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter
        interactive: true
        tooltipText: "Memory: " + root.stats.memoryUsed.toFixed(1) + " / " + root.stats.memoryTotal.toFixed(1) + " GiB"
        onClicked: if (!btopProcess.running) btopProcess.running = true

        BarIcon {
            text: String.fromCodePoint(0xF035B)
            color: Theme.mauve
        }

        Text {
            text: Math.round(root.stats.memoryPercent) + "%"
            color: Theme.text
            font.family: Theme.monoFontFamily
            font.pixelSize: 12
            font.weight: Theme.monoBoldFontWeight
        }
    }
}
