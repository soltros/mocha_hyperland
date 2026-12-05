import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

BarSection {
    id: root

    required property var barWindow

    interactive: true
    tooltipText: NotificationHistory.unread + " unread · open notification history"
    onClicked: popup.visible = !popup.visible

    BarIcon {
        text: String.fromCodePoint(NotificationHistory.unread ? 0xF0178 : 0xF009C)
        color: NotificationHistory.unread ? Theme.mauve : Theme.overlay0
    }

    Text {
        visible: NotificationHistory.unread > 0
        text: NotificationHistory.unread
        color: Theme.text
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
    }

    BarPopup {
        id: popup

        barWindow: root.barWindow
        widget: root
        implicitWidth: Math.min(370, root.barWindow.width)
        implicitHeight: Math.min(360, 78 + NotificationHistory.entries.length * 74)
        onVisibleChanged: if (visible) NotificationHistory.markRead()

        Connections {
            target: NotificationHistory
            function onEntriesChanged() {
                if (popup.visible)
                    NotificationHistory.markRead();
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            focus: true
            Keys.onEscapePressed: popup.visible = false

            RowLayout {
                Text {
                    Layout.fillWidth: true
                    text: "Recent notifications"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.bold: true
                }

                Button {
                    visible: NotificationHistory.entries.length > 0
                    text: "Clear"
                    onClicked: NotificationHistory.clear()
                }
            }

            Text {
                visible: NotificationHistory.entries.length === 0
                text: "No notifications in this session"
                color: Theme.subtext0
                font.family: Theme.fontFamily
            }

            ListView {
                id: history

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: NotificationHistory.entries.length > 0
                model: NotificationHistory.entries
                clip: true
                spacing: 9
                ScrollBar.vertical: ScrollBar {}

                delegate: Column {
                    required property var modelData
                    width: history.width - 12
                    spacing: 3

                    Text {
                        width: parent.width
                        text: (parent.modelData.app || "Notification") + " · " + Qt.formatTime(parent.modelData.time, "h:mm AP")
                        textFormat: Text.PlainText
                        color: Theme.mauve
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: parent.modelData.summary
                        textFormat: Text.PlainText
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: parent.modelData.body
                        textFormat: Text.PlainText
                        color: Theme.subtext0
                        font.family: Theme.fontFamily
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
