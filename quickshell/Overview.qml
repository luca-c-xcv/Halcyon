import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Workspace overview: a miniature of every workspace (drag a window onto another workspace to move it)
// and a list of all open windows. `qs ipc call overview toggle`.
PanelWindow {
    id: ov
    property bool open: false

    screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name)
        ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-overview"

    property real shown: open ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: open || shown > 0

    onOpenChanged: if (open) {
        Hyprland.refreshMonitors();
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
    }

    readonly property var windows: Hyprland.toplevels.values.filter(t => t.workspace)

    // Existing workspaces, the focused one, and the first free id so a window can be moved to a new workspace
    readonly property var wsIds: {
        const set = {};
        for (const w of Hyprland.workspaces.values) if (w.id > 0) set[w.id] = true;
        if (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0) set[Hyprland.focusedWorkspace.id] = true;
        const ids = Object.keys(set).map(Number).sort((a, b) => a - b);
        let free = 1;
        while (set[free]) free++;
        if (free <= 10) ids.push(free);
        return ids;
    }

    function addr(t) { return t.address.startsWith("0x") ? t.address : "0x" + t.address; }
    function appClass(t) {
        if (t.lastIpcObject && t.lastIpcObject.class) return t.lastIpcObject.class;
        return t.wayland && t.wayland.appId ? t.wayland.appId : "";
    }
    function iconFor(t) {
        const cls = appClass(t);
        if (cls === "") return "";
        const entry = DesktopEntries.heuristicLookup(cls);
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : cls.toLowerCase(), true);
    }
    function monitorOf(id) {
        const w = Hyprland.workspaces.values.find(x => x.id === id);
        return w && w.monitor ? w.monitor : Hyprland.focusedMonitor;
    }
    function focusWindow(t) {
        Hyprland.dispatch("focuswindow address:" + addr(t));
        ov.open = false;
    }
    function closeWindow(t) {
        Hyprland.dispatch("closewindow address:" + addr(t));
        refreshTimer.restart();
    }
    Timer { id: refreshTimer; interval: 400; onTriggered: Hyprland.refreshToplevels() }

    HyprlandFocusGrab {
        windows: [ov]
        active: ov.open
        onCleared: ov.open = false
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5 * ov.shown)
        MouseArea { anchors.fill: parent; onClicked: ov.open = false }
    }

    Card {
        id: panel
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 1280)
        height: Math.min(parent.height - 80, 780)
        shown: ov.shown
        focus: true
        Keys.onEscapePressed: ov.open = false
        MouseArea { anchors.fill: parent }

        readonly property int listW: 330
        readonly property int cols: 3
        readonly property real cellW: (width - listW - 24 * 3 - 12 * (cols - 1)) / cols

        Flickable {
            id: gridView
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 24 }
            width: panel.width - panel.listW - 72
            contentHeight: grid.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Grid {
                id: grid
                columns: panel.cols
                spacing: 12

                Repeater {
                    model: ov.wsIds

                    Item {
                        id: cell
                        required property int modelData
                        readonly property var mon: ov.monitorOf(modelData)
                        readonly property real logW: mon ? mon.width / Math.max(0.1, mon.scale) : 1920
                        readonly property real logH: mon ? mon.height / Math.max(0.1, mon.scale) : 1080
                        readonly property real area: width - 12
                        readonly property real k: area / logW
                        readonly property bool focusedWs: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === modelData
                        property bool dragging: false
                        width: panel.cellW
                        height: 26 + logH * k + 12
                        z: dragging ? 10 : 0

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radius
                            color: drop.containsDrag ? Theme.accentSoft : Theme.hover
                            border.width: cell.focusedWs || drop.containsDrag ? 2 : 1
                            border.color: cell.focusedWs || drop.containsDrag ? Theme.accent : Theme.border
                            Behavior on color { ColorAnimation { duration: Theme.fast } }
                        }

                        Text {
                            x: 10; y: 5
                            text: "Workspace " + cell.modelData
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.bold: cell.focusedWs
                            color: cell.focusedWs ? Theme.accent : Theme.muted
                        }
                        MouseArea {
                            anchors { left: parent.left; right: parent.right; top: parent.top }
                            height: 26 + cell.logH * cell.k
                            z: -1
                            onClicked: { Hyprland.dispatch("workspace " + cell.modelData); ov.open = false; }
                        }

                        DropArea {
                            id: drop
                            anchors.fill: parent
                            onDropped: d => {
                                if (d.source && d.source.toplevel)
                                    Hyprland.dispatch("movetoworkspacesilent " + cell.modelData + ",address:" + ov.addr(d.source.toplevel));
                                refreshTimer.restart();
                            }
                        }

                        Item {
                            x: 6; y: 26
                            width: cell.area; height: cell.logH * cell.k

                            Repeater {
                                model: ov.windows.filter(t => t.workspace.id === cell.modelData && t.lastIpcObject && t.lastIpcObject.at)

                                Item {
                                    id: slot
                                    required property var modelData
                                    readonly property var toplevel: modelData
                                    readonly property var at: modelData.lastIpcObject.at
                                    readonly property var sz: modelData.lastIpcObject.size
                                    x: (at[0] - (cell.mon ? cell.mon.x : 0)) * cell.k
                                    y: (at[1] - (cell.mon ? cell.mon.y : 0)) * cell.k
                                    width: Math.max(18, sz[0] * cell.k)
                                    height: Math.max(18, sz[1] * cell.k)

                                    Rectangle {
                                        id: body
                                        width: parent.width; height: parent.height
                                        radius: 4
                                        color: Theme.cardBg
                                        border.width: 1
                                        border.color: Hyprland.activeToplevel === slot.toplevel ? Theme.accent : Theme.border
                                        opacity: grab.drag.active ? 0.85 : 1
                                        Drag.active: grab.drag.active
                                        Drag.source: slot
                                        Drag.hotSpot: Qt.point(width / 2, height / 2)
                                        property alias toplevel: slot.toplevel

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 2
                                            width: parent.width - 6
                                            Image {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: Math.min(32, body.height - 16, body.width - 8)
                                                height: width
                                                visible: width > 10
                                                source: ov.iconFor(slot.toplevel)
                                                sourceSize: Qt.size(64, 64)
                                                fillMode: Image.PreserveAspectFit
                                            }
                                            Text {
                                                width: parent.width
                                                visible: body.height > 44
                                                horizontalAlignment: Text.AlignHCenter
                                                text: slot.toplevel.title
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                font.family: Theme.font
                                                font.pixelSize: Theme.fontSize - 3
                                                color: Theme.text
                                            }
                                        }

                                        MouseArea {
                                            id: grab
                                            anchors.fill: parent
                                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                            drag.target: body
                                            drag.threshold: 6
                                            onPressed: cell.dragging = true
                                            onClicked: mouse => {
                                                if (mouse.button === Qt.MiddleButton) ov.closeWindow(slot.toplevel);
                                                else ov.focusWindow(slot.toplevel);
                                            }
                                            onReleased: {
                                                body.Drag.drop();
                                                body.x = 0;
                                                body.y = 0;
                                                cell.dragging = false;
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- All open windows
        Rectangle {
            id: listPane
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 24 }
            width: panel.listW
            radius: Theme.radius
            color: Theme.hover

            Text {
                id: listTitle
                x: 12; y: 10
                text: "Windows (" + ov.windows.length + ")"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 1
                font.bold: true
                color: Theme.text
            }

            ListView {
                anchors { left: parent.left; right: parent.right; top: listTitle.bottom; bottom: parent.bottom; margins: 8; topMargin: 8 }
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: ov.windows.slice().sort((a, b) => a.workspace.id - b.workspace.id)

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    width: ListView.view.width
                    height: 46
                    radius: Theme.radiusSm
                    color: rowArea.containsMouse ? Theme.accentSoft : "transparent"
                    border.width: Hyprland.activeToplevel === modelData ? 1 : 0
                    border.color: Theme.accent

                    Image {
                        id: rowIcon
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28; height: 28
                        source: ov.iconFor(row.modelData)
                        sourceSize: Qt.size(56, 56)
                        fillMode: Image.PreserveAspectFit
                    }
                    Column {
                        anchors { left: rowIcon.right; leftMargin: 10; right: badge.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        Text {
                            width: parent.width
                            text: row.modelData.title !== "" ? row.modelData.title : ov.appClass(row.modelData)
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            color: Theme.text
                        }
                        Text {
                            width: parent.width
                            text: ov.appClass(row.modelData)
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 3
                            color: Theme.muted
                        }
                    }
                    Rectangle {
                        id: badge
                        anchors { right: closeBtn.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        width: wsText.implicitWidth + 12; height: 20; radius: 10
                        color: Theme.accentSoft
                        Text {
                            id: wsText
                            anchors.centerIn: parent
                            text: row.modelData.workspace.id < 0 ? "special" : row.modelData.workspace.id
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 3
                            color: Theme.accent
                        }
                    }
                    Text {
                        id: closeBtn
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: "\uf00d"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        color: Theme.muted
                        MouseArea {
                            anchors { fill: parent; margins: -6 }
                            onClicked: ov.closeWindow(row.modelData)
                        }
                    }
                    MouseArea {
                        id: rowArea
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: badge.left }
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: mouse => mouse.button === Qt.MiddleButton ? ov.closeWindow(row.modelData) : ov.focusWindow(row.modelData)
                    }
                }
            }
        }

        Text {
            anchors { left: parent.left; bottom: parent.bottom; margins: 8; leftMargin: 24 }
            text: "Click: focus  ·  drag a window onto a workspace to move it  ·  middle-click: close  ·  Esc"
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 3
            color: Theme.muted
        }
    }
}
