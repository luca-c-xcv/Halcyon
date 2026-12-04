import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: center
    required property var hub
    property var collapsed: ({})
    // "Clear all" / "clear app" first slide the cards out, then dismiss them.
    property bool clearing: false
    property string clearingApp: ""

    function leave(app) {
        if (app === "") clearing = true; else clearingApp = app;
        leaveTimer.restart();
    }
    Timer {
        id: leaveTimer
        interval: Theme.normal + 40
        onTriggered: {
            if (center.clearing) center.hub.clearAll(); else center.hub.dismissApp(center.clearingApp);
            center.clearing = false;
            center.clearingApp = "";
        }
    }
    property string q: search.text.trim().toLowerCase()
    // false = current notifications, true = searchable history of everything received
    property bool showHistory: false

    readonly property var historyShown: hub.history.filter(
        e => q === "" || (e.app + " " + e.summary + " " + e.body).toLowerCase().indexOf(q) >= 0)

    function stamp(ms) {
        const d = new Date(ms);
        const today = new Date();
        const t = Qt.formatTime(d, "HH:mm");
        return d.toDateString() === today.toDateString() ? t : Qt.formatDate(d, "d MMM") + " " + t;
    }

    // Notifications grouped by app, newest group first, filtered by the search box.
    readonly property var groups: {
        const by = {};
        const order = [];
        for (const n of hub.list) {
            if (q !== "" && (n.appName + " " + n.summary + " " + n.body).toLowerCase().indexOf(q) < 0) continue;
            if (!by[n.appName]) { by[n.appName] = { app: n.appName, items: [] }; order.push(n.appName); }
            by[n.appName].items.push(n);
        }
        return order.map(a => by[a]);
    }

    property real shown: (hub.centerOpen) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (hub.centerOpen) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
    implicitWidth: 450 + 2 * Theme.shadowPad
    implicitHeight: (600) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: hub.centerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-center"

    HyprlandFocusGrab {
        windows: [center]
        active: center.hub.centerOpen
        onCleared: center.hub.centerOpen = false
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: center.shown
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: center.hub.centerOpen = false

        Column {
            anchors { fill: parent; margins: 16 }
            spacing: 12

            Row {
                width: parent.width
                spacing: 12

                Text {
                    width: parent.width - dndRow.width - clear.width - 24
                    text: "Notifications"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    font.bold: true
                    color: Theme.text
                }

                Row {
                    id: dndRow
                    spacing: 6
                    Text {
                        text: "DND"
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        color: Theme.muted
                    }
                    Rectangle {
                        width: 36; height: 20; radius: Theme.radius
                        color: center.hub.dnd ? Theme.accent : Theme.hover
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle {
                            width: 16; height: 16; radius: 8; y: 2
                            x: center.hub.dnd ? 18 : 2
                            color: Theme.text
                            Behavior on x { NumberAnimation { duration: 100 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: center.hub.dnd = !center.hub.dnd
                        }
                    }
                }

                Text {
                    id: clear
                    text: center.showHistory ? "Clear history" : "Clear all"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.accent
                    MouseArea {
                        anchors.fill: parent
                        onClicked: center.showHistory ? center.hub.clearHistory() : center.leave("")
                    }
                }
            }

            Row {
                spacing: 8
                Btn { label: "Current"; primary: !center.showHistory; onClicked: center.showHistory = false }
                Btn { label: "History (" + center.hub.history.length + ")"; primary: center.showHistory; onClicked: center.showHistory = true }
            }

            Field {
                id: search
                width: parent.width
                placeholder: center.showHistory ? "Search history…" : "Search notifications…"
            }

            ListView {
                visible: center.showHistory
                width: parent.width
                height: parent.height - 40 - 44 - 44
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: center.showHistory ? center.historyShown : []

                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: hcol.implicitHeight + 16
                    radius: Theme.radiusSm
                    color: Theme.hover
                    border.width: modelData.critical ? 1 : 0
                    border.color: Theme.critical

                    Column {
                        id: hcol
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        spacing: 2
                        Row {
                            width: parent.width
                            Text {
                                width: parent.width - stampText.implicitWidth
                                text: modelData.app
                                elide: Text.ElideRight
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                color: Theme.accent
                            }
                            Text {
                                id: stampText
                                text: center.stamp(modelData.time)
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                color: Theme.muted
                            }
                        }
                        Text {
                            width: parent.width
                            text: modelData.summary
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.bold: true
                            color: Theme.text
                        }
                        Text {
                            visible: modelData.body !== ""
                            width: parent.width
                            text: modelData.body.replace(/<[^>]*>/g, "")
                            maximumLineCount: 2
                            wrapMode: Text.Wrap
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            color: Theme.muted
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: parent.count === 0
                    text: search.text !== "" ? "No matches" : "History is empty"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }
            }

            ListView {
                id: groupsView
                visible: !center.showHistory
                width: parent.width
                height: parent.height - 40 - 44 - 44 - (mutedRow.visible ? mutedRow.height + 12 : 0)
                spacing: 12
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: center.groups

                delegate: Column {
                    id: group
                    required property var modelData
                    readonly property bool folded: center.collapsed[modelData.app] === true
                    width: ListView.view.width
                    spacing: 6

                    Row {
                        width: parent.width
                        spacing: 8

                        Text {
                            width: parent.width - actions.width - 8
                            text: (group.folded ? "\uf054  " : "\uf078  ") + group.modelData.app
                                + "  (" + group.modelData.items.length + ")"
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.bold: true
                            color: Theme.text
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    center.collapsed[group.modelData.app] = !group.folded;
                                    center.collapsed = Object.assign({}, center.collapsed);
                                }
                            }
                        }

                        Row {
                            id: actions
                            spacing: 12
                            Text {
                                readonly property string rule: center.hub.ruleOf(group.modelData.app)
                                text: rule === "silent" ? "\uf6a9" : rule === "priority" ? "\uf005"
                                    : rule === "quiet" ? "\uf070" : "\uf0f3"
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                color: rule === "normal" ? Theme.muted : Theme.accent
                                MouseArea {
                                    anchors { fill: parent; margins: -4 }
                                    onClicked: center.hub.nextRule(group.modelData.app)
                                }
                            }
                            Text {
                                text: "\uf1f6"
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                color: Theme.muted
                                MouseArea {
                                    anchors { fill: parent; margins: -4 }
                                    onClicked: center.hub.setMuted(group.modelData.app, true)
                                }
                            }
                            Text {
                                text: "\uf00d"
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                color: Theme.muted
                                MouseArea {
                                    anchors { fill: parent; margins: -4 }
                                    onClicked: center.leave(group.modelData.app)
                                }
                            }
                        }
                    }

                    Repeater {
                        model: group.folded ? [] : group.modelData.items

                        NotificationCard {
                            required property var modelData
                            n: modelData
                            hub: center.hub
                            showApp: false
                            forceDismiss: center.clearing || center.clearingApp === modelData.appName
                            width: group.width
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: parent.count === 0
                    text: search.text !== "" ? "No matches" : "No notifications"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }
            }

            Flow {
                id: mutedRow
                width: parent.width
                spacing: 6
                visible: !center.showHistory && Object.keys(Conf.muted).length > 0

                Text {
                    text: "Muted:"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    color: Theme.muted
                }
                Repeater {
                    model: Object.keys(Conf.muted)

                    Rectangle {
                        required property string modelData
                        width: mutedLabel.implicitWidth + 16
                        height: 22
                        radius: 11
                        color: Theme.hover
                        Text {
                            id: mutedLabel
                            anchors.centerIn: parent
                            text: parent.modelData + "  \uf00d"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 2
                            color: Theme.text
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: center.hub.setMuted(parent.modelData, false)
                        }
                    }
                }
            }
        }
    }
}
