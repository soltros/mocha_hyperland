import QtQuick
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root

    default property alias content: contentRow.data
    property alias spacing: contentRow.spacing
    property string tooltipText: ""
    property bool framed: true
    readonly property bool compactBar: QsWindow.window?.verticalBar === true
    property int horizontalPadding: compactBar ? 4 : 10
    property bool interactive: false
    property int acceptedButtons: Qt.LeftButton
    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitWidth: contentRow.implicitWidth + horizontalPadding * 2
    implicitHeight: Theme.controlHeight
    // Fully rounded ends.
    radius: height / 2
    color: root.framed ? Theme.sectionBackground : "transparent"
    border.width: root.framed ? 1 : 0
    border.color: Theme.sectionBorder

    RowLayout {
        id: contentRow

        anchors.centerIn: parent
        spacing: root.compactBar ? 3 : 5
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        acceptedButtons: root.acceptedButtons
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => root.clicked(mouse)
        onWheel: wheel => root.wheel(wheel)
    }

    HoverHandler {
        id: hoverHandler
    }

    BarTooltip {
        target: root
        text: root.tooltipText
        hovered: hoverHandler.hovered && root.visible
    }
}
