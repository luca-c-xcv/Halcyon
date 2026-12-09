import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Removable drives: mount, open, unmount and safely eject.
PanelWindow {
    id: popup
    property bool open: false

    onOpenChanged: if (open) Devices.refresh()

    property real shown: (open) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
    implicitWidth: (popup.screen ? Math.min(380, popup.screen.width - 2 * Theme.edge) : 380) + 2 * Theme.shadowPad
    implicitHeight: (content.implicitHeight + 32) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-usb"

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

        Column {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 10

            Text {
                text: "Removable drives"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 2
                font.bold: true
                color: Theme.text
            }

            Text {
                visible: Devices.status !== ""
                width: content.width
                wrapMode: Text.WordWrap
                text: Devices.status
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                color: Devices.status.startsWith("Failed") ? Theme.critical : Theme.muted
            }

            Text {
                visible: Devices.list.length === 0
                text: "No removable drives. Plug in a USB stick or SD card and it appears here."
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: Theme.muted
            }

            Repeater {
                model: Devices.list

                Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool mounted: modelData.mount !== ""
                    width: content.width
                    height: 68
                    radius: Theme.radius
                    color: Theme.hover

                    Column {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 6

                        Text {
                            width: parent.width
                            text: "\uf287  " + card.modelData.label + "  ·  " + card.modelData.size
                                + "  ·  " + card.modelData.fstype
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            color: Theme.text
                        }

                        Row {
                            spacing: 6
                            Btn {
                                visible: !card.mounted
                                height: 26
                                label: "Mount"
                                enabled: !Devices.busy
                                onClicked: Devices.mount(card.modelData)
                            }
                            Btn {
                                visible: card.mounted
                                height: 26
                                label: "Open"
                                primary: true
                                onClicked: { popup.open = false; Devices.open(card.modelData); }
                            }
                            Btn {
                                visible: card.mounted
                                height: 26
                                label: "Unmount"
                                enabled: !Devices.busy
                                onClicked: Devices.unmount(card.modelData)
                            }
                            Btn {
                                height: 26
                                label: "\uf052  Eject"
                                enabled: !Devices.busy
                                onClicked: Devices.eject(card.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
