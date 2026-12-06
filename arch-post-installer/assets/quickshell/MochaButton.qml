import QtQuick
import QtQuick.Controls

Button {
    id: root

    property bool quiet: false
    property bool iconOnly: false
    implicitHeight: 34
    padding: 10
    palette.button: Theme.surface0
    palette.buttonText: Theme.text

    background: Rectangle {
        radius: 8
        color: root.down ? Theme.blue : root.hovered ? Theme.surface1
            : root.quiet ? "transparent" : Theme.surface0
        border.width: root.quiet ? 0 : 1
        border.color: root.down ? Theme.blue : Theme.surface1
    }

    contentItem: Text {
        text: root.text
        color: root.down ? Theme.base : Theme.text
        font.family: root.iconOnly ? "Symbols Nerd Font Mono" : Theme.fontFamily
        font.pixelSize: root.iconOnly ? 16 : 12
        font.weight: root.down ? Font.DemiBold : Font.Medium
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
