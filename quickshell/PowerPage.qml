import QtQuick
import Quickshell
import Quickshell.Services.UPower

Page {
    id: page

    readonly property var profiles: [
        { label: "Power saver", value: PowerProfile.PowerSaver },
        { label: "Balanced", value: PowerProfile.Balanced },
        { label: "Performance", value: PowerProfile.Performance }
    ]

    readonly property var lidActions: [
        { l: "Do nothing", v: "nothing" }, { l: "Lock", v: "lock" }, { l: "Suspend", v: "suspend" },
        { l: "Hibernate", v: "hibernate" }, { l: "Shut down", v: "poweroff" }
    ]
    readonly property var buttonActions: [
        { l: "Do nothing", v: "nothing" }, { l: "Power menu", v: "menu" }, { l: "Lock", v: "lock" },
        { l: "Suspend", v: "suspend" }, { l: "Shut down", v: "poweroff" }
    ]
    readonly property var profileChoices: [
        { l: "Power saver", v: "saver" }, { l: "Balanced", v: "balanced" }, { l: "Performance", v: "performance" }
    ]
    readonly property var criticalActions: [
        { l: "Suspend", v: "suspend" }, { l: "Hibernate", v: "hibernate" }, { l: "Shut down", v: "poweroff" }
    ]

    function labels(list) { return list.map(x => x.l); }
    function indexOfValue(list, v) { return Math.max(0, list.findIndex(x => x.v === v)); }
    function setPower(key, value) { Conf.setSection("power", key, value); }

    // Lid / power-button binds live in qs-settings.conf, so Hyprland has to reload when they are switched on or off.
    function setBinds(key, value) {
        setPower(key, value);
        reloadTimer.restart();
    }
    Timer { id: reloadTimer; interval: 1500; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }

    component ActionRow: SettingRow {
        id: ar
        property var choices: page.lidActions
        property string key: ""
        property bool binds: false
        Dropdown {
            width: 220
            model: page.labels(ar.choices)
            currentIndex: page.indexOfValue(ar.choices, Conf.power[ar.key])
            onActivated: i => page.setPower(ar.key, ar.choices[i].v)
        }
    }

    function minutesLabel(v) { return v <= 0 ? "never" : v + " min"; }

    Heading { text: "Power profile" }

    Row {
        spacing: 8
        topPadding: 4

        Repeater {
            model: page.profiles
            Btn {
                required property var modelData
                visible: modelData.value !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                label: modelData.label
                primary: PowerProfiles.profile === modelData.value
                onClicked: PowerProfiles.profile = modelData.value
            }
        }
    }

    Heading { text: "Idle behaviour" }

    Text {
        width: parent.width
        text: "Written to " + Conf.dir + "/hypridle.conf (hypridle is restarted). 0 disables a step."
        wrapMode: Text.WordWrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }

    SettingRow {
        label: "Lock screen after"
        Slider {
            width: 300
            from: 0; to: 60; stepSize: 1
            showValue: true; suffix: " min"
            value: Conf.idle.lock
            onCommitted: v => Conf.setIdle("lock", v)
        }
    }

    SettingRow {
        label: "Turn screens off after"
        Slider {
            width: 300
            from: 0; to: 60; stepSize: 1
            showValue: true; suffix: " min"
            value: Conf.idle.dpms
            onCommitted: v => Conf.setIdle("dpms", v)
        }
    }

    SettingRow {
        label: "Suspend after"
        Slider {
            width: 300
            from: 0; to: 180; stepSize: 5
            showValue: true; suffix: " min"
            value: Conf.idle.suspend
            onCommitted: v => Conf.setIdle("suspend", v)
        }
    }

    Heading { text: "Lid" }

    SettingRow {
        label: "Handle the lid in Quickshell"
        hint: "Off = the system (logind) decides. On = the actions below; Quickshell holds a logind inhibitor and Hyprland reloads"
        Toggle { checked: Conf.power.lidManage === true; onToggled: v => page.setBinds("lidManage", v) }
    }
    ActionRow { label: "Close lid on battery"; key: "lidBattery"; visible: Conf.power.lidManage === true }
    ActionRow { label: "Close lid on AC power"; key: "lidAc"; visible: Conf.power.lidManage === true }
    ActionRow {
        label: "Close lid with an external monitor"
        hint: "\"Docked\": at least one non-laptop screen is connected"
        key: "lidDocked"
        visible: Conf.power.lidManage === true
    }
    SettingRow {
        label: "Docked: turn off only the laptop screen"
        hint: "Closing the lid with \"Do nothing\" or \"Lock\" disables the laptop display; opening it (or unplugging the monitor) restores it"
        visible: Conf.power.lidManage === true
        Toggle { checked: Conf.power.dockedScreenOff !== false; onToggled: v => page.setPower("dockedScreenOff", v) }
    }
    SettingRow {
        label: "Lock when the lid closes"
        hint: "In addition to the action above (except shut down)"
        visible: Conf.power.lidManage === true
        Toggle { checked: Conf.power.lidLock !== false; onToggled: v => page.setPower("lidLock", v) }
    }

    Heading { text: "Power button" }

    SettingRow {
        label: "Handle the power button in Quickshell"
        Toggle { checked: Conf.power.buttonManage === true; onToggled: v => page.setBinds("buttonManage", v) }
    }
    ActionRow { label: "Pressing the power button"; key: "button"; choices: page.buttonActions; visible: Conf.power.buttonManage === true }

    Heading { text: "On battery" }

    SettingRow {
        label: "Automatic power profile"
        hint: "Switches when the charger is plugged or unplugged"
        Toggle { checked: Conf.power.autoProfile === true; onToggled: v => page.setPower("autoProfile", v) }
    }
    ActionRow { label: "Profile on battery"; key: "profileBattery"; choices: page.profileChoices; visible: Conf.power.autoProfile === true }
    ActionRow { label: "Profile on AC power"; key: "profileAc"; choices: page.profileChoices; visible: Conf.power.autoProfile === true }
    SettingRow {
        label: "Limit brightness on battery"
        hint: "Lowers the screen to the level below when unplugged and restores it when plugged in"
        Toggle { checked: Conf.power.dimBattery === true; onToggled: v => page.setPower("dimBattery", v) }
    }
    SettingRow {
        label: "Brightness limit"
        visible: Conf.power.dimBattery === true
        Slider {
            width: 300
            from: 10; to: 100; stepSize: 5
            showValue: true; suffix: " %"
            value: Conf.power.dimLevel
            onCommitted: v => page.setPower("dimLevel", v)
        }
    }

    Heading { text: "Low battery" }

    SettingRow {
        label: "Warn at"
        hint: "Notification while discharging, 0 = off"
        Slider {
            width: 300
            from: 0; to: 50; stepSize: 1
            showValue: true; suffix: " %"
            value: Conf.power.lowWarn
            onCommitted: v => page.setPower("lowWarn", v)
        }
    }
    SettingRow {
        label: "Critical at"
        hint: "Runs the action after a 30 s warning unless the charger is plugged in, 0 = off"
        Slider {
            width: 300
            from: 0; to: 20; stepSize: 1
            showValue: true; suffix: " %"
            value: Conf.power.lowCrit
            onCommitted: v => page.setPower("lowCrit", v)
        }
    }
    ActionRow { label: "Critical action"; key: "lowAction"; choices: page.criticalActions; visible: Conf.power.lowCrit > 0 }

    Heading { text: "Battery" }

    Text {
        readonly property var dev: UPower.displayDevice
        text: dev && dev.isLaptopBattery && dev.isPresent
            ? Math.round(dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage) + "% charged"
            : "No battery"
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.muted
    }
}
