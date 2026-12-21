import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Owns the notification server (the D-Bus daemon) and shared UI state.
Scope {
    id: hub
    property bool dnd: false
    property bool centerOpen: false

    // Quiet hours from Settings (can wrap past midnight).
    readonly property bool scheduled: {
        const c = Conf.notif;
        if (!c.schedule) return false;
        const mins = t => { const p = String(t).split(":"); return (parseInt(p[0]) || 0) * 60 + (parseInt(p[1]) || 0); };
        const now = Ui.now.getHours() * 60 + Ui.now.getMinutes();
        const a = mins(c.from), b = mins(c.to);
        return a === b ? false : a < b ? (now >= a && now < b) : (now >= a || now < b);
    }
    // Manual DND or quiet hours.
    readonly property bool quiet: dnd || scheduled

    // Per-app rule: "normal" | "silent" (no sound) | "priority" (ignores DND) | "quiet" (no popup, no sound)
    function ruleOf(app) { return Conf.notif.rules[app] || "normal"; }
    function nextRule(app) {
        const order = ["normal", "silent", "priority", "quiet"];
        Conf.setRule(app, order[(order.indexOf(ruleOf(app)) + 1) % order.length]);
    }

    function playSound() {
        if (!sound.running) sound.running = true;
    }

    // ---- History: every received notification (newest first, last 300), kept across restarts
    property var history: []
    readonly property int historyMax: 300

    function recordHistory(n) {
        const entry = { app: n.appName, summary: n.summary, body: n.body, time: Date.now(), critical: n.urgency === NotificationUrgency.Critical };
        history = [entry].concat(history).slice(0, historyMax);
        historySave.restart();
    }

    function clearHistory() {
        history = [];
        historySave.restart();
    }

    Timer { id: historySave; interval: 1500; onTriggered: historyFile.setText(JSON.stringify(hub.history)) }

    FileView {
        id: historyFile
        path: Conf.dir + "/qs-history.json"
        blockLoading: true
        printErrors: false
        atomicWrites: true
        Component.onCompleted: {
            try { const h = JSON.parse(text()); if (Array.isArray(h)) hub.history = h.slice(0, hub.historyMax); } catch (e) { }
        }
    }

    readonly property alias server: server
    // Newest first
    readonly property var list: server.trackedNotifications.values.slice().reverse()

    // Arrival time per notification id (the protocol carries none).
    property var times: ({})

    function timeOf(n) { return times[n.id] || Date.now(); }

    function isMuted(app) { return Conf.muted[app] === true; }

    function setMuted(app, on) {
        if (on) Conf.muted[app] = true;
        else delete Conf.muted[app];
        Conf.touch();
    }

    function dismissApp(app) {
        for (const n of server.trackedNotifications.values.slice())
            if (n.appName === app) n.dismiss();
    }

    function clearAll() {
        const all = server.trackedNotifications.values.slice();
        for (const n of all) n.dismiss();
    }

    Process {
        id: sound
        command: ["sh", "-c",
            "f=/usr/share/sounds/freedesktop/stereo/message.oga; "
            + "paplay \"$f\" 2>/dev/null || canberra-gtk-play -i message 2>/dev/null || true"]
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodyMarkupSupported: false
        imageSupported: true
        keepOnReload: false
        onNotification: n => {
            if (hub.isMuted(n.appName) && n.urgency !== NotificationUrgency.Critical) return;
            hub.times[n.id] = Date.now();
            n.tracked = true;
            hub.recordHistory(n);
            const rule = hub.ruleOf(n.appName);
            const critical = n.urgency === NotificationUrgency.Critical;
            const silenced = hub.quiet && !critical && rule !== "priority";
            if (Conf.notif.sound && rule !== "silent" && rule !== "quiet" && !silenced) hub.playSound();
        }
    }
}
