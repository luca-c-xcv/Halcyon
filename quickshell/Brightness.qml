pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Backlight via brightnessctl (same tool and flags as the original keybinds).
Singleton {
    id: root
    property real percent: 0
    property real raw: 0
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
        const v = Math.max(0, Math.min(100, Math.round(p)));
        root.percent = v;
        // 0 means backlight really off; any other value keeps the raw minimum of 2
        setter.command = v === 0 ? ["brightnessctl", "set", "0"] : ["brightnessctl", "-e4", "-n2", "set", v + "%"];
        setter.running = true;
    }

    function step(delta) {
        // stepping down from the dimmest lit level goes to a real 0
        if (delta < 0 && root.raw <= 2) { setPercent(0); return; }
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
                // brightnessctl reports linear percent, but values are set with -e4 (exponent 4): invert it so the slider matches
                root.raw = parseFloat(p[2]);
                const lin = parseFloat(p[2]) / parseFloat(p[4]);
                const pct = isNaN(lin) ? NaN : (lin <= 0 ? 0 : Math.round(100 * Math.pow(lin, 0.25)));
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
