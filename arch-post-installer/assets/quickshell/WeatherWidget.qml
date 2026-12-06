import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

BarSection {
    id: root
    required property var barWindow
    property string summary: "Weather unavailable"
    property string details: ""
    property string temperature: "—"
    property bool loading: false
    property int weatherCode: -1
    property bool popupPinned: false

    readonly property string place: (DesktopSettings.values.weather_location || "").trim()
    onPlaceChanged: refresh()

    interactive: true
    tooltipText: place ? place + " · " + summary + " · " + temperature + "° · hover for forecast" : "Set Weather location in Hyprland Settings"
    onClicked: {
        popupPinned = !popupPinned;
        popup.visible = popupPinned;
    }

    function iconFor(code) {
        if (code === 0) return 0xF0599;
        if ([1, 2].includes(code)) return 0xF0595;
        if ([3, 45, 48].includes(code)) return 0xF0591;
        if ([51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82].includes(code)) return 0xF0597;
        if ([71, 73, 75, 77, 85, 86].includes(code)) return 0xF0598;
        if ([95, 96, 99].includes(code)) return 0xF0593;
        return 0xF0595;
    }

    function describe(code) {
        if (code === 0) return "Clear";
        if ([1, 2].includes(code)) return "Mostly clear";
        if ([3].includes(code)) return "Cloudy";
        if ([45, 48].includes(code)) return "Fog";
        if (code >= 51 && code <= 67) return "Rain";
        if (code >= 71 && code <= 86) return "Snow";
        if (code >= 95) return "Thunderstorms";
        return "Showers";
    }

    function refresh() {
        if (place.length && !geo.running && !forecast.running) {
            loading = true;
            geo.command = ["curl", "-fsSL", "--max-time", "8",
                "https://geocoding-api.open-meteo.com/v1/search?count=1&language=en&format=json&name=" + encodeURIComponent(place)];
            geo.running = true;
        }
    }

    Process {
        id: geo
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const location = JSON.parse(text).results?.[0];
                    if (!location) throw new Error("No matching location");
                    forecast.command = ["curl", "-fsSL", "--max-time", "8",
                        "https://api.open-meteo.com/v1/forecast?latitude=" + location.latitude +
                        "&longitude=" + location.longitude + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,weather_code,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=2"];
                    forecast.running = true;
                } catch (error) {
                    root.summary = "Location not found";
                    root.loading = false;
                }
            }
        }
        onExited: code => { if (code !== 0) root.loading = false; }
    }

    Process {
        id: forecast
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    const current = data.current;
                    root.temperature = Math.round(current.temperature_2m).toString();
                    root.weatherCode = current.weather_code;
                    root.summary = root.describe(root.weatherCode);
                    root.details = root.place + " · feels like " + Math.round(current.apparent_temperature) +
                        "° · humidity " + current.relative_humidity_2m + "% · wind " +
                        Math.round(current.wind_speed_10m) + " km/h\nToday " +
                        Math.round(data.daily.temperature_2m_min[0]) + "° / " +
                        Math.round(data.daily.temperature_2m_max[0]) + "° · " +
                        root.describe(data.daily.weather_code[0]) + "\nTomorrow " +
                        Math.round(data.daily.temperature_2m_min[1]) + "° / " +
                        Math.round(data.daily.temperature_2m_max[1]) + "° · " +
                        root.describe(data.daily.weather_code[1]);
                } catch (error) {
                    root.summary = "Weather unavailable";
                }
                root.loading = false;
            }
        }
        onExited: code => { if (code !== 0) root.loading = false; }
    }

    Timer {
        interval: 1800000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
    Component.onCompleted: root.refresh()

    BarIcon {
        text: String.fromCodePoint(root.iconFor(root.weatherCode))
        color: Theme.blue
    }
    Text {
        visible: !QsWindow.window?.verticalBar
        text: root.temperature + "°"
        color: Theme.text
        font.family: Theme.monoFontFamily
        font.pixelSize: 12
    }

    BarPopup {
        id: popup
        barWindow: root.barWindow
        widget: root
        implicitWidth: 300
        implicitHeight: 142
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 6
            Text {
                text: root.loading ? "Loading forecast…" : root.place || "Weather location not configured"
                color: Theme.mauve
                font.family: Theme.fontFamily
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: root.loading ? "" : (root.temperature === "—" ? root.summary : root.summary + " · " + root.temperature + "°")
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 18
            }
            Text {
                Layout.fillWidth: true
                text: root.details
                color: Theme.subtext0
                font.family: Theme.fontFamily
                wrapMode: Text.Wrap
                font.pixelSize: 11
            }
            Text {
                text: "Weather data by Open-Meteo"
                color: Theme.overlay0
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
            HoverHandler {
                id: cardHover
                onHoveredChanged: if (hovered) closeTimer.stop(); else closeTimer.restart()
            }
        }
    }
    HoverHandler {
        id: rootHover
        onHoveredChanged: {
            if (hovered) popup.visible = true;
            else closeTimer.restart();
        }
    }
    Timer {
        id: closeTimer
        interval: 250
        onTriggered: if (!root.popupPinned && !rootHover.hovered && !cardHover.hovered) popup.visible = false
    }
}
