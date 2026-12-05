import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

RowLayout {
    id: root

    required property var barWindow

    readonly property bool showDate: DesktopSettings.option("clock_date", 1) !== 0
    readonly property bool showSeconds: DesktopSettings.option("clock_seconds", 0) !== 0
    readonly property bool use24Hour: DesktopSettings.option("clock_24h", 0) !== 0

    spacing: 0

    SystemClock {
        id: clock
        precision: root.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    BarSection {
        id: clockSection

        Layout.fillWidth: compactBar
        implicitHeight: compactBar ? clockContent.implicitHeight + 8 : Theme.controlHeight
        interactive: true
        tooltipText: "Open calendar · " + Qt.formatDateTime(clock.date, "dddd, MMMM d, yyyy")
        onClicked: calendar.visible = !calendar.visible

        GridLayout {
            id: clockContent

            columns: clockSection.compactBar ? 1 : 3
            rowSpacing: 2
            columnSpacing: 9

            Text {
                visible: root.showDate
                Layout.row: clockSection.compactBar ? 1 : 0
                Layout.column: 0
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, clockSection.compactBar ? "MMM d" : "ddd, MMM d")
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: clockSection.compactBar ? 10 : 12
                font.bold: true
            }

            Rectangle {
                visible: root.showDate && !clockSection.compactBar
                Layout.row: 0
                Layout.column: 1
                Layout.preferredWidth: 1
                Layout.preferredHeight: 14
                color: Theme.surface1
            }

            Text {
                Layout.row: 0
                Layout.column: clockSection.compactBar ? 0 : 2
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, (root.use24Hour ? "HH:mm" : "h:mm")
                    + (root.showSeconds ? ":ss" : "") + (root.use24Hour ? "" : " AP"))
                color: Theme.mauve
                font.family: Theme.monoFontFamily
                font.pixelSize: clockSection.compactBar && root.showSeconds && !root.use24Hour ? 10 : 12
                font.weight: Theme.monoBoldFontWeight
            }
        }
    }

    PopupWindow {
        id: calendar

        anchor.window: root.barWindow
        readonly property point position: root.barWindow.popupPosition(root, width, height, 8)
        anchor.rect.x: position.x
        anchor.rect.y: position.y
        implicitWidth: 320
        implicitHeight: 370
        color: "transparent"
        grabFocus: true
        property date viewDate: new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
        property date selectedDate: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
        readonly property int firstDayOffset: (new Date(viewDate.getFullYear(), viewDate.getMonth(), 1).getDay() + 6) % 7
        readonly property int daysInMonth: new Date(viewDate.getFullYear(), viewDate.getMonth() + 1, 0).getDate()

        function shiftMonth(delta) {
            viewDate = new Date(viewDate.getFullYear(), viewDate.getMonth() + delta, 1)
        }

        function sameDay(a, b) {
            return a.getFullYear() === b.getFullYear()
                && a.getMonth() === b.getMonth()
                && a.getDate() === b.getDate()
        }

        onVisibleChanged: {
            if (visible) {
                viewDate = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
                selectedDate = new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.base
            radius: 10
            border.width: 1
            border.color: Theme.surface1
            focus: true
            Keys.onEscapePressed: calendar.visible = false

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

            RowLayout {
                spacing: 8

                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 8
                    color: previousHover.containsMouse ? Theme.surface0 : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: Theme.text
                        font.pixelSize: 23
                    }

                    MouseArea {
                        id: previousHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: calendar.shiftMonth(-1)
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: Qt.formatDate(calendar.viewDate, "MMMM yyyy")
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                }

                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 8
                    color: nextHover.containsMouse ? Theme.surface0 : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "›"
                        color: Theme.text
                        font.pixelSize: 23
                    }

                    MouseArea {
                        id: nextHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: calendar.shiftMonth(1)
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 7
                rowSpacing: 4
                columnSpacing: 4

                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]

                    Text {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        text: modelData
                        color: Theme.overlay0
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Repeater {
                    model: 42

                    Rectangle {
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        property int dayNumber: index - calendar.firstDayOffset + 1
                        property bool inMonth: dayNumber > 0 && dayNumber <= calendar.daysInMonth
                        property date cellDate: new Date(calendar.viewDate.getFullYear(), calendar.viewDate.getMonth(), dayNumber)
                        property bool isToday: inMonth && calendar.sameDay(cellDate, clock.date)
                        property bool isSelected: inMonth && calendar.sameDay(cellDate, calendar.selectedDate)
                        radius: 8
                        color: isSelected ? Theme.blue : isToday ? Theme.surface0 : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: parent.inMonth ? parent.dayNumber : ""
                            color: parent.isSelected ? Theme.base : parent.inMonth ? Theme.text : "transparent"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: parent.isToday || parent.isSelected
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: parent.inMonth
                            hoverEnabled: true
                            onClicked: calendar.selectedDate = parent.cellDate
                            onEntered: if (!parent.isSelected) parent.color = Theme.surface1
                            onExited: parent.color = parent.isSelected ? Theme.blue : parent.isToday ? Theme.surface0 : "transparent"
                        }
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: Qt.formatDate(calendar.selectedDate, "dddd, MMMM d")
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                Text {
                    text: "Today"
                    color: Theme.blue
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.bold: true

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: {
                            calendar.viewDate = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
                            calendar.selectedDate = new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
                        }
                    }
                }
            }
            }
        }
    }
}
