pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU / RAM / temperature / network throughput, sampled every 2 s from scripts/stats.sh.
Singleton {
    id: root

    property int cpu: 0
    property int mem: 0
    property int temp: 0
    property real down: 0
    property real up: 0

    property var prev: null
    property int consumers: 0

    function subscribe() { consumers++; }
    function unsubscribe() { consumers = Math.max(0, consumers - 1); }
    onConsumersChanged: if (consumers === 0) prev = null

    function speed(bytesPerSec) {
        if (bytesPerSec >= 1048576) return (bytesPerSec / 1048576).toFixed(1) + "M";
        if (bytesPerSec >= 1024) return Math.round(bytesPerSec / 1024) + "K";
        return Math.round(bytesPerSec) + "B";
    }

    Process {
        id: proc
        command: [Quickshell.shellPath("scripts/stats.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.consumers === 0) return;
                const v = this.text.trim().split(" ").map(Number);
                if (v.length < 7 || v.some(isNaN)) return;
                const now = Date.now();
                if (root.prev) {
                    const dt = (now - root.prev.t) / 1000;
                    const dTotal = v[0] - root.prev.v[0];
                    const dIdle = v[1] - root.prev.v[1];
                    if (dTotal > 0) root.cpu = Math.round(100 * (dTotal - dIdle) / dTotal);
                    if (dt > 0) {
                        root.down = Math.max(0, (v[5] - root.prev.v[5]) / dt);
                        root.up = Math.max(0, (v[6] - root.prev.v[6]) / dt);
                    }
                }
                root.mem = v[3] > 0 ? Math.round(100 * v[2] / v[3]) : 0;
                root.temp = Math.round(v[4] / 1000);
                root.prev = { t: now, v: v };
            }
        }
    }

    Timer {
        interval: 2000
        running: root.consumers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }
}
