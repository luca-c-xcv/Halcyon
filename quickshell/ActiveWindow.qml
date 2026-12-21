import QtQuick
import Quickshell.Hyprland

Text {
    id: root
    readonly property string title: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""

    text: title !== "" ? title : "Home"
    textFormat: Text.PlainText
    elide: Text.ElideRight
    width: Math.min(implicitWidth, 480)
    font.family: Theme.font
    font.pixelSize: Theme.barFontSize
    color: Theme.text

    // Crossfade-ish: dip and restore opacity whenever the title changes
    onTitleChanged: swap.restart()
    SequentialAnimation {
        id: swap
        NumberAnimation { target: root; property: "opacity"; to: 0.2; duration: Theme.fast / 2 }
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: Theme.normal }
    }
}
