import QtQuick
import Quickshell
import Quickshell.Io

Page {
    id: page
    property int currentGapsIn: 6
    property int currentGapsOut: 8

    function readGap(text, key) {
        try {
            const value = JSON.parse(text).custom.split(" ").map(Number);
            if (value.length !== 4 || value.some(v => !Number.isInteger(v) || v < 0))
                throw new Error("invalid gap value");
            if (key === "in") currentGapsIn = value[0];
            else currentGapsOut = value[0];
        } catch (e) {
            console.error("Could not read Hyprland gaps_" + key + ": " + e);
        }
    }

    Process {
        command: ["hyprctl", "-j", "getoption", "general:gaps_in"]
        running: true
        stdout: StdioCollector { onStreamFinished: page.readGap(this.text, "in") }
    }
    Process {
        command: ["hyprctl", "-j", "getoption", "general:gaps_out"]
        running: true
        stdout: StdioCollector { onStreamFinished: page.readGap(this.text, "out") }
    }

    Heading { text: "Bar widgets" }

    SettingRow {
        label: "System stats"
        hint: "CPU, RAM, temperature and network speed (download / upload)"
        Toggle { checked: Conf.widgets.stats !== false; onToggled: v => Conf.setSection("widgets", "stats", v) }
    }
    SettingRow {
        label: "Media controls"
        hint: "Shown only while a media player is running"
        Toggle { checked: Conf.widgets.media !== false; onToggled: v => Conf.setSection("widgets", "media", v) }
    }
    SettingRow {
        label: "Weather"
        hint: "Fetched from wttr.in every 30 minutes"
        Toggle { checked: Conf.widgets.weather !== false; onToggled: v => Conf.setSection("widgets", "weather", v) }
    }

    Heading { text: "Weather" }

    SettingRow {
        label: "Location"
        hint: "City name. Leave empty to detect it from your IP address."
        Field {
            width: 240
            text: Conf.weather.city
            placeholder: "Automatic"
            onAccepted: t => { Conf.setSection("weather", "city", t.trim()); Weather.refresh(); }
        }
    }
    SettingRow {
        label: "Units"
        Row {
            spacing: 8
            Btn { label: "°C"; primary: !Weather.fahrenheit; onClicked: Conf.setSection("weather", "units", "C") }
            Btn { label: "°F"; primary: Weather.fahrenheit; onClicked: Conf.setSection("weather", "units", "F") }
        }
    }
    SettingRow {
        label: Weather.ok ? Weather.place + ": " + Weather.temp + Weather.unit + ", " + Weather.desc
                          : "Weather unavailable"
        hint: Weather.ok ? "" : "No network, or wttr.in could not find the location."
        Btn { label: "Refresh"; onClicked: Weather.refresh() }
    }

    Heading { text: "Night light" }

    SettingRow {
        label: "Enabled"
        hint: "Uses hyprsunset (install it if the toggle does nothing)"
        Toggle { checked: Ui.night; onToggled: v => Ui.night = v }
    }
    SettingRow {
        label: "Colour temperature"
        hint: "Lower is warmer"
        Slider {
            width: 300
            from: 2500; to: 6500; stepSize: 100
            showValue: true
            suffix: " K"
            value: Conf.night.temp
            onCommitted: v => Ui.setNightTemp(Math.round(v))
        }
    }

    Heading { text: "Idle" }

    SettingRow {
        label: "Keep awake"
        hint: "Prevents locking, screen off and suspend while on"
        Toggle { checked: Ui.caffeine; onToggled: v => Ui.caffeine = v }
    }

    Heading { text: "Window gaps" }

    SettingRow {
        label: "Default inner gaps"
        hint: "Space between windows; changing this sets the same gap on all sides"
        Slider {
            width: 300
            from: 0; to: 100; stepSize: 1
            showValue: true; suffix: " px"
            value: Conf.gaps.in !== undefined ? Conf.gaps.in : page.currentGapsIn
            onCommitted: v => Conf.setGap("in", v)
        }
    }
    SettingRow {
        label: "Default outer gaps"
        hint: "Space at workspace edges; workspace shortcuts can override these defaults"
        Slider {
            width: 300
            from: 0; to: 100; stepSize: 1
            showValue: true; suffix: " px"
            value: Conf.gaps.out !== undefined ? Conf.gaps.out : page.currentGapsOut
            onCommitted: v => Conf.setGap("out", v)
        }
    }

    Heading { text: "Effects" }

    SettingRow {
        label: "Animations"
        Toggle { checked: Conf.ui.animations !== false; onToggled: v => Conf.setUi("animations", v) }
    }
    SettingRow {
        label: "Window blur"
        Toggle { checked: Conf.ui.blur !== false; onToggled: v => Conf.setUi("blur", v) }
    }
}
