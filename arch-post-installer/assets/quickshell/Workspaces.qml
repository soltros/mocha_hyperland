import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

GridLayout {
    id: root

    required property var screen
    readonly property var workspaceValues: Hyprland.workspaces.values

    property bool compact: false
    readonly property int groupSize: compact ? 3 : 10

    columns: compact ? 1 : 2
    rowSpacing: compact ? 2 : 4
    columnSpacing: 4

    function groupVisible(group) {
        const values = root.workspaceValues;
        for (let i = 0; i < values.length; i++) {
            const workspace = values[i];
            if (workspace.id > 0 && Math.floor((workspace.id - 1) / root.groupSize) === group && workspace.monitor?.name === root.screen?.name) {
                return true;
            }
        }
        return false;
    }

    Repeater {
        model: Math.ceil(20 / root.groupSize)

        delegate: BarSection {
            id: workspaceGroup

            required property int index
            readonly property int group: index

            visible: root.groupVisible(group)
            horizontalPadding: 0
            framed: root.compact
            Layout.fillWidth: root.compact
            spacing: 1
            Layout.alignment: root.compact ? Qt.AlignHCenter : Qt.AlignVCenter
            tooltipText: "Workspaces " + (group * root.groupSize + 1) + "–" + ((group + 1) * root.groupSize)

            Repeater {
                model: Hyprland.workspaces

                delegate: Rectangle {
                    id: workspaceButton

                    required property var modelData
                    readonly property bool onThisMonitor: modelData.monitor?.name === root.screen?.name
                    readonly property bool inThisGroup: modelData.id > 0 && Math.floor((modelData.id - 1) / root.groupSize) === workspaceGroup.group

                    visible: onThisMonitor && inThisGroup
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: Theme.controlHeight - 6
                    radius: height / 2
                    color: workspaceMouse.containsMouse ? Theme.surface0 : "transparent"

                    Rectangle {
                        anchors.centerIn: parent
                        implicitWidth: 8
                        implicitHeight: 8
                        radius: width / 2
                        color: modelData.urgent ? Theme.red : modelData.focused ? Theme.green : modelData.active ? Theme.blue : Theme.overlay0
                    }

                    MouseArea {
                        id: workspaceMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: workspaceButton.modelData.activate()
                    }
                }
            }
        }
    }
}
