import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Window menu opened by right-clicking an app icon in the bar.
PanelWindow {
    id: menu
    property bool open: false
    property var toplevel: null
    property real posX: 0

    readonly property string addr: toplevel ? (toplevel.address.startsWith("0x") ? toplevel.address : "0x" + toplevel.address) : ""
    readonly property int currentWs: toplevel && toplevel.workspace ? toplevel.workspace.id : -1
    // Other existing workspaces plus one new one at the end.
    readonly property var targets: {
        const ids = Hyprland.workspaces.values.filter(w => w.id > 0).map(w => w.id).sort((a, b) => a - b);
        const out = ids.filter(id => id !== currentWs).map(id => ({ id: id, label: String(id) }));
        out.push({ id: (ids.length ? ids[ids.length - 1] : 0) + 1, label: "new" });
        return out;
    }

    function show(t, x) {
        toplevel = t;
        posX = x;
        open = true;
    }

    function dispatch(cmd) {
        Hyprland.dispatch(cmd);
        open = false;
    }

    property real shown: (open && toplevel !== null) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open && toplevel !== null) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; left: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; left: Math.max(12, posX + 12 - 10) - Theme.shadowPad }
    implicitWidth: 230 + 2 * Theme.shadowPad
    implicitHeight: (col.implicitHeight + 16) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-appmenu"

    HyprlandFocusGrab {
        windows: [menu]
        active: menu.open
        onCleared: menu.open = false
    }

    component Entry: Rectangle {
        id: it
        property string icon: ""
        property string label: ""
        property bool danger: false
        signal clicked()
        width: parent.width
        height: 32
        radius: Theme.radiusSm
        color: ma.containsMouse ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fast } }

        Row {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 10
            Text {
                width: 18
                text: it.icon
                horizontalAlignment: Text.AlignHCenter
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: it.danger ? Theme.critical : Theme.muted
            }
            Text {
                text: it.label
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: it.danger ? Theme.critical : Theme.text
            }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: it.clicked() }
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: menu.shown
        radius: Theme.radius
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: menu.open = false

        Column {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            spacing: 2

            Text {
                width: parent.width
                leftPadding: 4
                bottomPadding: 4
                text: menu.toplevel ? menu.toplevel.title : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                font.bold: true
                color: Theme.muted
            }

            Entry { icon: "\uf06e"; label: "Focus"; onClicked: menu.dispatch("focuswindow address:" + menu.addr) }
            Entry {
                icon: "\uf2d2"; label: "Toggle floating"
                onClicked: menu.dispatch("togglefloating address:" + menu.addr)
            }
            Entry {
                icon: "\uf065"; label: "Fullscreen"
                onClicked: {
                    Hyprland.dispatch("focuswindow address:" + menu.addr);
                    menu.dispatch("fullscreen 0");
                }
            }
            Entry { icon: "\uf08d"; label: "Pin"; onClicked: menu.dispatch("pin address:" + menu.addr) }

            Text {
                topPadding: 6
                leftPadding: 4
                text: "Move to workspace"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 2
                color: Theme.muted
            }

            Flow {
                width: parent.width
                spacing: 6

                Repeater {
                    model: menu.targets

                    Rectangle {
                        required property var modelData
                        width: wsLabel.implicitWidth + 16
                        height: 26
                        radius: Theme.radiusSm
                        color: wsMa.containsMouse ? Theme.hover : Theme.hover
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Text {
                            id: wsLabel
                            anchors.centerIn: parent
                            text: parent.modelData.label
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            color: Theme.text
                        }
                        MouseArea {
                            id: wsMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: menu.dispatch("movetoworkspacesilent " + parent.modelData.id + ",address:" + menu.addr)
                        }
                    }
                }
            }

            Item { width: 1; height: 4 }

            Entry {
                icon: "\uf00d"; label: "Close"; danger: true
                onClicked: menu.dispatch("closewindow address:" + menu.addr)
            }
        }
    }
}
