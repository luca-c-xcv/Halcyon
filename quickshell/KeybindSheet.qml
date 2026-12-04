import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Cheat sheet of the keybinds Hyprland currently has loaded (hyprctl binds -j), searchable.
PanelWindow {
    id: sheet
    property bool open: false
    property var binds: []
    property string filter: ""

    function toggle() { open = !open; }

    function mods(mask) {
        const names = [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]];
        return names.filter(n => (mask & n[0]) !== 0).map(n => n[1]);
    }

    function category(d) {
        if (d === "exec") return "Applications & commands";
        if (/workspace/.test(d)) return "Workspaces";
        if (/focus|window|float|fullscreen|kill|pin|group|pseudo|split|swap|resize|move|center/.test(d)) return "Windows";
        return "Other";
    }

    function describe(b) {
        if (b.description) return b.description;
        const a = (b.arg || "").trim();
        return b.dispatcher + (a ? " " + a : "");
    }

    readonly property var order: ["Applications & commands", "Windows", "Workspaces", "Other"]

    readonly property var rows: {
        const q = filter.trim().toLowerCase();
        const groups = {};
        for (const b of binds) {
            const keys = mods(b.modmask).concat([b.mouse ? b.key.replace("mouse:272", "left-drag").replace("mouse:273", "right-drag") : b.key]).join(" + ");
            const text = (b.submap ? "[" + b.submap + "] " : "") + describe(b);
            if (q !== "" && (keys + " " + text).toLowerCase().indexOf(q) < 0) continue;
            const c = category(b.dispatcher);
            (groups[c] = groups[c] || []).push({ kind: "bind", keys: keys, text: text });
        }
        const out = [];
        for (const c of order) {
            if (!groups[c]) continue;
            out.push({ kind: "header", title: c });
            for (const r of groups[c]) out.push(r);
        }
        return out;
    }

    onOpenChanged: {
        if (open) {
            input.text = "";
            input.forceActiveFocus();
            if (!loader.running) loader.running = true;
        }
    }

    Process {
        id: loader
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { sheet.binds = JSON.parse(this.text); } catch (e) { sheet.binds = []; }
            }
        }
    }

    property real shown: open ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: open || shown > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.55 * sheet.shown)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-keybinds"

    MouseArea { anchors.fill: parent; onClicked: sheet.open = false }

    Card {
        anchors.centerIn: parent
        width: Math.min(900, parent.width - 120)
        height: Math.min(780, parent.height - 120)
        radius: Theme.radiusXl
        shown: sheet.shown
        scale: 0.97 + 0.03 * sheet.shown

        MouseArea { anchors.fill: parent }

        Column {
            anchors { fill: parent; margins: 24 }
            spacing: 14

            Text {
                text: "\uf11c  Keybinds"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 5
                font.bold: true
                color: Theme.text
            }

            Rectangle {
                width: parent.width
                height: 44
                radius: Theme.radius
                color: Theme.hover

                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    color: Theme.text
                    selectionColor: Theme.accent
                    clip: true
                    focus: true
                    onTextChanged: sheet.filter = text
                    Keys.onEscapePressed: sheet.open = false
                    Keys.onDownPressed: list.flick(0, -900)
                    Keys.onUpPressed: list.flick(0, 900)
                }
                Text {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    visible: input.text === ""
                    text: "Filter by key or action…"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    color: Theme.muted
                }
            }

            ListView {
                id: list
                width: parent.width
                height: parent.height - 44 - 36 - 28
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: sheet.rows

                delegate: Item {
                    id: r
                    required property var modelData
                    width: ListView.view.width
                    height: modelData.kind === "header" ? 40 : 30

                    Text {
                        visible: r.modelData.kind === "header"
                        anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 4 }
                        text: r.modelData.title || ""
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 2
                        font.bold: true
                        color: Theme.accent
                    }
                    Row {
                        visible: r.modelData.kind === "bind"
                        anchors.fill: parent
                        spacing: 16
                        Text {
                            width: 280
                            anchors.verticalCenter: parent.verticalCenter
                            text: r.modelData.keys || ""
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.bold: true
                            color: Theme.text
                        }
                        Text {
                            width: parent.width - 296
                            anchors.verticalCenter: parent.verticalCenter
                            text: r.modelData.text || ""
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            color: Theme.muted
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: sheet.binds.length === 0 ? "Could not read binds (is hyprctl available?)" : "No matches"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }
            }

            Text {
                text: sheet.binds.length + " binds loaded  ·  Esc to close"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 2
                color: Theme.muted
            }
        }
    }
}
