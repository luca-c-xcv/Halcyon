import QtQuick
import Quickshell.Io

Item {
    id: root
    property var command: []
    property string pathPrefix: ""
    property string ignoredPath: ""
    property string requiredText: ""
    property bool hasStarted: false
    readonly property bool running: monitor.running
    signal changed()

    Process {
        id: monitor
        command: root.command
        running: true
        stdout: SplitParser {
            onRead: line => {
                if ((root.requiredText === "" || line.indexOf(root.requiredText) >= 0)
                    && (root.pathPrefix === "" || line.startsWith(root.pathPrefix)
                        && (root.ignoredPath === "" || !line.startsWith(root.ignoredPath))
                        || line.startsWith("The name ")))
                    root.changed();
            }
        }
        onStarted: {
            if (root.hasStarted) root.changed();
            root.hasStarted = true;
        }
        onExited: code => {
            console.warn("Event monitor stopped (" + root.command.join(" ") + "): " + code);
            retry.restart();
        }
    }

    Timer {
        id: retry
        interval: 10000
        onTriggered: monitor.running = true
    }
}
