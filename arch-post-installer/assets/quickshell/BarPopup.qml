import QtQuick
import Quickshell

PopupWindow {
    id: root

    required property var barWindow
    required property Item widget

    anchor.window: barWindow
    anchor.rect.x: {
        const position = barWindow.itemPosition(widget);
        return Math.max(0, Math.min(barWindow.width - width, position.x + widget.width * barWindow.barScale / 2 - width / 2));
    }
    anchor.rect.y: barWindow.bottomBar ? -height - 8 : barWindow.height + 8
    color: "transparent"
    grabFocus: true

    Rectangle {
        anchors.fill: parent
        color: Theme.base
        border.color: Theme.surface1
        radius: 12
    }
}
