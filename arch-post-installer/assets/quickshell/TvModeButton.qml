import QtQuick
import Quickshell.Hyprland

BarSection {
    id: root

    visible: TvMode.tvMonitor !== null
    interactive: visible
    tooltipText: TvMode.active ? "TV mode on — click to restore displays" : "TV mode off — click for Steam Big Picture"

    Text {
        text: "TV"
        color: TvMode.active ? Theme.mauve : Theme.subtext0
        font.family: Theme.fontFamily
        font.pixelSize: 11
        font.bold: true
    }

    onClicked: TvMode.toggle()
}
