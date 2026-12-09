import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: picker
    property bool open: false

    property real shown: (open) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open) || shown > 0
    implicitWidth: 820 + 2 * Theme.shadowPad
    implicitHeight: (520) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-wallpaper"

    onOpenChanged: if (open) grid.refresh()

    HyprlandFocusGrab {
        windows: [picker]
        active: picker.open
        onCleared: picker.open = false
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: picker.shown
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: picker.open = false

        Text {
            id: title
            anchors { left: parent.left; top: parent.top; margins: 18 }
            text: "Wallpaper"
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 3
            font.bold: true
            color: Theme.text
        }

        WallpaperGrid {
            id: grid
            anchors { left: parent.left; right: parent.right; top: title.bottom; bottom: parent.bottom; margins: 14 }
        }
    }
}
