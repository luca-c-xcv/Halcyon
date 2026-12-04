import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Wayland

// Bluetooth devices opened from the bar: power, scan, connect / pair.
PanelWindow {
    id: popup
    property bool open: false

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: {
        if (!adapter || !adapter.enabled) return [];
        return adapter.devices.values.slice().sort((a, b) =>
            (b.connected - a.connected) || (b.paired - a.paired) || (a.name || "").localeCompare(b.name || ""));
    }

    onOpenChanged: if (adapter && adapter.enabled) adapter.discovering = open

    property real shown: (open) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
    implicitWidth: 380 + 2 * Theme.shadowPad
    implicitHeight: (Math.min(560, content.implicitHeight + 32)) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-bluetooth"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.open
        onCleared: popup.open = false
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: popup.shown
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: popup.open = false

        Flickable {
            anchors { fill: parent; margins: 16 }
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: content
                width: parent.width
                spacing: 8

                Row {
                    width: parent.width
                    spacing: 10
                    Text {
                        width: parent.width - power.width - 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Bluetooth" + (popup.adapter && popup.adapter.discovering ? "  (scanning…)" : "")
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 2
                        font.bold: true
                        color: Theme.text
                    }
                    Toggle {
                        id: power
                        anchors.verticalCenter: parent.verticalCenter
                        checked: popup.adapter ? popup.adapter.enabled : false
                        onToggled: v => { if (popup.adapter) popup.adapter.enabled = v; }
                    }
                }

                Text {
                    visible: popup.devices.length === 0
                    text: !popup.adapter ? "No Bluetooth adapter" : popup.adapter.enabled ? "No devices found" : "Bluetooth is off"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }

                Repeater {
                    model: popup.devices

                    Rectangle {
                        id: dev
                        required property var modelData
                        width: content.width
                        height: 44
                        radius: Theme.radiusSm
                        color: modelData.connected ? Theme.accentSoft
                             : (ma.containsMouse ? Theme.hover : "transparent")
                        Behavior on color { ColorAnimation { duration: Theme.fast } }

                        Column {
                            anchors { left: parent.left; leftMargin: 10; right: act.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            Text {
                                width: parent.width
                                text: dev.modelData.name || dev.modelData.address
                                elide: Text.ElideRight
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                color: dev.modelData.connected ? Theme.accent : Theme.text
                            }
                            Text {
                                text: (dev.modelData.connected ? "Connected" : dev.modelData.paired ? "Paired" : "Available")
                                    + (dev.modelData.batteryAvailable ? "  ·  \uf240 " + Math.round(dev.modelData.battery * 100) + "%" : "")
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 2
                                color: Theme.muted
                            }
                        }

                        Text {
                            id: act
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            text: !dev.modelData.paired ? "Pair" : dev.modelData.connected ? "Disconnect" : "Connect"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            color: Theme.muted
                        }

                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                const d = dev.modelData;
                                if (!d.paired) d.pair();
                                else if (d.connected) d.disconnect();
                                else d.connect();
                            }
                        }
                    }
                }

                Btn {
                    label: "\uf013  Advanced…"
                    onClicked: { popup.open = false; Quickshell.execDetached(["blueman-manager"]); }
                }
            }
        }
    }
}
