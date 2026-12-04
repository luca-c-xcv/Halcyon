pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Rotates the wallpaper on a timer (Settings > Wallpaper & theme). The accent follows if enabled there.
Singleton {
    id: root

    function next() { if (!picker.running) picker.running = true; }

    Timer {
        interval: Math.max(1, Conf.slideshow.minutes) * 60000
        running: Conf.slideshow.enabled === true
        repeat: true
        onTriggered: root.next()
    }

    Process {
        id: picker
        command: [Quickshell.shellPath("scripts/slideshow.sh"), Conf.slideshow.shuffle ? "shuffle" : "order"]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = this.text.trim();
                if (path === "") return;
                Quickshell.execDetached([Quickshell.shellPath("scripts/wallpaper.sh"), "set", path]);
                if (Conf.ui.autoAccent === true) Conf.accentFrom(path);
            }
        }
    }
}
