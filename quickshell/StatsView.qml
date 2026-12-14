import QtQuick

// CPU, RAM, temperature and network throughput (download / upload).
Row {
    id: root
    spacing: Theme.md
    readonly property bool detail: !Theme.compact || hh.hovered
    readonly property string tip: "CPU " + Stats.cpu + "%   RAM " + Stats.mem + "%   " + Stats.temp + "\u00b0C\n\u2193 " + Stats.speed(Stats.down) + "/s   \u2191 " + Stats.speed(Stats.up) + "/s"
    HoverHandler { id: hh }
    StatsConsumer { active: root.visible }

    component Metric: Text {
        property real warn: 0
        property real crit: 0
        property real raw: 0
        font.family: Theme.font
        font.pixelSize: Theme.barFontSize
        color: crit > 0 && raw >= crit ? Theme.critical : warn > 0 && raw >= warn ? Theme.warning : Theme.text
    }

    Metric { text: "\uf2db " + Stats.cpu + "%"; raw: Stats.cpu; warn: 70; crit: 90 }
    Metric { text: "\uf538 " + Stats.mem + "%"; raw: Stats.mem; warn: 75; crit: 90 }
    Metric {
        visible: Stats.temp > 0
        text: "\uf2c9 " + Stats.temp + "°"
        raw: Stats.temp; warn: 70; crit: 85
    }
    // One compact text: "↓26B ↑10B" (no reserved width, so no empty gap)
    Metric { visible: root.detail; text: "\uf063" + Stats.speed(Stats.down) + " \uf062" + Stats.speed(Stats.up) }
}
