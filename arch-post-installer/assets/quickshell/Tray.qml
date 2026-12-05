import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray
import Quickshell.Widgets

BarSection {
    id: root

    required property var hostWindow
    readonly property var items: SystemTray.items.values

    visible: items.length > 0
    horizontalPadding: 6
    spacing: 1
    tooltipText: "System tray"

    implicitHeight: compactBar ? trayGrid.implicitHeight + 4 : Theme.controlHeight

    GridLayout {
        id: trayGrid

        columns: root.compactBar ? 2 : Math.max(1, root.items.length)
        rowSpacing: 1
        columnSpacing: 1

        Repeater {
            model: SystemTray.items

            delegate: Rectangle {
                id: trayButton

                required property var modelData

                Layout.preferredWidth: 26
                Layout.preferredHeight: Theme.controlHeight - 4
                radius: 5
                color: trayMouse.containsMouse ? Theme.surface1 : "transparent"

                IconImage {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: trayButton.modelData.icon
                }

                MouseArea {
                    id: trayMouse

                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: mouse => {
                        const item = trayButton.modelData;
                        if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                        } else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                            const point = root.hostWindow.itemPosition(trayButton);
                            const x = root.hostWindow.verticalBar ? (root.hostWindow.rightBar ? -6 : root.hostWindow.width + 6) : point.x;
                            const y = root.hostWindow.verticalBar ? point.y : point.y + trayButton.height * root.hostWindow.barScale;
                            item.display(root.hostWindow, x, y);
                        } else {
                            item.activate();
                        }
                    }

                    onWheel: wheel => trayButton.modelData.scroll(wheel.angleDelta.y, false)
                }
            }
        }
    }
}
