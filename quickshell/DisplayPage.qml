import QtQuick
import Quickshell

Page {
    id: page

    property var mons: []
    property var orig: []
    property int sel: 0
    property int countdown: 0
    readonly property var cur: mons.length > sel ? mons[sel] : null

    function load() { query.run(["hyprctl", "monitors", "all", "-j"]); }

    function parse(text) {
        let arr;
        try { arr = JSON.parse(text); } catch (e) { return; }
        const res = arr.map(m => ({
            name: m.name,
            desc: m.description || "",
            w: m.width, h: m.height, hz: m.refreshRate,
            x: m.x, y: m.y,
            scale: m.scale,
            transform: m.transform || 0,
            enabled: !m.disabled,
            modes: m.availableModes || []
        }));
        orig = JSON.parse(JSON.stringify(res));
        mons = res;
        if (sel >= mons.length) sel = 0;
    }

    function clone(v) { return JSON.parse(JSON.stringify(v)); }

    function edit(key, value) {
        const c = clone(mons);
        c[sel][key] = value;
        mons = c;
    }

    function editMany(obj) {
        const c = clone(mons);
        Object.assign(c[sel], obj);
        mons = c;
    }

    function resOf(m) { return m.w + "x" + m.h; }

    function resList(m) {
        const out = [];
        for (const s of m.modes) {
            const r = s.split("@")[0];
            if (out.indexOf(r) < 0) out.push(r);
        }
        return out;
    }

    function hzList(m) {
        const prefix = resOf(m) + "@";
        return m.modes.filter(s => s.startsWith(prefix)).map(s => s.slice(prefix.length));
    }

    function hzLabel(m) { return Number(m.hz).toFixed(2) + "Hz"; }

    function lw(m) { return (m.transform % 2 === 1 ? m.h : m.w) / m.scale; }
    function lh(m) { return (m.transform % 2 === 1 ? m.w : m.h) / m.scale; }

    function lineFor(m) {
        if (!m.enabled) return m.name + ",disable";
        let w = m.w, h = m.h, hz = m.hz;
        if (!w || !h) {
            // monitor was disabled: fall back to its first (preferred) mode
            const first = (m.modes[0] || "1920x1080@60.00Hz").split("@");
            w = parseInt(first[0].split("x")[0]);
            h = parseInt(first[0].split("x")[1]);
            hz = parseFloat(first[1]);
        }
        let l = m.name + "," + w + "x" + h + "@" + Number(hz).toFixed(2)
            + "," + Math.round(m.x) + "x" + Math.round(m.y) + "," + Number(m.scale || 1).toFixed(2);
        if (m.transform) l += ",transform," + m.transform;
        return l;
    }

    function applyLines(list) {
        // A disabled output can keep showing its last frame, so blank the panel before disabling and wake it after enabling.
        const script = list.map(m => m.enabled
            ? 'hyprctl keyword monitor "' + lineFor(m) + '"; hyprctl dispatch dpms on "' + m.name + '"'
            : 'hyprctl dispatch dpms off "' + m.name + '"; sleep 0.3; hyprctl keyword monitor "' + lineFor(m) + '"').join("; ");
        Quickshell.execDetached(["sh", "-c", script]);
    }

    function apply() {
        applyLines(mons);
        countdown = 15;
    }

    function keep() {
        countdown = 0;
        for (const m of mons) Conf.setMonitor(m.name, lineFor(m));
        reloadTimer.restart();
    }

    function revert() {
        countdown = 0;
        applyLines(orig);
        mons = clone(orig);
    }

    // Snap a dragged monitor against the edges of the other enabled monitors.
    function snap(i, nx, ny) {
        const m = mons[i];
        const w = lw(m), h = lh(m);
        const T = 60;
        let x = nx, y = ny;
        for (let j = 0; j < mons.length; j++) {
            if (j === i || !mons[j].enabled) continue;
            const o = mons[j], ow = lw(o), oh = lh(o);
            if (Math.abs(x - (o.x + ow)) < T) x = o.x + ow;
            else if (Math.abs(x + w - o.x) < T) x = o.x - w;
            else if (Math.abs(x - o.x) < T) x = o.x;
            if (Math.abs(y - (o.y + oh)) < T) y = o.y + oh;
            else if (Math.abs(y + h - o.y) < T) y = o.y - h;
            else if (Math.abs(y - o.y) < T) y = o.y;
        }
        return { x: Math.round(x), y: Math.round(y) };
    }

    Component.onCompleted: load()
    onVisibleChanged: if (visible) load()

    Cmd { id: query; onFinished: text => page.parse(text) }

    Timer { id: reloadTimer; interval: 1000; onTriggered: page.load() }

    Timer {
        interval: 1000
        repeat: true
        running: page.countdown > 0
        onTriggered: {
            page.countdown -= 1;
            if (page.countdown === 0) page.revert();
        }
    }

    Heading { text: "Displays" }

    Rectangle {
        visible: page.countdown > 0
        width: parent.width
        height: 48
        radius: Theme.radiusSm
        color: Theme.hover
        border.color: Theme.warning

        Text {
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            text: "Keep these display settings? Reverting in " + page.countdown + " s"
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            color: Theme.text
        }
        Row {
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 8
            Btn { label: "Revert"; onClicked: page.revert() }
            Btn { label: "Keep"; primary: true; onClicked: page.keep() }
        }
    }

    // Arrangement canvas: drag monitors to position them.
    Rectangle {
        id: canvas
        width: parent.width
        height: 230
        radius: Theme.radius
        color: Theme.hover
        clip: true

        readonly property var live: page.mons.filter(m => m.enabled)
        readonly property real minX: live.length ? Math.min(...live.map(m => m.x)) : 0
        readonly property real minY: live.length ? Math.min(...live.map(m => m.y)) : 0
        readonly property real maxX: live.length ? Math.max(...live.map(m => m.x + page.lw(m))) : 1
        readonly property real maxY: live.length ? Math.max(...live.map(m => m.y + page.lh(m))) : 1
        readonly property real k: Math.min((width - 120) / Math.max(1, maxX - minX), (height - 60) / Math.max(1, maxY - minY))
        readonly property real padX: (width - (maxX - minX) * k) / 2
        readonly property real padY: (height - (maxY - minY) * k) / 2

        Repeater {
            model: page.mons

            Rectangle {
                id: tile
                required property int index
                required property var modelData
                visible: modelData.enabled
                x: canvas.padX + (modelData.x - canvas.minX) * canvas.k
                y: canvas.padY + (modelData.y - canvas.minY) * canvas.k
                width: page.lw(modelData) * canvas.k
                height: page.lh(modelData) * canvas.k
                radius: 6
                color: index === page.sel ? Theme.accentSoft : Theme.hover
                border.color: index === page.sel ? Theme.accent : Theme.border
                border.width: 2

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.name + "\n" + modelData.w + "×" + modelData.h
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                    color: Theme.text
                }

                MouseArea {
                    anchors.fill: parent
                    drag.target: tile
                    drag.threshold: 4
                    onPressed: page.sel = tile.index
                    onReleased: {
                        const lx = (tile.x - canvas.padX) / canvas.k + canvas.minX;
                        const ly = (tile.y - canvas.padY) / canvas.k + canvas.minY;
                        const s = page.snap(tile.index, lx, ly);
                        const c = page.clone(page.mons);
                        c[tile.index].x = s.x;
                        c[tile.index].y = s.y;
                        page.mons = c;
                    }
                }
            }
        }

        Text {
            visible: page.mons.length === 0
            anchors.centerIn: parent
            text: "No monitors reported (is hyprctl available?)"
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            color: Theme.muted
        }
    }

    Text {
        width: parent.width
        topPadding: 6
        text: "Drag monitors to arrange them; edges snap to neighbours."
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }

    SettingRow {
        visible: page.cur !== null
        label: "Monitor"
        hint: page.cur ? page.cur.desc : ""
        Dropdown {
            width: 240
            model: page.mons.map(m => m.name)
            currentIndex: page.sel
            onActivated: i => page.sel = i
        }
    }

    SettingRow {
        visible: page.cur !== null
        label: "Enabled"
        hint: "Disabling the last active monitor is not allowed by Hyprland."
        Toggle {
            checked: page.cur ? page.cur.enabled : false
            onToggled: v => page.edit("enabled", v)
        }
    }

    SettingRow {
        visible: page.cur !== null && page.cur.enabled
        label: "Resolution"
        Dropdown {
            width: 240
            model: page.cur ? page.resList(page.cur) : []
            currentIndex: page.cur ? page.resList(page.cur).indexOf(page.resOf(page.cur)) : -1
            onActivated: i => {
                const r = page.resList(page.cur)[i].split("x");
                const prefix = r.join("x") + "@";
                const rates = page.cur.modes.filter(s => s.startsWith(prefix)).map(s => parseFloat(s.slice(prefix.length)));
                page.editMany({ w: parseInt(r[0]), h: parseInt(r[1]), hz: Math.max(...rates) });
            }
        }
    }

    SettingRow {
        visible: page.cur !== null && page.cur.enabled
        label: "Refresh rate"
        Dropdown {
            width: 240
            model: page.cur ? page.hzList(page.cur) : []
            currentIndex: page.cur ? page.hzList(page.cur).indexOf(page.hzLabel(page.cur)) : -1
            onActivated: i => page.edit("hz", parseFloat(page.hzList(page.cur)[i]))
        }
    }

    SettingRow {
        visible: page.cur !== null && page.cur.enabled
        label: "Scale"
        hint: "Fractional values that do not divide the resolution evenly may look blurry."
        Row {
            spacing: 8
            Slider {
                width: 260
                from: 0.5; to: 3; stepSize: 0.05
                showValue: true; decimals: 2
                value: page.cur ? page.cur.scale : 1
                onCommitted: v => page.edit("scale", v)
            }
            Btn { label: "1×"; onClicked: page.edit("scale", 1) }
            Btn { label: "1.5×"; onClicked: page.edit("scale", 1.5) }
            Btn { label: "2×"; onClicked: page.edit("scale", 2) }
        }
    }

    SettingRow {
        visible: page.cur !== null && page.cur.enabled
        label: "Rotation"
        Dropdown {
            width: 240
            model: ["Normal", "90°", "180°", "270°"]
            currentIndex: page.cur ? page.cur.transform % 4 : 0
            onActivated: i => page.edit("transform", i)
        }
    }

    SettingRow {
        visible: page.cur !== null && page.cur.enabled
        label: "Position"
        Text {
            text: page.cur ? page.cur.x + " , " + page.cur.y : ""
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            color: Theme.muted
        }
    }

    Row {
        topPadding: 12
        spacing: 8
        Btn { label: "Apply"; primary: true; onClicked: page.apply() }
        Btn { label: "Reset"; onClicked: page.load() }
    }

    Heading { text: "Brightness" }

    SettingRow {
        visible: Brightness.available
        label: "Backlight"
        hint: "Built-in panel only (brightnessctl)"
        Slider {
            width: 300
            from: 0; to: 100; stepSize: 1
            showValue: true; suffix: "%"
            value: Brightness.percent
            onCommitted: v => Brightness.setPercent(v)
        }
    }

    Text {
        visible: !Brightness.available
        text: "No backlight device found."
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.muted
    }
}
