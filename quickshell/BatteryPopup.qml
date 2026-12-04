import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower

// Battery details opened from the bar (time left, power profile) plus low-battery warnings.
PanelWindow {
    id: popup
    property bool open: false

    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev !== null && dev.isLaptopBattery && dev.isPresent
    readonly property real pct: dev ? (dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage) : 0
    readonly property bool charging: dev !== null && dev.state === UPowerDeviceState.Charging
    readonly property bool full: dev !== null && dev.state === UPowerDeviceState.FullyCharged
    readonly property bool discharging: dev !== null && dev.state === UPowerDeviceState.Discharging

    // One warning per threshold per discharge cycle.
    property int warned: 100

    function duration(sec) {
        if (!sec || sec <= 0) return "";
        const h = Math.floor(sec / 3600), m = Math.round((sec % 3600) / 60);
        return h > 0 ? h + " h " + m + " min" : m + " min";
    }

    readonly property string timeText: {
        if (!present) return "";
        if (full) return "Fully charged";
        if (charging) { const d = duration(dev.timeToFull); return d ? d + " until full" : "Charging"; }
        const d = duration(dev.timeToEmpty);
        return d ? d + " remaining" : "Discharging";
    }

    function warn(level, urgency, text) {
        warned = level;
        Quickshell.execDetached(["notify-send", "-u", urgency, "-a", "Battery", "-i", "battery-caution", text,
            Math.round(pct) + "% remaining"]);
    }

    onPctChanged: {
        if (!present) return;
        if (!discharging) { warned = 100; return; }
        if (pct <= 5 && warned > 5) warn(5, "critical", "Battery critically low");
        else if (pct <= 15 && warned > 15) warn(15, "normal", "Battery low");
    }

    property real shown: (open && present) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open && present) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
    implicitWidth: 340 + 2 * Theme.shadowPad
    implicitHeight: (content.implicitHeight + 32) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-battery"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.open
        onCleared: popup.open = false
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: popup.shown
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: popup.open = false

        Column {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 12

            Text {
                text: Math.round(popup.pct) + "%"
                font.family: Theme.font
                font.pixelSize: 32
                font.bold: true
                color: popup.pct <= 15 && !popup.charging ? Theme.critical : Theme.text
            }
            Text {
                text: popup.timeText
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: Theme.muted
            }
            Rectangle {
                width: parent.width; height: 6; radius: 3
                color: Theme.hover
                Rectangle {
                    width: parent.width * Math.min(1, popup.pct / 100)
                    height: parent.height; radius: 3
                    color: popup.pct <= 15 && !popup.charging ? Theme.critical : Theme.accent
                }
            }

            Text {
                text: "Power profile"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 1
                font.bold: true
                color: Theme.text
            }

            Row {
                spacing: 8
                Btn {
                    label: "\uf06c  Saver"
                    primary: PowerProfiles.profile === PowerProfile.PowerSaver
                    onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
                }
                Btn {
                    label: "\uf24e  Balanced"
                    primary: PowerProfiles.profile === PowerProfile.Balanced
                    onClicked: PowerProfiles.profile = PowerProfile.Balanced
                }
                Btn {
                    visible: PowerProfiles.hasPerformanceProfile
                    label: "\uf0e7  Perf"
                    primary: PowerProfiles.profile === PowerProfile.Performance
                    onClicked: PowerProfiles.profile = PowerProfile.Performance
                }
            }
        }
    }
}
