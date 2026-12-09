import QtQuick
import Quickshell.Io

// Runs a command and delivers its stdout through `finished(text)`.
//   Cmd { id: c; onFinished: text => ... }   c.run(["hyprctl", "monitors", "-j"])
Item {
    id: root
    signal finished(string text)

    property var lastCommand: []
    readonly property bool busy: proc.running

    function run(cmd) {
        if (proc.running) return;
        root.lastCommand = cmd;
        proc.command = cmd;
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: root.finished(this.text)
        }
    }
}
