import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower

// Lid / power-button handling, automatic power profile, low-battery actions and brightness cap on battery.
// Lid and button events arrive through Hyprland binds that Conf writes to qs-settings.conf
// (`qs ipc call power lid closed|opened`, `qs ipc call power button`). While Quickshell handles them it holds a
// logind inhibitor so logind does not also suspend.
Scope {
    id: pm
    signal menuRequested()
    signal lockRequested()

    readonly property var cfg: Conf.power
    readonly property var dev: UPower.displayDevice
    readonly property bool onBattery: UPower.onBattery
    readonly property real pct: dev && dev.isLaptopBattery && dev.isPresent
        ? (dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage) : -1

    property bool lidClosed: false
    property bool internalOff: false

    // ---- Monitors
    function isInternal(name) { return /^(eDP|LVDS|DSI)/i.test(name); }
    readonly property var internalName: {
        const m = Hyprland.monitors.values.find(x => isInternal(x.name));
        return m ? m.name : "";
    }
    // Remembered because a disabled panel disappears from Hyprland.monitors
    property string knownInternal: ""
    onInternalNameChanged: if (internalName !== "") knownInternal = internalName
    readonly property int externalCount: Hyprland.monitors.values.filter(m => !isInternal(m.name)).length

    onExternalCountChanged: {
        // Docked with the lid closed and the external screen unplugged: wake the laptop screen and apply the undocked action
        if (lidClosed && internalOff && externalCount === 0) {
            internalOff = false;
            wakeInternal();
            runLid(onBattery ? cfg.lidBattery : cfg.lidAc);
        }
    }

    // A saved "monitor = eDP-1,disable" in qs-settings.conf would make `hyprctl reload` switch the panel off again,
    // so the panel is enabled explicitly after the reload when it still is disabled.
    function wakeInternal() {
        Quickshell.execDetached(["sh", "-c",
            'hyprctl reload; sleep 1; ' +
            'if [ -n "$1" ] && hyprctl monitors all -j | jq -e --arg n "$1" \'.[] | select(.name == $n and .disabled)\' >/dev/null; then ' +
            'hyprctl keyword monitor "$1,preferred,auto,1"; sleep 1; fi; hyprctl dispatch dpms on',
            "sh", knownInternal !== "" ? knownInternal : "eDP-1"]);
    }

    // ---- logind inhibitor while we handle the events
    readonly property string inhibitWhat: [cfg.lidManage ? "handle-lid-switch" : "", cfg.buttonManage ? "handle-power-key" : ""]
        .filter(x => x !== "").join(":")

    Process {
        running: pm.inhibitWhat !== ""
        command: ["systemd-inhibit", "--what=" + pm.inhibitWhat, "--who=halcyon",
            "--why=Lid and power button are handled by Quickshell", "--mode=block", "sleep", "infinity"]
    }

    // ---- Actions
    function systemAction(a) {
        if (a === "suspend") Quickshell.execDetached(["systemctl", "suspend"]);
        else if (a === "hibernate") Quickshell.execDetached(["systemctl", "hibernate"]);
        else if (a === "poweroff") Quickshell.execDetached(["systemctl", "poweroff"]);
        else if (a === "lock") Quickshell.execDetached(["loginctl", "lock-session"]);
    }

    function runLid(action) {
        const docked = externalCount > 0;
        const sleeps = action === "suspend" || action === "hibernate" || action === "poweroff";
        if (cfg.lidLock && action !== "poweroff") Quickshell.execDetached(["loginctl", "lock-session"]);
        if (docked && !sleeps && cfg.dockedScreenOff && internalName !== "") {
            // dpms off first: a disabled output can otherwise keep displaying its last frame
            Quickshell.execDetached(["sh", "-c", 'hyprctl dispatch dpms off "$1"; sleep 0.3; hyprctl keyword monitor "$1,disable"', "sh", internalName]);
            internalOff = true;
        }
        if (sleeps) {
            lidDelay.action = action;
            lidDelay.restart();
        } else if (action === "lock" && !cfg.lidLock) {
            systemAction("lock");
        }
    }

    // Gives the lock screen a moment to appear before the system goes to sleep
    Timer {
        id: lidDelay
        property string action: ""
        interval: 700
        onTriggered: if (pm.lidClosed) pm.systemAction(action)
    }

    function lid(state) {
        if (!cfg.lidManage) return;
        if (state === "closed") {
            lidClosed = true;
            runLid(externalCount > 0 ? cfg.lidDocked : onBattery ? cfg.lidBattery : cfg.lidAc);
        } else {
            lidClosed = false;
            lidDelay.stop();
            if (internalOff) {
                internalOff = false;
                wakeInternal();
            }
        }
    }

    function button() {
        if (!cfg.buttonManage) return;
        if (cfg.button === "menu") menuRequested();
        else if (cfg.button === "lock") lockRequested();
        else systemAction(cfg.button);
    }

    // ---- Automatic power profile
    function profileFor(name) {
        if (name === "saver") return PowerProfile.PowerSaver;
        if (name === "performance" && PowerProfiles.hasPerformanceProfile) return PowerProfile.Performance;
        return PowerProfile.Balanced;
    }

    function applyProfile() {
        if (!cfg.autoProfile) return;
        PowerProfiles.profile = profileFor(onBattery ? cfg.profileBattery : cfg.profileAc);
    }

    // ---- Brightness cap on battery: the previous level comes back on AC
    property real savedBrightness: -1

    function applyDim() {
        if (!cfg.dimBattery || !Brightness.available) {
            if (savedBrightness >= 0 && Brightness.available) Brightness.setPercent(savedBrightness);
            savedBrightness = -1;
            return;
        }
        if (onBattery) {
            if (savedBrightness < 0 && Brightness.percent > cfg.dimLevel) {
                savedBrightness = Brightness.percent;
                Brightness.setPercent(cfg.dimLevel);
            }
        } else if (savedBrightness >= 0) {
            Brightness.setPercent(savedBrightness);
            savedBrightness = -1;
        }
    }

    onOnBatteryChanged: { applyProfile(); applyDim(); }
    Connections {
        target: Conf
        function onDataChanged() { pm.applyProfile(); pm.applyDim(); }
    }
    Component.onCompleted: { applyProfile(); startup.start(); }
    // Brightness is read asynchronously at startup
    Timer { id: startup; interval: 2500; onTriggered: pm.applyDim() }

    // ---- Low battery
    property bool warned: false
    property bool critArmed: false

    function note(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Power", "-u", "critical", title, body]);
    }

    onPctChanged: {
        if (pct < 0) return;
        if (!onBattery) { warned = false; critArmed = false; critTimer.stop(); return; }
        if (cfg.lowWarn > 0 && pct <= cfg.lowWarn && !warned) {
            warned = true;
            note("Battery low", Math.round(pct) + "% remaining");
        }
        if (cfg.lowCrit > 0 && pct <= cfg.lowCrit && !critArmed) {
            critArmed = true;
            note("Battery critical", Math.round(pct) + "% - " + cfg.lowAction + " in 30 seconds. Plug in the charger to cancel.");
            critTimer.restart();
        }
        if (pct > cfg.lowWarn + 3) warned = false;
    }

    Timer {
        id: critTimer
        interval: 30000
        onTriggered: if (pm.onBattery && pm.critArmed) pm.systemAction(pm.cfg.lowAction)
    }
}
