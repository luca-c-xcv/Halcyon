pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var micApps: []
    property var camApps: []
    readonly property bool mic: micApps.length > 0
    readonly property bool cam: camApps.length > 0
    property bool micPending: false

    function toggleMicMute() {
        Quickshell.execDetached(["pactl", "set-source-mute", "@DEFAULT_SOURCE@", "toggle"]);
    }
    function refreshMic() {
        if (micProc.running) micPending = true;
        else { micPending = false; micProc.running = true; }
    }

    EventMonitor {
        id: audioEvents
        command: ["env", "LC_ALL=C", "pactl", "subscribe"]
        requiredText: "source-output"
        onChanged: micDebounce.restart()
    }
    Timer { id: micDebounce; interval: 200; onTriggered: root.refreshMic() }
    Timer {
        interval: audioEvents.running ? 60000 : 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshMic()
    }

    Process {
        id: micProc
        command: ["bash", Quickshell.shellPath("scripts/privacy-microphone.sh")]
        stdout: StdioCollector { id: micOutput }
        onExited: code => {
            if (code === 0) {
                const apps = micOutput.text.split("\n").filter(l => l.startsWith("mic\t"))
                    .map(l => l.slice(4)).filter(l => l !== "");
                if (apps.join() !== root.micApps.join()) root.micApps = apps;
            } else console.warn("Microphone detection failed: " + code);
            if (root.micPending) micDebounce.restart();
        }
    }

    Process {
        id: cameraProc
        command: ["python3", Quickshell.shellPath("scripts/privacy-cameras.py"), "--watch"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const apps = JSON.parse(line);
                    if (Array.isArray(apps) && apps.join() !== root.camApps.join()) root.camApps = apps;
                } catch (e) {
                    console.warn("Invalid camera detection output: " + e);
                }
            }
        }
        onExited: code => {
            console.warn("Camera detection stopped: " + code);
            cameraRetry.restart();
        }
    }
    Timer { id: cameraRetry; interval: 3000; onTriggered: cameraProc.running = true }
}
