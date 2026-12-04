import QtQuick
import Quickshell

Page {
    id: page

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
