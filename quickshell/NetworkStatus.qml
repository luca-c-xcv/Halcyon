pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string kind: "none"
    property string ssid: ""
    property string ip: ""
    property bool refreshPending: false

    function refresh() {
        if (proc.running) {
            refreshPending = true;
        } else {
            refreshPending = false;
            proc.running = true;
        }
    }

    EventMonitor {
        id: events
        command: ["env", "LC_ALL=C", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.NetworkManager"]
        pathPrefix: "/org/freedesktop/NetworkManager"
        ignoredPath: "/org/freedesktop/NetworkManager/AccessPoint/"
        onChanged: debounce.restart()
    }
    Timer { id: debounce; interval: 200; onTriggered: root.refresh() }

    Process {
        id: proc
        command: [Quickshell.shellPath("scripts/network-status.sh")]
        onExited: if (root.refreshPending) debounce.restart()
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
        interval: events.running ? 60000 : 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
