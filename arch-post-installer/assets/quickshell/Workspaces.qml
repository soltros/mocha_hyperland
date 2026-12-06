import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

GridLayout {
    id: root

    required property var screen
    readonly property var workspaceValues: Hyprland.workspaces.values
    readonly property bool showAllOutputs: DesktopSettings.globalWorkspaces
    readonly property var visibleWorkspaces: workspaceValues
        .filter(workspace => workspace.id > 0 && (showAllOutputs || workspace.monitor?.name === screen?.name))
        .sort((first, second) => first.id - second.id)

    property bool compact: false

    columns: compact ? 1 : Math.max(1, visibleWorkspaces.length)
    rowSpacing: compact ? 4 : 0
    columnSpacing: compact ? 0 : 4

    Repeater {
        model: root.visibleWorkspaces

        delegate: Rectangle {
            id: workspaceButton

            required property var modelData
            Layout.preferredWidth: root.compact ? Theme.controlHeight - 6 : 18
            Layout.preferredHeight: root.compact ? 18 : Theme.controlHeight - 6
            radius: height / 2
            color: workspaceMouse.containsMouse ? Theme.surface0 : "transparent"

            Rectangle {
                anchors.centerIn: parent
                implicitWidth: 8
                implicitHeight: 8
                radius: width / 2
                color: workspaceButton.modelData.urgent ? Theme.red
                    : workspaceButton.modelData.focused ? Theme.green
                    : workspaceButton.modelData.active ? Theme.blue : Theme.overlay0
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
