import QtQuick
import Quickshell
import Quickshell.Io

Text {
    id: root
    property string kind: "none"
    property string ssid: ""
    property string ip: ""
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

    Process {
        id: proc
        command: [Quickshell.shellPath("scripts/network-status.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.trim().split("\t");
                root.kind = p[0] || "none";
                root.ssid = p[2] || "";
                root.ip = p[4] || "";
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }

    signal clicked()

    MouseArea {
        anchors { fill: parent; margins: -3 }
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton
            ? Quickshell.execDetached(["nm-connection-editor"]) : root.clicked()
    }
}
