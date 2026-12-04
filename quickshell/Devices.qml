pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Removable storage (USB sticks, SD cards) via lsblk + udisksctl.
Singleton {
    id: root

    property var list: []

    function refresh() { if (!proc.running) proc.running = true; }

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

    function run(args) {
        Quickshell.execDetached(args);
        settle.restart();
    }

    function mount(d) { run(["udisksctl", "mount", "-b", d.path]); }
    function unmount(d) { run(["udisksctl", "unmount", "-b", d.path]); }
    function open(d) { Quickshell.execDetached(["xdg-open", d.mount]); }

    // Unmount every partition of the disk, then power it off.
    function eject(d) {
        const parts = root.list.filter(x => x.disk === d.disk && x.mount !== "").map(x => x.path);
        const un = parts.map(p => "udisksctl unmount -b " + p).join("; ");
        run(["sh", "-c", (un !== "" ? un + "; " : "") + "udisksctl power-off -b " + d.disk]);
    }

    Process {
        id: proc
        command: ["lsblk", "-J", "-o", "NAME,PATH,LABEL,SIZE,MOUNTPOINT,RM,HOTPLUG,TYPE,FSTYPE,MODEL"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const out = [];
                    root.flatten(JSON.parse(this.text).blockdevices || [], false, null, out);
                    root.list = out;
                } catch (e) {
                    root.list = [];
                }
            }
        }
    }

    Timer {
        id: poll
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: settle
        interval: 1500
        onTriggered: root.refresh()
    }
}
