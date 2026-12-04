import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Mini player opened from the media pill in the bar.
PanelWindow {
    id: popup
    property bool open: false

    property real shown: open ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: open || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; left: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; left: Theme.edge - Theme.shadowPad }
    implicitWidth: 360 + 2 * Theme.shadowPad
    implicitHeight: media.implicitHeight + 32 + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-media"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.open
        onCleared: popup.open = false
    }

    Card {
        id: card
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: popup.shown
        focus: true
        Keys.onEscapePressed: popup.open = false

        MediaCard {
            id: media
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        }
    }
}
