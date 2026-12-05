import QtQuick
import Quickshell

PopupWindow {
    id: root

    required property Item target
    required property string text
    required property bool hovered
    readonly property var parentWindow: target.QsWindow.window
    readonly property int padding: 8
    readonly property real maximumWidth: Math.min(420, Math.max(1, (parentWindow?.screen?.width ?? 432) - 12))
    property bool ready: false

    onHoveredChanged: if (!hovered) ready = false
    onTextChanged: if (text.length === 0) ready = false

    Timer {
        interval: 500
        running: root.hovered && root.text.length > 0 && root.parentWindow !== null
        onTriggered: root.ready = true
    }

    visible: ready && hovered && text.length > 0 && parentWindow !== null
    color: "transparent"
    mask: Region {}
    implicitWidth: Math.min(maximumWidth, Math.ceil(metrics.advanceWidth) + 2 * padding)
    implicitHeight: Math.ceil(label.contentHeight) + 2 * padding

    anchor.window: parentWindow
    readonly property var panelPosition: parentWindow?.popupPosition
        ? parentWindow.popupPosition(target, implicitWidth, implicitHeight, 6) : null
    anchor.rect.x: {
        if (panelPosition)
            return panelPosition.x;
        if (!parentWindow)
            return 0;
        const center = parentWindow.mapFromItem(target, target.width / 2, 0).x;
        const edge = Math.max(0, parentWindow.width - implicitWidth);
        return Math.round(Math.max(0, Math.min(edge, center - implicitWidth / 2)));
    }
    anchor.rect.y: panelPosition ? panelPosition.y
        : parentWindow?.bottomBar ? -implicitHeight - 6 : (parentWindow?.height ?? 0) + 6

    TextMetrics {
        id: metrics
        font: label.font
        text: root.text
    }

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: Theme.base
        border.width: 1
        border.color: Theme.surface1

        Text {
            id: label

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.padding
            text: root.text
            textFormat: Text.PlainText
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 6
        }
    }
}
