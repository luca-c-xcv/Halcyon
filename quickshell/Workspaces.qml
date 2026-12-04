import QtQuick
import Quickshell
import Quickshell.Hyprland

// Existing workspaces only, each showing its windows as app icons.
//   left click  focus window     middle click  close window     right click  window menu
Item {
    id: root
    implicitWidth: row.implicitWidth
    implicitHeight: itemH

    // Settings > Bar > Workspace style: icons (number + app icons), iconsonly, numbers, dots
    readonly property string style: Conf.bar.wsStyle ? Conf.bar.wsStyle : "icons"
    readonly property int itemH: Math.round(Theme.barFontSize * 2)
    readonly property int iconSize: Math.round(Theme.barFontSize * 1.4)

    // The delegate of the focused workspace; the highlight slides to it.
    property Item activeItem: null

    // Secondary bars list only the workspaces of their own monitor ("" = all)
    property string monitorName: ""

    signal menuRequested(var toplevel, real x)

    readonly property var ids: {
        const set = {};
        const list = Hyprland.workspaces.values;
        const mine = monitorName === "" ? null : Hyprland.monitors.values.find(m => m.name === monitorName);
        for (let i = 0; i < list.length; i++)
            if (list[i].id > 0 && (!mine || (list[i].monitor && list[i].monitor.name === monitorName)))
                set[list[i].id] = true;
        if (mine) {
            if (mine.activeWorkspace && mine.activeWorkspace.id > 0) set[mine.activeWorkspace.id] = true;
        } else if (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0) {
            set[Hyprland.focusedWorkspace.id] = true;
        }
        return Object.keys(set).map(Number).sort((x, y) => x - y);
    }

    function addr(t) { return t.address.startsWith("0x") ? t.address : "0x" + t.address; }

    function appClass(t) {
        if (t.lastIpcObject && t.lastIpcObject.class) return t.lastIpcObject.class;
        return t.wayland && t.wayland.appId ? t.wayland.appId : "";
    }

    // Empty when the app has no icon in the theme; the bar then shows a letter badge instead.
    function iconFor(t) {
        const cls = appClass(t);
        if (cls === "") return "";
        const entry = DesktopEntries.heuristicLookup(cls);
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : cls.toLowerCase(), true);
    }

    // The window class is often not known yet when the window opens.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openwindow" || event.name === "windowtitlev2") refresh.restart();
        }
    }
    Timer { id: refresh; interval: 300; onTriggered: Hyprland.refreshToplevels() }

    Rectangle {
        height: root.itemH
        radius: height / 2
        color: Theme.accentSoft
        border.width: 1
        border.color: Theme.accent
        opacity: root.activeItem ? 1 : 0
        x: root.activeItem ? root.activeItem.x : 0
        width: root.activeItem ? root.activeItem.width : 0
        Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    }

    Row {
    id: row
    spacing: 6

    Repeater {
        model: root.ids

        Rectangle {
            id: ws
            required property int modelData
            readonly property int wsId: modelData
            readonly property bool active: Hyprland.focusedWorkspace !== null
                && Hyprland.focusedWorkspace.id === wsId
            readonly property var windows: Hyprland.toplevels.values.filter(
                t => t.workspace && t.workspace.id === wsId)

            // Shown on another monitor but not focused
            readonly property bool visibleElsewhere: !active && Hyprland.monitors.values.some(
                m => m.activeWorkspace && m.activeWorkspace.id === wsId)

            width: root.style === "dots" ? Math.max(root.itemH - 4, 20) : content.implicitWidth + 16
            height: root.itemH
            radius: height / 2
            color: visibleElsewhere ? Theme.accentFaint : bg.containsMouse && !active ? Theme.hover : "transparent"
            border.width: visibleElsewhere ? 1 : 0
            border.color: Theme.accent
            Behavior on color { ColorAnimation { duration: Theme.fast } }

            onActiveChanged: if (active) root.activeItem = ws
            Component.onCompleted: if (active) root.activeItem = ws
            Component.onDestruction: if (root.activeItem === ws) root.activeItem = null

            Behavior on width { NumberAnimation { duration: Theme.fast } }

            MouseArea {
                id: bg
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Hyprland.dispatch("workspace " + ws.wsId)
            }

            Row {
                id: content
                anchors.centerIn: parent
                spacing: 6

                // dots style: one dot per workspace
                Rectangle {
                    visible: root.style === "dots"
                    anchors.verticalCenter: parent.verticalCenter
                    width: ws.active ? 10 : 8
                    height: width
                    radius: width / 2
                    color: ws.active || ws.visibleElsewhere ? Theme.accent
                        : ws.windows.length > 0 ? Theme.text : Theme.muted
                    opacity: ws.active || ws.windows.length > 0 || ws.visibleElsewhere ? 1 : 0.5
                    Behavior on width { NumberAnimation { duration: Theme.fast } }
                }

                Text {
                    visible: root.style === "numbers" || root.style === "icons"
                        || (root.style === "iconsonly" && ws.windows.length === 0)
                    anchors.verticalCenter: parent.verticalCenter
                    text: ws.wsId
                    font.family: Theme.font
                    font.pixelSize: Theme.barFontSize
                    font.bold: ws.active
                    color: ws.active ? Theme.accent : (ws.windows.length > 0 ? Theme.text : Theme.muted)
                }

                Repeater {
                    model: root.style === "icons" || root.style === "iconsonly" ? ws.windows : []

                    Item {
                        id: app
                        required property var modelData
                        readonly property bool focused: Hyprland.activeToplevel === modelData
                        width: root.iconSize; height: root.iconSize
                        anchors.verticalCenter: parent.verticalCenter

                        Rectangle {
                            anchors { fill: parent; margins: -2 }
                            radius: 5
                            color: app.focused || appArea.containsMouse ? Theme.hover : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.fast } }
                            border.width: app.focused ? 1 : 0
                            border.color: Theme.accent
                        }

                        Image {
                            id: icon
                            anchors.fill: parent
                            source: root.iconFor(app.modelData)
                            sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: icon.status !== Image.Ready
                            radius: 4
                            color: Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: root.appClass(app.modelData).charAt(0).toUpperCase() || "?"
                                font.family: Theme.font
                                font.pixelSize: Math.round(root.iconSize * 0.6)
                                font.bold: true
                                color: Theme.textOnAccent
                            }
                        }

                        MouseArea {
                            id: appArea
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onClicked: mouse => {
                                const a = root.addr(app.modelData);
                                if (mouse.button === Qt.MiddleButton) Hyprland.dispatch("closewindow address:" + a);
                                else if (mouse.button === Qt.RightButton)
                                    root.menuRequested(app.modelData, app.mapToItem(null, 0, 0).x);
                                else Hyprland.dispatch("focuswindow address:" + a);
                            }
                        }
                    }
                }
            }
        }
    }
}
}
