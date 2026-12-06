pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

BarSection {
    id: root

    required property var hostWindow
    readonly property var items: SystemTray.items.values
    property int mode: DesktopSettings.option("tray_mode", 0)
    property bool drawerOpen: false
    property bool collapsed: false

    function iconSource(icon) {
        if (!icon)
            return "";
        if (icon.startsWith("/") || /^[A-Za-z][A-Za-z0-9+.-]*:/.test(icon))
            return icon;
        return Quickshell.iconPath(icon, true);
    }

    visible: items.length > 0 && mode !== 2
    interactive: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            collapsed = !collapsed;
        else if (mode === 1 && !collapsed)
            drawerOpen = !drawerOpen;
    }
    horizontalPadding: 6
    spacing: 1
    tooltipText: collapsed ? "System tray · right-click to expand"
        : mode === 1 ? "System tray · click to open · right-click to collapse" : "System tray · right-click to collapse"

    implicitHeight: compactBar ? trayGrid.implicitHeight + 4 : Theme.controlHeight

    GridLayout {
        id: trayGrid

        visible: root.mode === 0 && !root.collapsed
        Layout.preferredWidth: visible ? implicitWidth : 0
        Layout.preferredHeight: visible ? implicitHeight : 0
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
                    source: root.iconSource(trayButton.modelData.icon)
                }

                MouseArea {
                    id: trayMouse

                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: mouse => {
                        const item = trayButton.modelData;
                        if (mouse.button === Qt.RightButton) {
                            root.collapsed = !root.collapsed;
                        } else if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                        } else if (item.onlyMenu) {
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

    BarIcon {
        visible: root.mode === 1 && !root.collapsed
        text: String.fromCodePoint(0xF0131)
        color: Theme.text
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            width: 14
            height: 14
            radius: 7
            color: Theme.blue
            Text {
                anchors.centerIn: parent
                text: String(root.items.length)
                color: Theme.base
                font.pixelSize: 9
            }
        }
    }

    BarIcon {
        id: collapsedIndicator
        visible: root.collapsed
        text: String.fromCodePoint(0xF0142)
        color: Theme.blue
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: root.collapsed = false
        }
    }

    BarPopup {
        id: drawer
        barWindow: root.hostWindow
        widget: root
        visible: root.mode === 1 && root.visible && root.drawerOpen
        implicitWidth: 240
        implicitHeight: Math.min(320, trayFlow.implicitHeight + 28)
        onVisibleChanged: if (!visible) root.drawerOpen = false

        Flow {
            id: trayFlow
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8
            Repeater {
                model: root.items
                delegate: Rectangle {
                    required property var modelData
                    width: 44
                    height: 44
                    radius: 8
                    color: trayItemMouse.containsMouse ? Theme.surface1 : "transparent"
                    IconImage {
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        source: root.iconSource(modelData.icon)
                    }
                    MouseArea {
                        id: trayItemMouse
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        hoverEnabled: true
                        onClicked: mouse => {
                            const item = parent.modelData;
                            if (mouse.button === Qt.MiddleButton) {
                                item.secondaryActivate();
                            } else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                                item.display(drawer, 0, parent.height);
                            } else {
                                item.activate();
                                root.drawerOpen = false;
                            }
                        }
                    }
                }
            }
        }
    }
}
