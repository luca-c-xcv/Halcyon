pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Weather from wttr.in (location from the IP address unless a city is set in Settings → Widgets).
Singleton {
    id: root

    property bool ok: false
    property string desc: ""
    property string place: ""
    property int code: 113
    property string temp: ""
    property string feels: ""
    property string humidity: ""
    property string wind: ""
    property var days: []

    readonly property bool fahrenheit: Conf.weather.units === "F"
    readonly property string city: String(Conf.weather.city || "").trim()
    readonly property string unit: fahrenheit ? "°F" : "°C"
    readonly property string icon: iconFor(code)
    property bool refreshPending: false

    onCityChanged: debounce.restart()
    onFahrenheitChanged: debounce.restart()

    function iconFor(c) {
        c = Number(c);
        if (c === 113) return "\ue30d";
        if (c === 116) return "\ue302";
        if (c === 119 || c === 122) return "\ue33d";
        if ([143, 248, 260].includes(c)) return "\ue313";
        if ([200, 386, 389, 392, 395].includes(c)) return "\ue31d";
        if ([179, 182, 185, 227, 230, 323, 326, 329, 332, 335, 338, 350, 368, 371, 374, 377].includes(c)) return "\ue31a";
        return "\ue318";
    }

    function refresh() {
        if (proc.running) {
            refreshPending = true;
            return;
        }
        refreshPending = false;
        proc.command = ["curl", "-sf", "--max-time", "10",
            "https://wttr.in/" + encodeURIComponent(city) + "?format=j1"];
        proc.running = true;
    }

    function pick(o, c, f) { return fahrenheit ? o[f] : o[c]; }

    Process {
        id: proc
        onExited: {
            if (root.refreshPending) debounce.restart();
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(this.text);
                    const cur = j.current_condition[0];
                    root.desc = cur.weatherDesc[0].value;
                    root.code = Number(cur.weatherCode);
                    root.temp = root.pick(cur, "temp_C", "temp_F");
                    root.feels = root.pick(cur, "FeelsLikeC", "FeelsLikeF");
                    root.humidity = cur.humidity;
                    root.wind = cur.windspeedKmph;
                    const area = j.nearest_area && j.nearest_area[0];
                    root.place = area ? area.areaName[0].value : "";
                    root.days = j.weather.slice(0, 3).map(d => ({
                        date: d.date,
                        max: root.pick(d, "maxtempC", "maxtempF"),
                        min: root.pick(d, "mintempC", "mintempF"),
                        code: Number(d.hourly[4].weatherCode),
                        desc: d.hourly[4].weatherDesc[0].value
                    }));
                    root.ok = true;
                } catch (e) {
                    root.ok = false;
                }
            }
        }
    }

    Timer {
        interval: 1800000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // City / units changes refetch (debounced while typing).
    Timer {
        id: debounce
        interval: 1500
        onTriggered: root.refresh()
    }
}
