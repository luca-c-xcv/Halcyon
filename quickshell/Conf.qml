pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Persistent settings written by the Settings window.
// Files below live in $XDG_CONFIG_HOME/hypr (or ~/.config/hypr by default):
//   qs-settings.json  state (source of truth for the UI)
//   qs-settings.conf  generated, sourced at the end of hyprland.conf
//   hypridle.conf  generated from the Power page
//   qs-windowrules.conf  generated from Settings > Window rules
//   qs-history.json  notification history
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hypr"
    property string storageError: ""
    // Emitted after reloadFromDisk() finishes; ok is false when the file was unreadable or rejected.
    signal reloadFinished(bool ok)
    readonly property color accent: data.accent
    readonly property var idle: data.idle
    readonly property var ui: data.ui
    readonly property var widgets: data.widgets
    readonly property var weather: data.weather
    readonly property var night: data.night
    readonly property var muted: data.muted
    readonly property var favorites: data.favorites
    readonly property var recents: data.recents
    readonly property var bar: data.bar
    readonly property var quick: data.quick
    readonly property var rules: data.rules
    readonly property var power: data.power
    readonly property var gaps: data.gaps
    readonly property var notif: data.notif
    readonly property real activeOpacity: data.activeOpacity
    readonly property real inactiveOpacity: data.inactiveOpacity
    readonly property var slideshow: data.slideshow
    readonly property var secrets: data.secrets

    property var data: defaults()

    // Right-side bar items in display order; "sep" entries are dividers.
    function defaultOrder() {
        return ["stats", "sep", "weather", "usb", "caffeine", "night", "camera", "mic",
            "sep", "network", "bluetooth", "brightness", "volume", "battery", "sep", "more", "tray", "clock", "bell", "gear", "power"];
    }

    // Keeps a saved order valid: drops unknown ids and inserts items added by newer versions
    // after their predecessor in the default order.
    function cleanOrder(order) {
        const known = defaultOrder().filter(k => k !== "sep");
        const out = (order || []).filter(k => k === "sep" || known.indexOf(k) >= 0);
        for (let i = 0; i < known.length; i++) {
            if (out.indexOf(known[i]) >= 0) continue;
            let at = 0;
            for (let j = i - 1; j >= 0; j--) {
                const p = out.indexOf(known[j]);
                if (p >= 0) { at = p + 1; break; }
            }
            out.splice(at, 0, known[i]);
        }
        return out;
    }

    // The bar has two layouts: primary screen (order/hidden) and the others (order2/hidden2).
    function orderKey(sec) { return sec ? "order2" : "order"; }
    function hiddenKey(sec) { return sec ? "hidden2" : "hidden"; }
    // Items listed here leave the bar and show in the "more" dropdown panel instead.
    function overflowKey(sec) { return sec ? "overflow2" : "overflow"; }

    function toggleOverflowItem(id, sec) {
        if (id === "more" || id === "sep") return;
        const o = (data.bar[overflowKey(sec)] || []).slice();
        const i = o.indexOf(id);
        if (i >= 0) o.splice(i, 1); else o.push(id);
        setSection("bar", overflowKey(sec), o);
    }

    // Tray apps (by SNI id) that are never shown in the bar tray.
    function trayHiddenList() { return data.bar.trayHidden || []; }
    function isTrayHidden(id) { return trayHiddenList().indexOf(id) >= 0; }
    function toggleTrayHidden(id) {
        const h = trayHiddenList().slice();
        const i = h.indexOf(id);
        if (i >= 0) h.splice(i, 1); else h.push(id);
        setSection("bar", "trayHidden", h);
    }

    // Qt date/time format for the bar clock, from the Date & time settings.
    function clockFormat() {
        const b = data.bar;
        const t = (b.clock24 === false ? "h:mm" : "HH:mm") + (b.clockSeconds === true ? ":ss" : "") + (b.clock24 === false ? " AP" : "");
        return b.showDate === false ? t : (b.dateFormat || "ddd d MMM") + "  " + t;
    }

    function moveBarItem(from, to, sec) {
        const o = data.bar[orderKey(sec)].slice();
        if (from === to || from < 0 || to < 0 || from >= o.length || to >= o.length) return;
        o.splice(to, 0, o.splice(from, 1)[0]);
        setSection("bar", orderKey(sec), o);
    }

    function addBarSeparator(sec) {
        setSection("bar", orderKey(sec), data.bar[orderKey(sec)].concat(["sep"]));
    }

    function removeBarItem(index, sec) {
        if (data.bar[orderKey(sec)][index] !== "sep") return;
        const o = data.bar[orderKey(sec)].slice();
        o.splice(index, 1);
        setSection("bar", orderKey(sec), o);
    }

    function toggleBarItem(id, sec) {
        const h = data.bar[hiddenKey(sec)].slice();
        const i = h.indexOf(id);
        if (i >= 0) h.splice(i, 1); else h.push(id);
        setSection("bar", hiddenKey(sec), h);
    }

    function resetBarLayout(sec) {
        setSection("bar", hiddenKey(sec), sec ? secondaryHidden() : []);
        setSection("bar", overflowKey(sec), []);
        setSection("bar", orderKey(sec), defaultOrder());
    }

    // Secondary screens show only the clock and the notification bell by default.
    function secondaryHidden() {
        return defaultOrder().filter(k => k !== "sep" && k !== "clock" && k !== "bell");
    }

    // Name of the primary screen (the configured one, else the first screen).
    function primaryName(list) {
        const names = (list || Quickshell.screens).map(s => s.name);
        return names.indexOf(data.bar.primary) >= 0 ? data.bar.primary : names[0];
    }

    // True when `name` is the primary screen.
    function isPrimary(name) {
        return name === primaryName();
    }

    // Quick settings tiles
    function quickDefaultOrder() {
        return ["wifi", "bluetooth", "dnd", "power", "night", "caffeine", "animations", "blur", "theme"];
    }

    function cleanQuick(order) {
        const known = quickDefaultOrder();
        const out = (order || []).filter(k => known.indexOf(k) >= 0);
        for (const k of known) if (out.indexOf(k) < 0) out.push(k);
        return out;
    }

    function moveQuick(from, to) {
        const o = data.quick.order.slice();
        if (from === to || from < 0 || to < 0 || from >= o.length || to >= o.length) return;
        o.splice(to, 0, o.splice(from, 1)[0]);
        setSection("quick", "order", o);
    }

    function toggleQuick(id) {
        const h = data.quick.hidden.slice();
        const i = h.indexOf(id);
        if (i >= 0) h.splice(i, 1); else h.push(id);
        setSection("quick", "hidden", h);
    }

    function resetQuick() {
        setSection("quick", "hidden", []);
        setSection("quick", "order", quickDefaultOrder());
    }

    // ---- Window rules
    function addRule(cls) {
        cls = String(cls).trim();
        if (cls === "" || data.rules.some(r => r.cls === cls)) return;
        data.rules = data.rules.concat([{ cls: cls, mode: "", ws: 0, silent: false, pin: false, center: false, opacity: 1 }]);
        touch();
    }

    function setRuleField(i, key, value) {
        const r = data.rules.map(x => Object.assign({}, x));
        if (i < 0 || i >= r.length) return;
        r[i][key] = value;
        data.rules = r;
        touch();
    }

    function removeRule(i) {
        const r = data.rules.slice();
        r.splice(i, 1);
        data.rules = r;
        touch();
    }

    function buildRules() {
        let out = "# Generated by Quickshell Settings > Window rules - edits are overwritten.\n";
        data.rules.forEach((r, i) => {
            const re = oneLine(r.cls).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
            let body = "";
            if (r.mode === "float") body += "    float = true\n";
            if (r.mode === "tile") body += "    tile = true\n";
            if (r.ws > 0) body += "    workspace = " + r.ws + (r.silent ? " silent" : "") + "\n";
            if (r.pin) body += "    pin = true\n";
            if (r.center) body += "    center = true\n";
            if (r.opacity < 1) body += "    opacity = " + Number(r.opacity).toFixed(2) + "\n";
            if (body !== "")
                out += "\nwindowrule {\n    name = qs-rule-" + (i + 1) + "\n    match:class = ^(" + re + ")$\n" + body + "}\n";
        });
        return out;
    }

    // ---- Backup: re-read qs-settings.json after an import and regenerate everything from it
    property bool reloading: false

    function reloadFromDisk() {
        reloading = true;
        jsonFile.reload();
    }

    function defaults() {
        return {
            monitors: {},
            input: {},
            devices: {},
            accent: "#8ab4f8",
            idle: { lock: 5, dpms: 6, suspend: 30 },
            gaps: {},
            activeOpacity: 0.95,
            inactiveOpacity: 0.85,
            ui: {},
            widgets: {},
            weather: { city: "", units: "C" },
            night: { temp: 4000 },
            muted: {},
            favorites: [],
            recents: [],
            // primary (screen name, "" = first), secondary (show bars on other screens), order2/hidden2 (their layout), autoColor; shape (islands|single|docked), position (top|bottom), wsStyle, wsOwnOnly (primary bar lists only its own monitor's workspaces), iconSize (0 = default); order / hidden / showDate (short date next to the clock), trayHidden (tray app ids never shown), overflow (ids shown in the "more" dropdown panel): right-side layout; compact, autoHide, margin (px), radius (px), opacity (0-1)
            bar: { order: defaultOrder(), hidden: [], overflow: [], order2: defaultOrder(), hidden2: secondaryHidden(), overflow2: [], trayHidden: [], showDate: true, clock24: true, clockSeconds: false, dateFormat: "ddd d MMM", primary: "", secondary: true, autoColor: false, shape: "islands", position: "top", wsStyle: "icons", wsOwnOnly: false, iconSize: 0, compact: false, autoHide: false, margin: 8, radius: 12, opacity: 0.95 },
            // sound; quiet hours (from/to as "HH:MM"); rules: app -> "normal" | "silent" | "priority" | "quiet"
            notif: { sound: true, schedule: false, from: "22:00", to: "07:00", rules: {} },
            slideshow: { enabled: false, minutes: 30, shuffle: true },
            // Secret Service started at login (scripts/secret-service.sh): auto | gnome-keyring | kwallet | none
            secrets: { provider: "auto" },
            quick: { order: quickDefaultOrder(), hidden: [] },
            // per-app window rules: { cls, mode: "" | "float" | "tile", ws (0 = none), silent, pin, center, opacity (1 = none) }
            rules: [],
            // lid*: nothing | lock | suspend | hibernate | poweroff (used when lidManage); button: nothing | menu | lock | suspend | poweroff
            power: {
                lidManage: false, lidBattery: "suspend", lidAc: "suspend", lidDocked: "nothing", lidLock: true, dockedScreenOff: true,
                buttonManage: false, button: "menu",
                autoProfile: false, profileBattery: "saver", profileAc: "balanced",
                lowWarn: 0, lowCrit: 0, lowAction: "suspend",
                dimBattery: false, dimLevel: 40
            }
        };
    }

    // Reassigning `data` (with fresh copies of each section) notifies bindings that read it.
    function touch() {
        const next = {};
        for (const k in data) {
            const v = data[k];
            next[k] = Array.isArray(v) ? v.slice() : (v !== null && typeof v === "object") ? Object.assign({}, v) : v;
            if (k === "notif") next.notif.rules = Object.assign({}, v.rules);
        }
        data = next;
        save();
    }

    function setMonitor(name, line) { data.monitors[name] = line; touch(); }
    function setInput(key, value) { data.input[key] = value; touch(); }
    function setDevice(name, key, value) {
        if (!data.devices[name]) data.devices[name] = {};
        data.devices[name][key] = value;
        touch();
    }
    function setAccent(color) {
        data.accent = color;
        touch();
    }
    function setWindowOpacity(active, inactive) {
        data.activeOpacity = Math.max(0.3, Math.min(1, Number(active)));
        data.inactiveOpacity = Math.max(0.3, Math.min(1, Number(inactive)));
        touch();
        Quickshell.execDetached(["hyprctl", "keyword", "decoration:active_opacity", data.activeOpacity.toFixed(2)]);
        Quickshell.execDetached(["hyprctl", "keyword", "decoration:inactive_opacity", data.inactiveOpacity.toFixed(2)]);
    }
    function setSection(section, key, value) {
        data[section][key] = value;
        touch();
    }

    function setGap(key, value) {
        const gap = Math.max(0, Math.min(100, Math.round(value)));
        setSection("gaps", key, gap);
        Quickshell.execDetached(["hyprctl", "keyword", "general:gaps_" + key, String(gap)]);
    }

    // Animations / blur: applied live and persisted in qs-settings.conf.
    function setUi(key, enabled) {
        setSection("ui", key, enabled);
        const flag = enabled ? "1" : "0";
        if (key === "animations") Quickshell.execDetached(["hyprctl", "keyword", "animations:enabled", flag]);
        if (key === "blur") Quickshell.execDetached(["hyprctl", "keyword", "decoration:blur:enabled", flag]);
    }

    // Picks a vivid accent from an image (scripts/accent.sh) and applies it.
    function accentFrom(path) {
        if (path !== "") accentProc.exec([Quickshell.shellPath("scripts/accent.sh"), path]);
    }

    function applyAccent(color) {
        setAccent(color);
        Quickshell.execDetached(["hyprctl", "keyword", "general:col.active_border", hexRgba(color)]);
    }

    function isFavorite(id) { return data.favorites.indexOf(id) >= 0; }

    function toggleFavorite(id) {
        const i = data.favorites.indexOf(id);
        if (i >= 0) data.favorites.splice(i, 1);
        else data.favorites.push(id);
        touch();
    }

    function moveFavorite(from, to) {
        if (from === to || from < 0 || to < 0 || from >= data.favorites.length || to >= data.favorites.length) return;
        const item = data.favorites.splice(from, 1)[0];
        data.favorites.splice(to, 0, item);
        touch();
    }

    function addRecent(id) {
        const list = data.recents.filter(r => r !== id);
        list.unshift(id);
        data.recents = list.slice(0, 8);
        touch();
    }

    function setRule(app, mode) {
        if (mode === "normal") delete data.notif.rules[app];
        else data.notif.rules[app] = mode;
        touch();
    }

    function setIdle(key, minutes) {
        data.idle[key] = minutes;
        touch();
        idleTimer.restart();
    }

    function hexRgba(c) {
        return "rgba(" + String(c).replace("#", "").slice(0, 6) + "ff)";
    }

    // Last line of defence: a value written into Hyprland config must stay on one line.
    function oneLine(v) {
        return String(v).replace(/[\x00-\x1f\x7f]+/g, " ");
    }

    // Screen-dependent Hyprland config: `$primary` follows Settings > Bar > Primary screen, and the
    // Flameshot overlay is stretched over the bounding box of all screens, anchored to the leftmost
    // one (a window rule `move` is relative to its monitor).
    function buildScreens(list) {
        const screens = (list || Quickshell.screens).filter(s => s.name !== "");
        if (screens.length === 0) return "";
        const left = screens.reduce((a, s) => (s.x < a.x || (s.x === a.x && s.y < a.y)) ? s : a);
        const minY = Math.min(...screens.map(s => s.y));
        const width = Math.max(...screens.map(s => s.x + s.width)) - left.x;
        const height = Math.max(...screens.map(s => s.y + s.height)) - minY;
        return "\n$primary = " + oneLine(primaryName(screens)) + "\n"
            + "\nwindowrule {\n    name = flameshot-span\n    match:class = flameshot\n"
            + "\n    monitor = " + oneLine(left.name) + "\n    move = 0 " + (minY - left.y) + "\n"
            + "    size = " + width + " " + height + "\n}\n";
    }

    function buildConf() {
        let out = "# Generated by the Quickshell Settings window - edits are overwritten.\n";
        for (const name in data.monitors) out += "monitor = " + oneLine(data.monitors[name]) + "\n";
        out += buildScreens();

        out += "\ngeneral {\n    col.active_border = " + hexRgba(data.accent) + "\n";
        for (const key of ["in", "out"])
            if (data.gaps[key] !== undefined)
                out += "    gaps_" + key + " = " + data.gaps[key] + "\n";
        out += "}\n";
        if (data.ui.animations !== undefined)
            out += "\nanimations {\n    enabled = " + data.ui.animations + "\n}\n";
        out += "\ndecoration {\n";
        if (data.ui.blur !== undefined)
            out += "    blur {\n        enabled = " + data.ui.blur + "\n    }\n";
        out += "    active_opacity = " + Number(data.activeOpacity).toFixed(2) + "\n";
        out += "    inactive_opacity = " + Number(data.inactiveOpacity).toFixed(2) + "\n}\n";

        let plain = "", pads = "", cursor = "";
        for (const rawKey in data.input) {
            const v = oneLine(data.input[rawKey]);
            const key = oneLine(rawKey);
            if (key.startsWith("touchpad:")) pads += "        " + key.slice(9) + " = " + v + "\n";
            else if (key.startsWith("cursor:")) cursor += "    " + key.slice(7) + " = " + v + "\n";
            else plain += "    " + key + " = " + v + "\n";
        }
        out += "\ninput {\n" + plain + "    touchpad {\n" + pads + "    }\n}\n";
        if (cursor !== "") out += "\ncursor {\n" + cursor + "}\n";

        // Lid and power button are handled by Quickshell (PowerManager) when enabled in Power settings
        let binds = "";
        if (data.power.lidManage) {
            binds += "bindl = , switch:on:Lid Switch, exec, qs ipc call power lid closed\n";
            binds += "bindl = , switch:off:Lid Switch, exec, qs ipc call power lid opened\n";
        }
        if (data.power.buttonManage) binds += "bindl = , XF86PowerOff, exec, qs ipc call power button\n";
        if (binds !== "") out += "\n" + binds;

        for (const dev in data.devices) {
            out += "\ndevice {\n    name = " + oneLine(dev) + "\n";
            for (const k in data.devices[dev]) out += "    " + oneLine(k) + " = " + oneLine(data.devices[dev][k]) + "\n";
            out += "}\n";
        }
        return out;
    }

    function buildIdle() {
        const m = data.idle;
        let out = "general {\n"
            + "    lock_cmd = { qs ipc call lock lock && sleep 2 && [ \"$(qs ipc call lock secure)\" = true ]; } || hyprlock\n"
            + "    before_sleep_cmd = loginctl lock-session\n"
            + "    after_sleep_cmd = hyprctl dispatch dpms on\n"
            + "    inhibit_sleep = 3\n}\n";
        if (m.lock > 0) out += "\nlistener {\n    timeout = " + Math.round(m.lock * 60)
            + "\n    on-timeout = loginctl lock-session\n}\n";
        if (m.dpms > 0) out += "\nlistener {\n    timeout = " + Math.round(m.dpms * 60)
            + "\n    on-timeout = hyprctl dispatch dpms off\n    on-resume = hyprctl dispatch dpms on\n}\n";
        if (m.suspend > 0) out += "\nlistener {\n    timeout = " + Math.round(m.suspend * 60)
            + "\n    on-timeout = systemctl suspend\n}\n";
        return out;
    }

    function save() {
        if (storageError !== "") return;
        saveTimer.restart();
    }

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: {
            if (root.storageError !== "") return;
            jsonFile.setText(JSON.stringify(root.data, null, 2));
            confFile.setText(root.buildConf());
            rulesFile.setText(root.buildRules());
            // Hyprland only reads the generated screen config on reload; skip the first write after start.
            const screens = root.buildScreens();
            if (root.screensConf !== "" && screens !== root.screensConf) screensReloadTimer.restart();
            root.screensConf = screens;
        }
    }

    property string screensConf: ""
    Timer { id: screensReloadTimer; interval: 1500; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }

    // A screen that is plugged in or removed changes the generated overlay geometry.
    Connections {
        target: Quickshell
        function onScreensChanged() { root.save(); }
    }

    // Idle config is only rewritten (and hypridle restarted) once the sliders settle.
    Timer {
        id: idleTimer
        interval: 1500
        onTriggered: {
            if (root.storageError !== "") return;
            idleFile.setText(root.buildIdle());
            Quickshell.execDetached(["sh", "-c", "pkill -x hypridle; sleep 0.3; exec hypridle"]);
        }
    }

    Process {
        id: accentProc
        function exec(cmd) { command = cmd; running = true; }
        stdout: StdioCollector {
            onStreamFinished: {
                const c = this.text.trim();
                if (/^#[0-9a-fA-F]{6}$/.test(c)) root.applyAccent(c);
            }
        }
    }

    FileView {
        id: jsonFile
        path: root.dir + "/qs-settings.json"
        blockLoading: true
        printErrors: false
        atomicWrites: true
        onLoaded: {
            if (!root.reloading) return;
            root.reloading = false;
            const ok = root.apply(text());
            if (ok) {
                root.save();
                idleTimer.restart();
                Quickshell.execDetached(["sh", "-c", "sleep 1; hyprctl reload"]);
            }
            root.reloadFinished(ok);
        }
        onLoadFailed: error => {
            const wasReloading = root.reloading;
            root.reloading = false;
            if (wasReloading) root.reloadFinished(false);
            if (error !== FileViewError.FileNotFound)
                root.storageError = "Cannot read settings: " + FileViewError.toString(error);
        }
        onSaveFailed: error => {
            root.storageError = "Cannot save settings: " + FileViewError.toString(error);
            console.error(root.storageError);
        }
    }

    FileView {
        id: confFile
        path: root.dir + "/qs-settings.conf"
        printErrors: false
        atomicWrites: true
    }

    FileView {
        id: rulesFile
        path: root.dir + "/qs-windowrules.conf"
        printErrors: false
        atomicWrites: true
    }

    FileView {
        id: idleFile
        path: root.dir + "/hypridle.conf"
        printErrors: false
        atomicWrites: true
    }

    // Settings can come from an imported backup and end up in generated Hyprland
    // config, where a newline would add arbitrary directives such as `exec =`.
    function safeText(v) {
        return (typeof v === "string" || typeof v === "number" || typeof v === "boolean")
            && !/[\x00-\x1f\x7f{}]/.test(String(v));
    }

    function plainObject(v) {
        return v !== null && typeof v === "object" && !Array.isArray(v);
    }

    function validateGenerated(loaded) {
        const keyRe = /^[A-Za-z0-9_:.\-]+$/;
        if (loaded.accent !== undefined && !/^#[0-9a-fA-F]{6}$/.test(String(loaded.accent)))
            throw new Error("Invalid accent colour");
        for (const section of ["monitors", "input", "devices"])
            if (loaded[section] !== undefined && !plainObject(loaded[section]))
                throw new Error("Invalid " + section + " settings");
        for (const name in loaded.monitors || {})
            if (!safeText(name) || !safeText(loaded.monitors[name]))
                throw new Error("Invalid monitor setting");
        for (const key in loaded.input || {})
            if (!keyRe.test(key) || !safeText(loaded.input[key]))
                throw new Error("Invalid input setting: " + key);
        for (const dev in loaded.devices || {}) {
            if (!safeText(dev) || !plainObject(loaded.devices[dev]))
                throw new Error("Invalid device setting");
            for (const k in loaded.devices[dev])
                if (!keyRe.test(k) || !safeText(loaded.devices[dev][k]))
                    throw new Error("Invalid device setting: " + k);
        }
        if (loaded.ui !== undefined) {
            if (!plainObject(loaded.ui)) throw new Error("Invalid ui settings");
            for (const key of ["animations", "blur"])
                if (loaded.ui[key] !== undefined && typeof loaded.ui[key] !== "boolean")
                    throw new Error("Invalid ui value: " + key);
        }
        if (loaded.rules !== undefined) {
            if (!Array.isArray(loaded.rules)) throw new Error("Invalid window rules");
            for (const r of loaded.rules) {
                if (!plainObject(r) || typeof r.cls !== "string" || !safeText(r.cls)
                        || (r.mode !== undefined && ["", "float", "tile"].indexOf(r.mode) < 0)
                        || (r.ws !== undefined && (!Number.isInteger(r.ws) || r.ws < 0 || r.ws > 100))
                        || (r.opacity !== undefined
                            && (typeof r.opacity !== "number" || !(r.opacity >= 0 && r.opacity <= 1))))
                    throw new Error("Invalid window rule");
            }
        }
    }

    function apply(raw) {
        try {
            const loaded = JSON.parse(raw);
            if (loaded === null || typeof loaded !== "object" || Array.isArray(loaded))
                throw new Error("Expected a JSON object");
            validateGenerated(loaded);
            const d = defaults();
            const hasStoredOpacity = loaded.activeOpacity !== undefined || loaded.inactiveOpacity !== undefined;
            if (loaded.gaps !== undefined) {
                if (loaded.gaps === null || typeof loaded.gaps !== "object" || Array.isArray(loaded.gaps))
                    throw new Error("Invalid gap settings");
                for (const key of ["in", "out"]) {
                    const value = loaded.gaps[key];
                    if (value !== undefined && (!Number.isInteger(value) || value < 0 || value > 100))
                        throw new Error("Invalid gap value: " + key);
                }
            }
            const next = {
                monitors: loaded.monitors || d.monitors,
                input: loaded.input || d.input,
                devices: loaded.devices || d.devices,
                accent: loaded.accent || d.accent,
                idle: Object.assign(d.idle, loaded.idle || {}),
                gaps: Object.assign(d.gaps, loaded.gaps || {}),
                activeOpacity: loaded.activeOpacity === undefined ? d.activeOpacity : loaded.activeOpacity,
                inactiveOpacity: loaded.inactiveOpacity === undefined ? d.inactiveOpacity : loaded.inactiveOpacity,
                ui: loaded.ui || d.ui,
                widgets: loaded.widgets || d.widgets,
                weather: Object.assign(d.weather, loaded.weather || {}),
                night: Object.assign(d.night, loaded.night || {}),
                muted: loaded.muted || d.muted,
                favorites: loaded.favorites || d.favorites,
                recents: loaded.recents || d.recents,
                bar: Object.assign(d.bar, loaded.bar || {}),
                notif: Object.assign(d.notif, loaded.notif || {}),
                slideshow: Object.assign(d.slideshow, loaded.slideshow || {}),
                secrets: Object.assign(d.secrets, loaded.secrets || {}),
                quick: Object.assign(d.quick, loaded.quick || {}),
                rules: loaded.rules || d.rules,
                power: Object.assign(d.power, loaded.power || {})
            };
            next.bar.order = cleanOrder(next.bar.order);
            next.bar.order2 = cleanOrder(next.bar.order2);
            next.quick.order = cleanQuick(next.quick.order);
            root.data = next;
            root.storageError = "";
            if (hasStoredOpacity) root.save();
            return true;
        } catch (e) {
            root.storageError = "Cannot parse " + jsonFile.path + "; settings will not be saved: " + e;
            console.error(root.storageError);
            return false;
        }
    }

    Component.onCompleted: {
        const raw = jsonFile.text();
        if (jsonFile.loaded) apply(raw);
    }
}
