import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

BarSection {
    id: root

    required property var barWindow
    readonly property int minutes: Math.ceil(IdleSession.remainingSeconds / 60)

    interactive: true
    tooltipText: IdleSession.active ? "Idle inhibition active · " + minutes + " min left" : "Keep the session awake"

    onClicked: popup.visible = !popup.visible

    BarIcon {
        text: String.fromCodePoint(IdleSession.active ? 0xF06CA : 0xF0FAB)
        color: IdleSession.active ? Theme.yellow : Theme.overlay0
    }

    Text {
        visible: IdleSession.active
        text: root.minutes + "m"
        color: Theme.text
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
    }

    BarPopup {
        id: popup

        barWindow: root.barWindow
        widget: root
        implicitWidth: 246
        implicitHeight: choices.implicitHeight + 28

        ColumnLayout {
            id: choices
            anchors.fill: parent
            anchors.margins: 14
            spacing: 6
            focus: true
            Keys.onEscapePressed: popup.visible = false

            Text {
                text: IdleSession.active ? "Active · " + root.minutes + " min left" : "Keep the session awake"
                color: Theme.text
                font.family: Theme.fontFamily
                font.bold: true
            }

            Repeater {
                model: [15, 30, 60, 120]

                Button {
                    required property int modelData
                    Layout.fillWidth: true
                    text: modelData + " minutes"
                    onClicked: {
                        IdleSession.start(modelData);
                        popup.visible = false;
                    }
                }
            }

            Button {
                visible: IdleSession.active
                Layout.fillWidth: true
                text: "Turn off"
                onClicked: {
                    IdleSession.stop();
                    popup.visible = false;
                }
            }
        }
    }
}
