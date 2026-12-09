pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Backlight via brightnessctl (same tool and flags as the original keybinds).
Singleton {
    id: root
    property real percent: 0
    property bool available: false
    signal changed()
    // Keyboard backlight (absent on most desktops)
    property real kbdPercent: 0
    property bool kbdAvailable: false
    signal kbdChanged()

    function stepKeyboard(delta) {
        kbdSetter.command = ["brightnessctl", "-d", "*kbd_backlight", "-n1", "set", Math.abs(delta) * 2 + "%" + (delta > 0 ? "+" : "-")];
        kbdSetter.running = true;
    }

    function refresh() { if (!reader.running) reader.running = true; }

    function setPercent(p) {
        const v = Math.max(1, Math.min(100, Math.round(p)));
        root.percent = v;
        setter.command = ["brightnessctl", "-e4", "-n2", "set", v + "%"];
        setter.running = true;
    }

    function step(delta) {
        setter.command = ["brightnessctl", "-e4", "-n2", "set", Math.abs(delta) + "%" + (delta > 0 ? "+" : "-")];
        setter.running = true;
    }

    Process {
        id: reader
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                // device,class,current,percent%,max
                const p = this.text.trim().split("\n")[0].split(",");
                const pct = parseFloat((p[3] || "").replace("%", ""));
                root.available = !isNaN(pct);
                if (root.available) root.percent = pct;
                root.changed();
            }
        }
    }

    Process {
        id: kbdReader
        command: ["brightnessctl", "-d", "*kbd_backlight", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.trim().split("\n")[0].split(",");
                const pct = parseFloat((p[3] || "").replace("%", ""));
                root.kbdAvailable = !isNaN(pct);
                if (root.kbdAvailable) { root.kbdPercent = pct; root.kbdChanged(); }
            }
        }
    }

    Process {
        id: kbdSetter
        onExited: if (!kbdReader.running) kbdReader.running = true
    }

    Process {
        id: setter
        onExited: root.refresh()
    }

    Component.onCompleted: refresh()
}
