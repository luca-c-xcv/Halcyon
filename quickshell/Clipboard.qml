import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Clipboard history (cliphist). Click or Enter copies the entry back; the cross deletes it.
PanelWindow {
    id: clip
    property bool open: false
    property var entries: []
    property string query: ""

    readonly property var filtered: {
        const q = query.trim().toLowerCase();
        return q === "" ? entries : entries.filter(e => e.text.toLowerCase().indexOf(q) >= 0);
    }

    function refresh() { lister.run(["cliphist", "list"]); }

    function show() {
        const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        const target = Quickshell.screens.find(s => s.name === name);
        if (target) screen = target;
        input.text = "";
        refresh();
        open = true;
    }

    function toggle() { if (open) open = false; else show(); }

    function pick(entry) {
        open = false;
        if (!entry) return;
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" | cliphist decode | wl-copy', "sh", entry.raw]);
    }

    function remove(entry) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "sh", entry.raw]);
        entries = entries.filter(e => e.raw !== entry.raw);
    }

    function wipe() {
        Quickshell.execDetached(["cliphist", "wipe"]);
        entries = [];
    }

    Cmd {
        id: lister
        onFinished: text => {
            clip.entries = text.split("\n").filter(l => l !== "").slice(0, 300).map(l => {
                const tab = l.indexOf("\t");
                const preview = tab >= 0 ? l.slice(tab + 1) : l;
                const image = preview.startsWith("[[ binary data");
                return {
                    raw: l,
                    image: image,
                    text: image ? preview.replace("[[ binary data", "image").replace(" ]]", "") : preview
                };
            });
        }
    }

    property real shown: (open) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open) || shown > 0
    anchors { top: true }
    margins { top: 140 - Theme.shadowPad }
    implicitWidth: 640 + 2 * Theme.shadowPad
    implicitHeight: (480) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-clipboard"

    onOpenChanged: if (open) input.forceActiveFocus()

    HyprlandFocusGrab {
        windows: [clip]
        active: clip.open
        onCleared: clip.open = false
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: clip.shown
        border.color: Theme.border

        Row {
            id: top
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 10

            Rectangle {
                width: parent.width - wipeBtn.width - 10
                height: 44
                radius: Theme.radius
                color: Theme.hover

                Text {
                    id: glyph
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    text: "\uf0ea"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 2
                    color: Theme.muted
                }

                TextInput {
                    id: input
                    anchors { left: glyph.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    color: Theme.text
                    selectionColor: Theme.accent
                    clip: true
                    onTextChanged: { clip.query = text; list.currentIndex = 0; }
                    onAccepted: clip.pick(clip.filtered[list.currentIndex])
                    Keys.onEscapePressed: clip.open = false
                    Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                    Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                }

                Text {
                    anchors { left: input.left; verticalCenter: parent.verticalCenter }
                    visible: input.text === ""
                    text: "Search clipboard history…"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 1
                    color: Theme.muted
                }
            }

            Btn {
                id: wipeBtn
                height: 44
                label: "Clear all"
                danger: true
                onClicked: clip.wipe()
            }
        }

        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: parent.bottom; margins: 14 }
            clip: true
            spacing: 2
            currentIndex: 0
            boundsBehavior: Flickable.StopAtBounds
            model: clip.filtered

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 36
                radius: Theme.radiusSm
                color: ListView.isCurrentItem ? Theme.accentSoft
                     : (rowMa.containsMouse ? Theme.hover : "transparent")
                Behavior on color { ColorAnimation { duration: Theme.fast } }

                MouseArea {
                    id: rowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: clip.pick(row.modelData)
                }

                Text {
                    anchors { left: parent.left; leftMargin: 12; right: del.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: (row.modelData.image ? "\uf03e  " : "") + row.modelData.text.replace(/\s+/g, " ")
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.text
                }

                Text {
                    id: del
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "\uf00d"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: delMa.containsMouse ? Theme.critical : Theme.muted
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    MouseArea {
                        id: delMa
                        anchors { fill: parent; margins: -6 }
                        hoverEnabled: true
                        onClicked: clip.remove(row.modelData)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: list.count === 0
                text: "History is empty.\nNeeds cliphist and wl-clipboard."
                horizontalAlignment: Text.AlignHCenter
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: Theme.muted
            }
        }
    }
}
