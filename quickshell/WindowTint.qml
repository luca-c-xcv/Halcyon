import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Dominant colour of the focused app's icon (cached per window class), used by Settings > Bar > Auto colour.
Item {
    id: root
    property color tint: Theme.accent
    readonly property var win: Hyprland.activeToplevel
    readonly property string cls: {
        if (!win) return "";
        if (win.lastIpcObject && win.lastIpcObject.class) return win.lastIpcObject.class;
        return win.wayland && win.wayland.appId ? win.wayland.appId : "";
    }
    property var cache: ({})
    property string pending: ""

    // Stable fallback colour from the class name when no icon colour can be extracted
    function hashColor(s) {
        let h = 0;
        for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 360;
        return Qt.hsla(h / 360, 0.6, 0.62, 1);
    }

    function update() {
        if (!Conf.bar.autoColor || cls === "") { tint = Theme.accent; return; }
        if (cache[cls] !== undefined) { tint = cache[cls]; return; }
        const entry = DesktopEntries.heuristicLookup(cls);
        const path = Quickshell.iconPath(entry && entry.icon ? entry.icon : cls.toLowerCase(), true);
        tint = hashColor(cls);
        if (path === "" || proc.running) return;
        pending = cls;
        proc.command = [Quickshell.shellPath("scripts/accent.sh"), path.replace(/^file:\/\//, "")];
        proc.running = true;
    }

    onClsChanged: update()
    Connections { target: Conf; function onDataChanged() { root.update(); } }
    Component.onCompleted: update()

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                const c = this.text.trim();
                if (/^#[0-9a-f]{6}$/i.test(c)) {
                    root.cache[root.pending] = c;
                    if (root.pending === root.cls) root.tint = c;
                }
            }
        }
    }
}
