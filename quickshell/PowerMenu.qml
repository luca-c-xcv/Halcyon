import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: menu
    property bool open: false
    signal lockRequested()

    visible: open
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.5)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-power"

    function run(cmd) {
        open = false;
        if (cmd === null) lockRequested();
        else Quickshell.execDetached(cmd);
    }

    readonly property var entries: [
        { icon: "\uf023", label: "Lock", cmd: null },
        { icon: "\uf186", label: "Suspend", cmd: ["systemctl", "suspend"] },
        { icon: "\uf2dc", label: "Hibernate", cmd: ["systemctl", "hibernate"] },
        { icon: "\uf08b", label: "Log out", cmd: ["hyprctl", "dispatch", "exit"] },
        { icon: "\uf021", label: "Restart", cmd: ["systemctl", "reboot"] },
        { icon: "\uf011", label: "Shut down", cmd: ["systemctl", "poweroff"] }
    ]

    onOpenChanged: if (open) focusItem.forceActiveFocus()

    MouseArea {
        anchors.fill: parent
        onClicked: menu.open = false
    }

    FocusScope {
        id: focusItem
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: menu.open = false

        Row {
            anchors.centerIn: parent
            spacing: 16

            Repeater {
                model: menu.entries

                Rectangle {
                    required property var modelData
                    width: 110
                    height: 110
                    radius: Theme.radius
                    color: hov.containsMouse ? Theme.hover : Theme.cardBg
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    border.color: modelData.label === "Shut down" ? Theme.critical : Theme.border

                    Column {
                        anchors.centerIn: parent
                        spacing: 8
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.icon
                            font.family: Theme.font
                            font.pixelSize: 28
                            color: Theme.text
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            color: Theme.text
                        }
                    }

                    MouseArea {
                        id: hov
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: menu.run(modelData.cmd)
                    }
                }
            }
        }
    }
}
