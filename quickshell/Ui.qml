pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Runtime state shared by the bar, panels and Settings (not persisted).
Singleton {
    id: root

    property bool caffeine: false
    property bool night: false
    // Ticks every 30 s so relative times ("5m ago") refresh.
    property date now: new Date()

    function toggleNight() { night = !night; }

    function relative(ms) {
        const m = Math.floor((now.getTime() - ms) / 60000);
        if (m < 1) return "now";
        if (m < 60) return m + "m";
        const h = Math.floor(m / 60);
        return h < 24 ? h + "h" : Math.floor(h / 24) + "d";
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Process {
        id: sunset
        running: root.night
        command: ["hyprsunset", "-t", String(Conf.night.temp)]
    }

    // Changing the temperature restarts hyprsunset so the new value takes effect.
    function setNightTemp(kelvin) {
        Conf.setSection("night", "temp", kelvin);
        if (night) restart.restart();
    }

    Timer {
        id: restart
        interval: 400
        onTriggered: { root.night = false; back.start(); }
    }
    Timer {
        id: back
        interval: 400
        onTriggered: root.night = true
    }
}
