import QtQuick
import Quickshell

PopupWindow {
    id: root

    required property var barWindow
    required property Item widget

    anchor.window: barWindow
    readonly property point position: barWindow.popupPosition(widget, width, height, 8)
    anchor.rect.x: position.x
    anchor.rect.y: position.y
    color: "transparent"
    grabFocus: true

    Rectangle {
        anchors.fill: parent
        color: Theme.base
        border.color: Theme.surface1
        radius: 12
    }
}
