import QtQuick
import Quickshell.Services.UPower

Text {
    readonly property var dev: UPower.displayDevice
    // UPower percentage may be 0-1 or 0-100 depending on version; normalise
    readonly property real pct: dev ? (dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage) : 0
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging
        || dev.state === UPowerDeviceState.FullyCharged)

    signal clicked()

    readonly property string tip: {
        let t = Math.round(pct) + "%" + (charging ? " - charging" : " - on battery");
        const s = !dev ? 0 : charging ? dev.timeToFull : dev.timeToEmpty;
        if (s > 0) t += "\n" + Math.floor(s / 3600) + "h " + Math.round((s % 3600) / 60) + "m " + (charging ? "to full" : "remaining");
        return t;
    }

    visible: dev !== null && dev.isLaptopBattery && dev.isPresent

    readonly property bool detail: !Theme.compact || hh.hovered || pct <= 15
    HoverHandler { id: hh }

    text: (charging ? "\uf0e7" : pct > 85 ? "\uf240" : pct > 60 ? "\uf241"
        : pct > 35 ? "\uf242" : pct > 15 ? "\uf243" : "\uf244") + (detail ? "  " + Math.round(pct) + "%" : "")
    font.family: Theme.font
    font.pixelSize: Theme.barFontSize
    color: charging ? Theme.accent : pct <= 15 ? Theme.critical : pct <= 30 ? Theme.warning : Theme.text

    MouseArea {
        anchors { fill: parent; margins: -3 }
        onClicked: parent.clicked()
    }
}
