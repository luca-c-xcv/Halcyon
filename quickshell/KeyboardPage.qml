import QtQuick
import Quickshell

Page {
    id: page

    readonly property var optionNames: [
        "input:kb_layout", "input:kb_variant", "input:kb_options",
        "input:repeat_rate", "input:repeat_delay", "input:numlock_by_default"
    ]
    property var vals: ({})
    property var layouts: []

    function load() {
        reader.run(["sh", "-c",
            'for o in ' + optionNames.join(" ") + '; do hyprctl -j getoption "$o" | tr -d "\\n"; echo; done']);
        if (layouts.length === 0) layoutReader.run(["localectl", "list-x11-keymap-layouts"]);
    }

    function parse(text) {
        const out = {};
        for (const line of text.split("\n")) {
            if (!line.trim()) continue;
            try {
                const o = JSON.parse(line);
                let v;
                if (o.str !== undefined) v = o.str;
                else if (o.int !== undefined) v = o.int;
                else if (o.float !== undefined) v = o.float;
                out[o.option.slice(6)] = v;
            } catch (e) { }
        }
        vals = out;
    }

    function v(key, def) { return vals[key] !== undefined && vals[key] !== "[[EMPTY]]" ? vals[key] : def; }

    function setOpt(key, value) {
        const text = typeof value === "boolean" ? (value ? "true" : "false") : String(value);
        Quickshell.execDetached(["hyprctl", "keyword", "input:" + key, text]);
        Conf.setInput(key, text);
        const c = Object.assign({}, vals);
        c[key] = typeof value === "boolean" ? (value ? 1 : 0) : value;
        vals = c;
    }

    Component.onCompleted: load()
    onVisibleChanged: if (visible) load()

    Cmd { id: reader; onFinished: text => page.parse(text) }
    Cmd {
        id: layoutReader
        onFinished: text => page.layouts = text.split("\n").filter(l => l.trim() !== "")
    }

    Heading { text: "Keyboard" }

    SettingRow {
        label: "Layouts"
        hint: "Comma separated, e.g. us,it  (switch with the option below)"
        Row {
            spacing: 8
            Field {
                id: layoutField
                width: 200
                text: page.v("kb_layout", "us")
                onAccepted: t => page.setOpt("kb_layout", t)
            }
            Btn { label: "Apply"; onClicked: page.setOpt("kb_layout", layoutField.text) }
        }
    }

    SettingRow {
        label: "Add a layout"
        Dropdown {
            width: 200
            model: page.layouts
            currentIndex: -1
            onActivated: i => {
                const l = page.layouts[i];
                const cur = layoutField.text.split(",").filter(x => x !== "");
                if (cur.indexOf(l) < 0) cur.push(l);
                layoutField.text = cur.join(",");
            }
        }
    }

    SettingRow {
        label: "Variant"
        hint: "Per layout, comma separated (e.g. ,intl). Empty = default"
        Row {
            spacing: 8
            Field {
                id: variantField
                width: 200
                text: page.v("kb_variant", "")
            }
            Btn { label: "Apply"; onClicked: page.setOpt("kb_variant", variantField.text) }
        }
    }

    SettingRow {
        label: "Options"
        hint: "XKB options, e.g. grp:alt_shift_toggle, caps:escape, ctrl:nocaps"
        Row {
            spacing: 8
            Field {
                id: optField
                width: 200
                text: page.v("kb_options", "")
            }
            Btn { label: "Apply"; onClicked: page.setOpt("kb_options", optField.text) }
        }
    }

    Heading { text: "Typing" }

    SettingRow {
        label: "Repeat rate"
        hint: "Characters per second"
        Slider {
            width: 280
            from: 5; to: 80; stepSize: 1
            showValue: true
            value: page.v("repeat_rate", 25)
            onCommitted: val => page.setOpt("repeat_rate", val)
        }
    }

    SettingRow {
        label: "Repeat delay"
        hint: "Milliseconds before repeating starts"
        Slider {
            width: 280
            from: 100; to: 1000; stepSize: 25
            showValue: true; suffix: " ms"
            value: page.v("repeat_delay", 600)
            onCommitted: val => page.setOpt("repeat_delay", val)
        }
    }

    SettingRow {
        label: "NumLock on at start"
        Toggle {
            checked: page.v("numlock_by_default", 0) === 1
            onToggled: val => page.setOpt("numlock_by_default", val)
        }
    }
}
