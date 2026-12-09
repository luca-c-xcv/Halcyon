import QtQuick
import Quickshell

// Lists and edits the Hyprland keybinds using scripts/binds.py.
Page {
    id: page
    property var binds: []
    property string query: ""
    property bool showWorkspaces: false
    property string message: ""
    // -2 = editor closed, -1 = adding a new shortcut, otherwise the index in `binds`
    property int editing: -2
    property var edMods: []
    property bool recording: false
    readonly property string script: Quickshell.shellPath("scripts/binds.py")
    readonly property string configPath: Quickshell.env("QS_HYPR_CONF") || Conf.dir + "/hyprland.conf"
    readonly property var modNames: [["SUPER", "Super"], ["CTRL", "Ctrl"], ["ALT", "Alt"], ["SHIFT", "Shift"]]

    function refresh() { listCmd.run([script, "list"]); }

    function isWorkspaceBind(b) {
        return /^(workspace|movetoworkspace|movetoworkspacesilent)$/.test(b.dispatcher) && /^(e[+-]\d|m[+-]\d|\d+)$/.test(b.arg);
    }

    function combo(b) {
        const names = { SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift" };
        const k = b.key.length === 1 ? b.key.toUpperCase() : b.key;
        return (b.submap ? "[" + b.submap + "] " : "") + b.mods.map(m => names[m] || m).concat([k]).join(" + ");
    }

    function describe(b) {
        if (b.comment) return b.comment;
        return b.dispatcher + (b.arg ? " " + b.arg : "");
    }

    readonly property var rows: {
        const q = query.trim().toLowerCase();
        const out = [];
        for (let i = 0; i < binds.length; i++) {
            const b = binds[i];
            if (!showWorkspaces && q === "" && isWorkspaceBind(b)) continue;
            if (q !== "" && (combo(b) + " " + describe(b) + " " + b.arg).toLowerCase().indexOf(q) < 0) continue;
            out.push({ index: i, bind: b });
        }
        return out;
    }

    function conflict() {
        const key = edKey.text.trim().toLowerCase();
        if (key === "") return "";
        const cur = editing >= 0 ? binds[editing] : null;
        const mods = edMods.slice().sort().join(" ");
        for (let i = 0; i < binds.length; i++) {
            const b = binds[i];
            if (i === editing || (cur && b.submap !== cur.submap) || (!cur && b.submap !== "")) continue;
            if (b.key.toLowerCase() === key && b.mods.slice().sort().join(" ") === mods)
                return "Already used by: " + describe(b);
        }
        return "";
    }

    function startEdit(i) {
        editing = i;
        recording = false;
        message = "";
        if (i >= 0) {
            const b = binds[i];
            edMods = b.mods.slice();
            edKey.text = b.key;
            edDisp.text = b.dispatcher;
            edArg.text = b.arg;
        } else {
            edMods = ["SUPER"];
            edKey.text = "";
            edDisp.text = "exec";
            edArg.text = "";
        }
    }

    function save() {
        const mods = edMods.join(" ");
        const key = edKey.text.trim();
        if (key === "" || edDisp.text.trim() === "") { message = "A key and a command are required"; return; }
        if (editing < 0) {
            actionCmd.run([script, "add", mods, key, edDisp.text, edArg.text]);
        } else {
            const b = binds[editing];
            actionCmd.run([script, "edit", "" + b.line, b.raw, mods, key, edDisp.text, edArg.text]);
        }
    }

    function qtKeyName(e) {
        const k = e.key;
        if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k);
        if (k >= Qt.Key_0 && k <= Qt.Key_9 && !(e.modifiers & Qt.ShiftModifier)) return String.fromCharCode(k);
        if (k >= Qt.Key_F1 && k <= Qt.Key_F12) return "F" + (k - Qt.Key_F1 + 1);
        const t = {};
        t[Qt.Key_Return] = "RETURN"; t[Qt.Key_Enter] = "RETURN"; t[Qt.Key_Space] = "space"; t[Qt.Key_Tab] = "TAB";
        t[Qt.Key_Backspace] = "BACKSPACE"; t[Qt.Key_Delete] = "DELETE"; t[Qt.Key_Left] = "left"; t[Qt.Key_Right] = "right";
        t[Qt.Key_Up] = "up"; t[Qt.Key_Down] = "down"; t[Qt.Key_Print] = "Print"; t[Qt.Key_Home] = "HOME"; t[Qt.Key_End] = "END";
        t[Qt.Key_PageUp] = "prior"; t[Qt.Key_PageDown] = "next"; t[Qt.Key_Insert] = "INSERT";
        t[Qt.Key_Minus] = "minus"; t[Qt.Key_Plus] = "plus"; t[Qt.Key_Equal] = "equal"; t[Qt.Key_Comma] = "comma"; t[Qt.Key_Period] = "period";
        t[Qt.Key_Slash] = "slash"; t[Qt.Key_Backslash] = "backslash"; t[Qt.Key_Semicolon] = "semicolon";
        t[Qt.Key_VolumeUp] = "XF86AudioRaiseVolume"; t[Qt.Key_VolumeDown] = "XF86AudioLowerVolume"; t[Qt.Key_VolumeMute] = "XF86AudioMute";
        t[Qt.Key_MonBrightnessUp] = "XF86MonBrightnessUp"; t[Qt.Key_MonBrightnessDown] = "XF86MonBrightnessDown";
        if (t[k]) return t[k];
        if (k === Qt.Key_Escape) return "ESCAPE";
        // anything else (shifted digits, odd symbols): the physical key code, understood by Hyprland as code:N
        return e.nativeScanCode > 0 ? "code:" + e.nativeScanCode : "";
    }

    Cmd {
        id: listCmd
        onFinished: text => { try { page.binds = JSON.parse(text); } catch (e) { page.binds = []; } }
    }
    Cmd {
        id: actionCmd
        onFinished: text => {
            if (text.trim() !== "ok") { page.message = text.trim() || "Could not save the Hyprland config"; page.refresh(); return; }
            reloadCmd.run(["hyprctl", "reload"]);
            page.editing = -2;
            page.message = "";
            page.refresh();
        }
    }
    Cmd { id: reloadCmd }

    Component.onCompleted: refresh()
    onVisibleChanged: if (visible) refresh()

    Heading { text: "Shortcuts" }
    Text {
        width: parent.width
        text: "Keybinds from " + page.configPath + ". Changes are written to that file (a .binds.bak backup is kept) and Hyprland reloads automatically."
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
        bottomPadding: 8
    }

    SettingRow {
        label: "Search"
        hint: "Filter by key or command"
        Field { width: 300; placeholder: "e.g. clipboard, Super + V"; onTextChanged: page.query = text }
    }
    SettingRow {
        label: "Workspace shortcuts"
        hint: "Show the many Super+number workspace binds"
        Toggle { checked: page.showWorkspaces; onToggled: v => page.showWorkspaces = v }
    }
    SettingRow {
        label: "New shortcut"
        Btn { label: "Add"; onClicked: page.startEdit(-1) }
    }

    Rectangle {
        visible: page.editing !== -2
        width: parent.width
        height: visible ? editor.implicitHeight + 24 : 0
        radius: Theme.radiusSm
        color: Theme.hover
        border.color: Theme.accent

        Column {
            id: editor
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            spacing: 10

            Text {
                text: page.editing < 0 ? "New shortcut" : "Edit: " + (page.editing >= 0 && page.binds[page.editing] ? page.describe(page.binds[page.editing]) : "")
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.bold: true
                elide: Text.ElideRight
                width: parent.width
            }

            Row {
                spacing: 6
                Repeater {
                    model: page.modNames
                    Btn {
                        required property var modelData
                        label: modelData[1]
                        primary: page.edMods.indexOf(modelData[0]) >= 0
                        onClicked: {
                            const m = page.edMods.slice();
                            const i = m.indexOf(modelData[0]);
                            if (i >= 0) m.splice(i, 1); else m.push(modelData[0]);
                            page.edMods = m;
                        }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "+"
                    color: Theme.muted
                    font.family: Theme.font
                }
                Field { id: edKey; width: 130; placeholder: "key, e.g. V" }
                Btn {
                    label: page.recording ? "Press keys…" : "Record"
                    primary: page.recording
                    onClicked: { page.recording = !page.recording; if (page.recording) recorder.forceActiveFocus(); }
                }
            }

            Row {
                spacing: 6
                Field { id: edDisp; width: 120; placeholder: "exec" }
                Field { id: edArg; width: editor.width - 126; placeholder: "command or argument" }
            }

            Text {
                visible: text !== ""
                width: parent.width
                text: page.message !== "" ? page.message : page.conflict()
                wrapMode: Text.Wrap
                color: page.message !== "" ? Theme.critical : Theme.warning
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 2
            }

            Row {
                spacing: 8
                Btn { label: "Save"; primary: true; onClicked: page.save() }
                Btn { label: "Cancel"; onClicked: { page.editing = -2; page.recording = false; page.message = ""; } }
            }
        }

        // Invisible item that grabs the key combination while "Record" is active
        Item {
            id: recorder
            focus: page.recording
            Keys.onPressed: e => {
                if (!page.recording) return;
                if ([Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta, Qt.Key_AltGr, Qt.Key_Super_L, Qt.Key_Super_R].indexOf(e.key) >= 0) { e.accepted = true; return; }
                const name = page.qtKeyName(e);
                const m = [];
                if (e.modifiers & Qt.MetaModifier) m.push("SUPER");
                if (e.modifiers & Qt.ControlModifier) m.push("CTRL");
                if (e.modifiers & Qt.AltModifier) m.push("ALT");
                if (e.modifiers & Qt.ShiftModifier) m.push("SHIFT");
                if (name !== "") { page.edMods = m; edKey.text = name; }
                page.recording = false;
                e.accepted = true;
            }
        }
    }

    Repeater {
        model: page.rows
        Item {
            required property var modelData
            width: parent.width
            height: 40

            Text {
                id: keys
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 250
                text: page.combo(modelData.bind)
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.bold: true
            }
            Text {
                anchors { left: keys.right; right: actions.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                text: page.describe(modelData.bind)
                elide: Text.ElideRight
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }
            Row {
                id: actions
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Btn { label: "Edit"; onClicked: page.startEdit(modelData.index) }
                Btn {
                    label: "Delete"
                    danger: true
                    onClicked: actionCmd.run([page.script, "del", "" + modelData.bind.line, modelData.bind.raw])
                }
            }
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Theme.hover }
        }
    }
}
