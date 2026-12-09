import QtQuick
import Quickshell

Page {
    id: page

    readonly property var optionNames: [
        "input:sensitivity", "input:accel_profile", "input:force_no_accel", "input:left_handed",
        "input:natural_scroll", "input:scroll_factor", "input:follow_mouse", "input:float_switch_override_focus", "input:mouse_refocus",
        "input:touchpad:natural_scroll", "input:touchpad:disable_while_typing",
        "input:touchpad:tap-to-click", "input:touchpad:clickfinger_behavior",
        "input:touchpad:drag_lock", "input:touchpad:middle_button_emulation",
        "input:touchpad:scroll_factor", "input:touchpad:tap-and-drag",
        "cursor:inactive_timeout", "cursor:hide_on_key_press"
    ]

    property var vals: ({})
    property var devices: []

    function load() {
        reader.run(["sh", "-c",
            'for o in ' + optionNames.join(" ") + '; do hyprctl -j getoption "$o" | tr -d "\\n"; echo; done']);
        devReader.run(["hyprctl", "devices", "-j"]);
    }

    function keyOf(option) { return option.startsWith("input:") ? option.slice(6) : option; }

    function parseOptions(text) {
        const out = {};
        for (const line of text.split("\n")) {
            if (!line.trim()) continue;
            try {
                const o = JSON.parse(line);
                let v;
                if (o.float !== undefined) v = o.float;
                else if (o.int !== undefined) v = o.int;
                else if (o.str !== undefined) v = o.str;
                out[keyOf(o.option)] = v;
            } catch (e) { }
        }
        vals = out;
    }

    function v(key, def) { return vals[key] !== undefined ? vals[key] : def; }
    function b(key) { return v(key, 0) === 1 || v(key, 0) === true; }

    function setOpt(key, value) {
        const full = key.startsWith("cursor:") ? key : "input:" + key;
        const text = typeof value === "boolean" ? (value ? "true" : "false") : String(value);
        Quickshell.execDetached(["hyprctl", "keyword", full, text]);
        Conf.setInput(key, text);
        const c = Object.assign({}, vals);
        c[key] = typeof value === "boolean" ? (value ? 1 : 0) : value;
        vals = c;
    }

    function devVal(name, key, def) {
        const d = Conf.data.devices[name];
        return d && d[key] !== undefined ? d[key] : def;
    }

    function setDev(name, key, value) {
        Conf.setDevice(name, key, value);
        reloadTimer.restart();
    }

    Component.onCompleted: load()
    onVisibleChanged: if (visible) load()

    Cmd { id: reader; onFinished: text => page.parseOptions(text) }
    Cmd {
        id: devReader
        onFinished: text => {
            try { page.devices = (JSON.parse(text).mice || []).map(m => m.name); } catch (e) { }
        }
    }

    // Per-device settings are only picked up on reload.
    Timer { id: reloadTimer; interval: 900; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }

    Heading { text: "Mouse" }

    SettingRow {
        label: "Pointer speed"
        hint: "-1 slowest … 1 fastest"
        Slider {
            width: 280
            from: -1; to: 1; stepSize: 0.05
            showValue: true; decimals: 2
            value: page.v("sensitivity", 0)
            onCommitted: val => page.setOpt("sensitivity", val)
        }
    }

    SettingRow {
        label: "Acceleration profile"
        hint: "Flat = raw movement, no acceleration"
        Dropdown {
            width: 200
            model: ["adaptive (default)", "flat"]
            currentIndex: page.v("accel_profile", "") === "flat" ? 1 : 0
            onActivated: i => page.setOpt("accel_profile", i === 1 ? "flat" : "adaptive")
        }
    }

    SettingRow {
        label: "Disable acceleration entirely"
        Toggle {
            checked: page.b("force_no_accel")
            onToggled: val => page.setOpt("force_no_accel", val)
        }
    }

    SettingRow {
        label: "Left-handed (swap buttons)"
        Toggle {
            checked: page.b("left_handed")
            onToggled: val => page.setOpt("left_handed", val)
        }
    }

    SettingRow {
        label: "Natural scrolling"
        Toggle {
            checked: page.b("natural_scroll")
            onToggled: val => page.setOpt("natural_scroll", val)
        }
    }

    SettingRow {
        label: "Scroll speed"
        Slider {
            width: 280
            from: 0.1; to: 5; stepSize: 0.1
            showValue: true; decimals: 1; suffix: "×"
            value: page.v("scroll_factor", 1)
            onCommitted: val => page.setOpt("scroll_factor", val)
        }
    }

    SettingRow {
        label: "Focus follows mouse"
        hint: "Your keymap default is 0 (click to focus)"
        Dropdown {
            width: 280
            model: ["0 – click to focus", "1 – always follow", "2 – follow, keep keyboard focus", "3 – click, cursor independent"]
            currentIndex: Math.max(0, Math.min(3, page.v("follow_mouse", 0)))
            onActivated: i => page.setOpt("follow_mouse", i)
        }
    }

    SettingRow {
        label: "Focus floating windows on hover"
        hint: "Only with follow-mouse on: how hovering floating windows changes focus"
        Dropdown {
            width: 280
            model: ["0 – tiled windows only", "1 – follow into floating too", "2 – also across floating windows"]
            currentIndex: Math.max(0, Math.min(2, page.v("float_switch_override_focus", 1)))
            onActivated: i => page.setOpt("float_switch_override_focus", i)
        }
    }

    SettingRow {
        label: "Refocus when the pointer is still"
        hint: "Re-evaluate focus on every pointer event, even without moving into another window"
        Toggle {
            checked: page.b("mouse_refocus")
            onToggled: val => page.setOpt("mouse_refocus", val)
        }
    }

    SettingRow {
        label: "Hide pointer when idle"
        hint: "Seconds, 0 = never"
        Slider {
            width: 280
            from: 0; to: 30; stepSize: 1
            showValue: true; suffix: " s"
            value: page.v("cursor:inactive_timeout", 0)
            onCommitted: val => page.setOpt("cursor:inactive_timeout", val)
        }
    }

    SettingRow {
        label: "Hide pointer while typing"
        Toggle {
            checked: page.b("cursor:hide_on_key_press")
            onToggled: val => page.setOpt("cursor:hide_on_key_press", val)
        }
    }

    Heading { text: "Touchpad" }

    SettingRow {
        label: "Natural scrolling"
        Toggle {
            checked: page.b("touchpad:natural_scroll")
            onToggled: val => page.setOpt("touchpad:natural_scroll", val)
        }
    }

    SettingRow {
        label: "Tap to click"
        Toggle {
            checked: page.b("touchpad:tap-to-click")
            onToggled: val => page.setOpt("touchpad:tap-to-click", val)
        }
    }

    SettingRow {
        label: "Tap and drag"
        Toggle {
            checked: page.b("touchpad:tap-and-drag")
            onToggled: val => page.setOpt("touchpad:tap-and-drag", val)
        }
    }

    SettingRow {
        label: "Drag lock"
        Toggle {
            checked: page.b("touchpad:drag_lock")
            onToggled: val => page.setOpt("touchpad:drag_lock", val)
        }
    }

    SettingRow {
        label: "Disable while typing"
        Toggle {
            checked: page.b("touchpad:disable_while_typing")
            onToggled: val => page.setOpt("touchpad:disable_while_typing", val)
        }
    }

    SettingRow {
        label: "Two-finger right click (clickfinger)"
        Toggle {
            checked: page.b("touchpad:clickfinger_behavior")
            onToggled: val => page.setOpt("touchpad:clickfinger_behavior", val)
        }
    }

    SettingRow {
        label: "Middle button emulation"
        Toggle {
            checked: page.b("touchpad:middle_button_emulation")
            onToggled: val => page.setOpt("touchpad:middle_button_emulation", val)
        }
    }

    SettingRow {
        label: "Scroll speed"
        Slider {
            width: 280
            from: 0.1; to: 5; stepSize: 0.1
            showValue: true; decimals: 1; suffix: "×"
            value: page.v("touchpad:scroll_factor", 1)
            onCommitted: val => page.setOpt("touchpad:scroll_factor", val)
        }
    }

    Heading { text: "Per-device overrides" }

    Text {
        width: parent.width
        text: "Applied by reloading the Hyprland config. Your original epic-mouse-v1 entry stays in hyprland.conf; values set here are written to qs-settings.conf and win."
        wrapMode: Text.WordWrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }

    Repeater {
        model: page.devices

        Column {
            required property string modelData
            width: parent.width
            spacing: 2

            Text {
                topPadding: 8
                text: modelData
                elide: Text.ElideRight
                width: parent.width
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.bold: true
                color: Theme.accent
            }
            SettingRow {
                label: "Speed"
                Slider {
                    width: 280
                    from: -1; to: 1; stepSize: 0.05
                    showValue: true; decimals: 2
                    value: page.devVal(modelData, "sensitivity", 0)
                    onCommitted: val => page.setDev(modelData, "sensitivity", val)
                }
            }
            SettingRow {
                label: "Acceleration profile"
                Dropdown {
                    width: 200
                    model: ["adaptive (default)", "flat"]
                    currentIndex: page.devVal(modelData, "accel_profile", "adaptive") === "flat" ? 1 : 0
                    onActivated: i => page.setDev(modelData, "accel_profile", i === 1 ? "flat" : "adaptive")
                }
            }
            SettingRow {
                label: "Natural scrolling"
                Toggle {
                    checked: page.devVal(modelData, "natural_scroll", false) === true
                        || page.devVal(modelData, "natural_scroll", "") === "true"
                    onToggled: val => page.setDev(modelData, "natural_scroll", val ? "true" : "false")
                }
            }
        }
    }
}
