import QtQuick
import Quickshell

// Clock format in the bar plus system time zone / automatic sync (timedatectl).
Page {
    id: page
    property string zone: ""
    property bool ntp: false
    readonly property string script: Quickshell.shellPath("scripts/datetime.sh")
    readonly property var presets: ["ddd d MMM", "d MMM", "dd/MM", "MM/dd", "ddd d MMM yyyy", "yyyy-MM-dd"]
    readonly property bool custom: presets.indexOf(Conf.bar.dateFormat || presets[0]) < 0

    function refresh() { statusCmd.run([script, "status"]); }

    Cmd {
        id: statusCmd
        onFinished: text => {
            const p = text.trim().split("\t");
            page.zone = p[0] || "";
            page.ntp = p[1] === "yes";
        }
    }
    Cmd { id: actionCmd; onFinished: page.refresh() }
    onVisibleChanged: if (visible) refresh()

    SystemClock { id: preview; precision: SystemClock.Seconds }

    Heading { text: "Date & time" }

    SettingRow {
        label: "Preview"
        hint: "How the clock looks in the bar"
        Text {
            text: Qt.formatDateTime(preview.date, Conf.clockFormat())
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.bold: true
        }
    }
    SettingRow {
        label: "24-hour clock"
        Toggle { checked: Conf.bar.clock24 !== false; onToggled: v => Conf.setSection("bar", "clock24", v) }
    }
    SettingRow {
        label: "Show seconds"
        Toggle { checked: Conf.bar.clockSeconds === true; onToggled: v => Conf.setSection("bar", "clockSeconds", v) }
    }
    SettingRow {
        label: "Show date"
        hint: "Short date before the time"
        Toggle { checked: Conf.bar.showDate !== false; onToggled: v => Conf.setSection("bar", "showDate", v) }
    }
    SettingRow {
        label: "Date format"
        Dropdown {
            width: 300
            model: ["Mon 7 Dec", "7 Dec", "07/12", "12/07", "Mon 7 Dec 2026", "2026-12-07", "Custom"]
            currentIndex: page.custom ? page.presets.length : Math.max(0, page.presets.indexOf(Conf.bar.dateFormat || page.presets[0]))
            onActivated: i => Conf.setSection("bar", "dateFormat", i < page.presets.length ? page.presets[i] : "ddd d MMM")
        }
    }
    SettingRow {
        visible: page.custom
        label: "Custom date format"
        hint: "Qt format: d dd ddd dddd (day), M MM MMM MMMM (month), yy yyyy (year). Press Enter to apply"
        Field {
            width: 300
            text: Conf.bar.dateFormat || ""
            onAccepted: t => { if (t.trim() !== "") Conf.setSection("bar", "dateFormat", t.trim()); }
        }
    }

    Heading { text: "System" }

    SettingRow {
        label: "Automatic time sync"
        hint: "Sets the clock over the network (NTP). Asks for authorisation"
        Toggle { checked: page.ntp; onToggled: v => actionCmd.run([page.script, "ntp", v ? "yes" : "no"]) }
    }
    SettingRow {
        label: "Time zone"
        hint: "Current: " + page.zone + ". Type a zone such as Europe/Rome and press Enter (asks for authorisation)"
        Field {
            width: 300
            placeholder: page.zone
            onAccepted: t => { if (t.trim() !== "") actionCmd.run([page.script, "tz", t.trim()]); }
        }
    }
}
