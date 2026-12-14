pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Removable storage (USB sticks, SD cards) via lsblk + udisksctl.
Singleton {
    id: root

    property var list: []
    property string status: ""     // result of the last mount/unmount/eject, shown in the USB popup
    readonly property bool busy: actionProc.running

    property bool refreshPending: false
    function refresh() {
        if (proc.running) refreshPending = true;
        else { refreshPending = false; proc.running = true; }
    }

    EventMonitor {
        id: events
        command: ["env", "LC_ALL=C", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.UDisks2"]
        pathPrefix: "/org/freedesktop/UDisks2"
        onChanged: debounce.restart()
    }
    Timer { id: debounce; interval: 200; onTriggered: root.refresh() }

    function flatten(nodes, hotplug, disk, out) {
        for (const n of nodes) {
            const hp = hotplug || n.hotplug === true || n.hotplug === "1" || n.hotplug === 1
                || n.rm === true || n.rm === "1" || n.rm === 1;
            const parentDisk = disk || (n.type === "disk" ? n : null);
            if (n.children && n.children.length > 0) flatten(n.children, hp, parentDisk, out);
            else if (hp && n.type !== "rom" && n.fstype)
                out.push({
                    path: n.path,
                    disk: parentDisk ? parentDisk.path : n.path,
                    label: n.label || n.model || n.name,
                    size: n.size,
                    fstype: n.fstype,
                    mount: n.mountpoint || ""
                });
        }
    }

    function run(args, what) {
        if (actionProc.running) return;
        status = what + "…";
        actionProc.command = args;
        actionProc.running = true;
    }

    function mount(d) { run(["udisksctl", "mount", "-b", d.path], "Mounting"); }
    function unmount(d) { run(["udisksctl", "unmount", "-b", d.path], "Unmounting"); }
    function open(d) { Quickshell.execDetached(["xdg-open", d.mount]); }

    // Unmount every partition of the disk, then power it off.
    function eject(d) {
        const parts = root.list.filter(x => x.disk === d.disk && x.mount !== "").map(x => x.path);
        const un = parts.map(p => "udisksctl unmount -b " + p).join("; ");
        run(["sh", "-c", (un !== "" ? un + " && " : "") + "udisksctl power-off -b " + d.disk], "Ejecting");
    }

    Process {
        id: actionProc
        stderr: StdioCollector { id: actionErr }
        onExited: code => {
            const msg = actionErr.text.trim().split("\n")[0];
            root.status = code === 0 ? "Done" : "Failed" + (msg !== "" ? ": " + msg : "");
            root.refresh();
            clearStatus.restart();
        }
    }

    Timer { id: clearStatus; interval: 5000; onTriggered: root.status = "" }

    Process {
        id: proc
        command: ["lsblk", "-J", "-o", "NAME,PATH,LABEL,SIZE,MOUNTPOINT,RM,HOTPLUG,TYPE,FSTYPE,MODEL"]
        onExited: code => {
            if (code !== 0) console.warn("Removable device refresh failed: " + code);
            if (root.refreshPending) debounce.restart();
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const out = [];
                    root.flatten(JSON.parse(this.text).blockdevices || [], false, null, out);
                    if (JSON.stringify(root.list) !== JSON.stringify(out)) root.list = out;
                } catch (e) {
                    console.warn("Invalid removable device data: " + e);
                }
            }
        }
    }

    Timer {
        id: poll
        interval: events.running ? 60000 : 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
