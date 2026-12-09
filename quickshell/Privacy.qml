pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which apps are currently capturing the microphone or a webcam (scripts/privacy.sh, polled).
Singleton {
    id: root

    property var micApps: []
    property var camApps: []
    readonly property bool mic: micApps.length > 0
    readonly property bool cam: camApps.length > 0

    function toggleMicMute() {
        Quickshell.execDetached(["pactl", "set-source-mute", "@DEFAULT_SOURCE@", "toggle"]);
    }

    Process {
        id: proc
        command: [Quickshell.shellPath("scripts/privacy.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const mic = [], cam = [];
                for (const line of this.text.split("\n")) {
                    const p = line.split("\t");
                    if (p[0] === "mic" && p[1]) mic.push(p[1]);
                    else if (p[0] === "cam" && p[1]) cam.push(p[1]);
                }
                if (mic.join() !== root.micApps.join()) root.micApps = mic;
                if (cam.join() !== root.camApps.join()) root.camApps = cam;
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }
}
