import QtQuick
import Quickshell

Text {
    id: root
    readonly property string kind: NetworkStatus.kind
    readonly property string ssid: NetworkStatus.ssid
    readonly property string ip: NetworkStatus.ip
    readonly property string tip: kind === "wifi" ? "Wi-Fi: " + ssid + (ip ? "\n" + ip : "")
        : kind === "ethernet" ? "Ethernet" + (ip ? ": " + ip : "") : "Offline"

    readonly property bool detail: !Theme.compact || hh.hovered
    HoverHandler { id: hh }

    text: kind === "wifi" ? "\uf1eb" + (detail ? "  " + ssid : "")
        : kind === "ethernet" ? "\uf0e8" + (detail ? "  " + ip : "")
        : "\uf127" + (detail ? "  offline" : "")
    font.family: Theme.font
    font.pixelSize: Theme.barFontSize
    color: kind === "none" ? Theme.critical : Theme.text

    signal clicked()

    MouseArea {
        anchors { fill: parent; margins: -3 }
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton
            ? Quickshell.execDetached(["nm-connection-editor"]) : root.clicked()
    }
}
