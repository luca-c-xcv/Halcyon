import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Full-screen launcher: search on top, all apps A-Z in the centre (list or grid), favourites on the right.
//   >cmd   run a shell command      /text   find files in your home folder
// Click the star on an app to (un)favourite it; drag favourites to reorder them.
PanelWindow {
    id: launcher
    property bool open: false
    property string query: ""
    signal powerRequested()
    signal settingsRequested()

    function show(prefill) {
        const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        const target = Quickshell.screens.find(s => s.name === name);
        if (target) screen = target;
        input.text = prefill || "";
        open = true;
    }

    function toggle(prefill) { if (open) open = false; else show(prefill); }

    readonly property bool runMode: query.startsWith(">")
    readonly property bool fileMode: query.startsWith("/")
    readonly property bool gridMode: Conf.ui.launcherGrid === true && !runMode && !fileMode
    property var fileResults: []

    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    readonly property var favorites: Conf.favorites
        .map(id => apps.find(e => e.id === id))
        .filter(e => e !== undefined)

    // Rows of the centre list: { kind: "header" | "app" | "run" , ... }
    readonly property var rows: {
        if (fileMode) return fileResults.map(p => ({ kind: "file", path: p }));
        if (runMode) {
            const cmd = query.slice(1).trim();
            return cmd === "" ? [] : [{ kind: "run", run: cmd }];
        }
        const q = query.trim().toLowerCase();
        if (q !== "") {
            const scored = [];
            for (const e of apps) {
                const n = e.name.toLowerCase();
                const hay = n + " " + (e.genericName || "").toLowerCase() + " " + (e.comment || "").toLowerCase()
                    + " " + (e.keywords || []).join(" ").toLowerCase();
                if (hay.indexOf(q) < 0) continue;
                scored.push({ e: e, s: n.startsWith(q) ? 0 : n.indexOf(q) >= 0 ? 1 : 2 });
            }
            scored.sort((a, b) => a.s - b.s || a.e.name.localeCompare(b.e.name));
            return scored.map(x => ({ kind: "app", entry: x.e }));
        }
        const out = [];
        const recent = Conf.recents.map(id => apps.find(e => e.id === id)).filter(e => e !== undefined).slice(0, 6);
        if (recent.length > 0 && !gridMode) {
            out.push({ kind: "header", letter: "Recent" });
            for (const e of recent) out.push({ kind: "app", entry: e, recent: true });
        }
        let letter = "";
        for (const e of apps) {
            const c = e.name.charAt(0).toUpperCase();
            const l = /[A-Z]/.test(c) ? c : "#";
            if (l !== letter) { letter = l; out.push({ kind: "header", letter: l }); }
            out.push({ kind: "app", entry: e });
        }
        return out;
    }

    // Grid shows plain app tiles (no headers, no duplicated recents).
    readonly property var gridItems: rows.filter(r => r.kind === "app" && !r.recent)
    readonly property var letters: rows.filter(r => r.kind === "header" && r.letter !== "Recent").map(r => r.letter)

    function jumpTo(letter) {
        if (gridMode) {
            const i = gridItems.findIndex(r => (/[A-Z]/.test(r.entry.name.charAt(0).toUpperCase())
                ? r.entry.name.charAt(0).toUpperCase() : "#") === letter);
            if (i >= 0) { grid.currentIndex = i; grid.positionViewAtIndex(i, GridView.Beginning); }
        } else {
            const i = rows.findIndex(r => r.kind === "header" && r.letter === letter);
            if (i >= 0) { list.currentIndex = i + 1; list.positionViewAtIndex(i, ListView.Beginning); }
        }
    }

    function current() { return gridMode ? gridItems[grid.currentIndex] : rows[list.currentIndex]; }

    function firstSelectable() {
        const i = rows.findIndex(r => r.kind !== "header");
        return i < 0 ? 0 : i;
    }

    function step(dir) {
        if (gridMode) {
            const n = Math.max(0, Math.min(gridItems.length - 1, grid.currentIndex + dir));
            grid.currentIndex = n;
            grid.positionViewAtIndex(n, GridView.Contain);
            return;
        }
        let i = list.currentIndex + dir;
        while (i >= 0 && i < rows.length && rows[i].kind === "header") i += dir;
        if (i >= 0 && i < rows.length) {
            list.currentIndex = i;
            list.positionViewAtIndex(i, ListView.Contain);
        }
    }

    function launch(row) {
        open = false;
        if (!row) return;
        if (row.kind === "run") Quickshell.execDetached(["sh", "-c", row.run]);
        else if (row.kind === "file") Quickshell.execDetached(["xdg-open", row.path]);
        else if (row.entry) { Conf.addRecent(row.entry.id); row.entry.execute(); }
    }

    property real shown: open ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: open || shown > 0
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.55 * launcher.shown)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-launcher"

    onOpenChanged: if (open) input.forceActiveFocus()

    // File search: plocate when installed, otherwise a shallow find; debounced while typing.
    onQueryChanged: { if (fileMode) searchTimer.restart(); else fileResults = []; }

    Timer {
        id: searchTimer
        interval: 250
        onTriggered: {
            const term = launcher.query.slice(1).trim();
            if (term.length < 2) { launcher.fileResults = []; return; }
            finder.command = ["sh", "-c",
                'if command -v plocate >/dev/null 2>&1; then plocate -i -l 400 -b -- "$1" | grep -F -- "$HOME/" | grep -v "/\\." | head -40; '
                + 'else find "$HOME" -maxdepth 6 -iname "*$1*" -not -path "*/.*" 2>/dev/null | head -40; fi',
                "sh", term];
            finder.running = true;
        }
    }

    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: launcher.fileResults = this.text.split("\n").filter(l => l !== "")
        }
    }

    // Click outside the panel closes
    MouseArea { anchors.fill: parent; onClicked: launcher.open = false }

    component Star: Text {
        id: star
        property bool on: false
        signal toggled()
        text: on ? "\uf005" : "\uf006"
        font.family: Theme.font
        font.pixelSize: Theme.fontSize + 3
        color: on ? Theme.accent : Theme.muted
        MouseArea {
            anchors { fill: parent; margins: -6 }
            cursorShape: Qt.PointingHandCursor
            onClicked: star.toggled()
        }
    }

    Card {
        id: panel
        anchors.centerIn: parent
        width: Math.min(1280, parent.width - 120)
        height: Math.min(860, parent.height - 120)
        radius: Theme.radiusXl
        shown: launcher.shown
        scale: 0.97 + 0.03 * launcher.shown

        MouseArea { anchors.fill: parent }

        Row {
            anchors { fill: parent; margins: 24 }
            spacing: 24

            Column {
                id: main
                width: parent.width - side.width - parent.spacing - 1
                height: parent.height
                spacing: 14

                Row {
                    width: parent.width
                    spacing: 10

                    Rectangle {
                        id: box
                        width: parent.width - viewBtn.width - settingsBtn.width - powerBtn.width - 3 * parent.spacing
                        height: 52
                        radius: Theme.radius
                        color: Theme.hover

                        Text {
                            id: glyph
                            anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                            text: launcher.runMode ? "\uf120" : launcher.fileMode ? "\uf07b" : "\uf002"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 3
                            color: Theme.muted
                        }

                        TextInput {
                            id: input
                            anchors { left: glyph.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 5
                            color: Theme.text
                            selectionColor: Theme.accent
                            clip: true
                            focus: true
                            onTextChanged: {
                                launcher.query = text;
                                list.currentIndex = launcher.firstSelectable();
                                grid.currentIndex = 0;
                                list.positionViewAtBeginning();
                                grid.positionViewAtBeginning();
                            }
                            onAccepted: launcher.launch(launcher.current())
                            Keys.onEscapePressed: launcher.open = false
                            Keys.onDownPressed: launcher.step(launcher.gridMode ? grid.cols : 1)
                            Keys.onUpPressed: launcher.step(launcher.gridMode ? -grid.cols : -1)
                            Keys.onTabPressed: launcher.step(1)
                            Keys.onLeftPressed: event => { if (launcher.gridMode) launcher.step(-1); else event.accepted = false; }
                            Keys.onRightPressed: event => { if (launcher.gridMode) launcher.step(1); else event.accepted = false; }
                        }

                        Text {
                            anchors { left: input.left; verticalCenter: parent.verticalCenter }
                            visible: input.text === ""
                            text: "Search apps…   (> run a command, / find files)"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 3
                            color: Theme.muted
                        }
                    }

                    Rectangle {
                        id: viewBtn
                        width: 52; height: 52; radius: Theme.radius
                        color: viewMa.containsMouse ? Theme.hoverStrong : Theme.hover
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Text {
                            anchors.centerIn: parent
                            text: Conf.ui.launcherGrid === true ? "\uf00b" : "\uf009"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 4
                            color: Theme.text
                        }
                        MouseArea {
                            id: viewMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Conf.setSection("ui", "launcherGrid", Conf.ui.launcherGrid !== true)
                        }
                    }

                    Rectangle {
                        id: settingsBtn
                        width: 52; height: 52; radius: Theme.radius
                        color: settingsMa.containsMouse ? Theme.hoverStrong : Theme.hover
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf013"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 4
                            color: Theme.text
                        }
                        MouseArea {
                            id: settingsMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { launcher.open = false; launcher.settingsRequested(); }
                        }
                    }

                    Rectangle {
                        id: powerBtn
                        width: 52; height: 52; radius: Theme.radius
                        color: powerMa.containsMouse ? Theme.hoverStrong : Theme.hover
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Text {
                            anchors.centerIn: parent
                            text: "\uf011"
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + 4
                            color: Theme.text
                        }
                        MouseArea {
                            id: powerMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { launcher.open = false; launcher.powerRequested(); }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: parent.height - box.height - parent.spacing

                    ListView {
                        id: list
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: strip.left; rightMargin: 8 }
                        visible: !launcher.gridMode
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 0
                        model: launcher.rows
                        currentIndex: launcher.firstSelectable()

                        delegate: Item {
                            id: row
                            required property int index
                            required property var modelData
                            readonly property bool isHeader: modelData.kind === "header"
                            readonly property bool isRun: modelData.kind === "run"
                            readonly property bool isFile: modelData.kind === "file"
                            readonly property var entry: modelData.entry || null
                            readonly property string path: modelData.path || ""
                            width: ListView.view.width
                            height: isHeader ? 40 : 52

                            Text {
                                visible: row.isHeader
                                anchors { left: parent.left; leftMargin: 14; bottom: parent.bottom; bottomMargin: 4 }
                                text: row.modelData.letter || ""
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize + 3
                                font.bold: true
                                color: Theme.accent
                            }

                            Rectangle {
                                visible: !row.isHeader
                                anchors.fill: parent
                                radius: Theme.radius
                                color: row.ListView.isCurrentItem ? Theme.accentSoft
                                     : (rowMa.containsMouse ? Theme.hover : "transparent")
                                Behavior on color { ColorAnimation { duration: Theme.fast } }

                                MouseArea {
                                    id: rowMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: launcher.launch(row.modelData)
                                }

                                Image {
                                    id: icon
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    width: 34; height: 34
                                    sourceSize: Qt.size(68, 68)
                                    visible: row.entry !== null
                                    source: row.entry ? Quickshell.iconPath(row.entry.icon, "application-x-executable") : ""
                                }

                                Text {
                                    visible: row.entry === null
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    width: 34
                                    horizontalAlignment: Text.AlignHCenter
                                    text: row.isRun ? "\uf120" : "\uf15b"
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize + 6
                                    color: Theme.accent
                                }

                                Column {
                                    anchors { left: icon.right; leftMargin: 14; right: star.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                    Text {
                                        width: parent.width
                                        text: row.isRun ? "Run: " + row.modelData.run
                                            : row.isFile ? row.path.substring(row.path.lastIndexOf("/") + 1)
                                            : (row.entry ? row.entry.name : "")
                                        elide: Text.ElideRight
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize + 2
                                        color: Theme.text
                                    }
                                    Text {
                                        visible: text !== ""
                                        width: parent.width
                                        text: row.isFile ? row.path.substring(0, row.path.lastIndexOf("/"))
                                            : row.entry ? (row.entry.comment || row.entry.genericName || "") : ""
                                        elide: row.isFile ? Text.ElideMiddle : Text.ElideRight
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize - 2
                                        color: Theme.muted
                                    }
                                }

                                Star {
                                    id: star
                                    visible: row.entry !== null
                                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                                    on: row.entry ? Conf.favorites.indexOf(row.entry.id) >= 0 : false
                                    onToggled: Conf.toggleFavorite(row.entry.id)
                                }
                            }
                        }
                    }

                    GridView {
                        id: grid
                        readonly property int cols: Math.max(1, Math.floor(width / 130))
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: strip.left; rightMargin: 8 }
                        visible: launcher.gridMode
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        cellWidth: width / cols
                        cellHeight: 120
                        highlightMoveDuration: 0
                        model: launcher.gridItems

                        delegate: Item {
                            id: cell
                            required property int index
                            required property var modelData
                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                anchors { fill: parent; margins: 4 }
                                radius: Theme.radius
                                color: cell.GridView.isCurrentItem ? Theme.accentSoft
                                     : (cellMa.containsMouse ? Theme.hover : "transparent")
                                Behavior on color { ColorAnimation { duration: Theme.fast } }

                                MouseArea {
                                    id: cellMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: launcher.launch(cell.modelData)
                                }

                                Image {
                                    id: cellIcon
                                    anchors { top: parent.top; topMargin: 12; horizontalCenter: parent.horizontalCenter }
                                    width: 52; height: 52
                                    sourceSize: Qt.size(104, 104)
                                    source: Quickshell.iconPath(cell.modelData.entry.icon, "application-x-executable")
                                }
                                Text {
                                    anchors { left: parent.left; right: parent.right; top: cellIcon.bottom; topMargin: 8; margins: 6 }
                                    horizontalAlignment: Text.AlignHCenter
                                    text: cell.modelData.entry.name
                                    elide: Text.ElideRight
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                    color: Theme.text
                                }
                                Star {
                                    anchors { top: parent.top; right: parent.right; margins: 8 }
                                    visible: cellMa.containsMouse || on
                                    on: Conf.favorites.indexOf(cell.modelData.entry.id) >= 0
                                    onToggled: Conf.toggleFavorite(cell.modelData.entry.id)
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: (launcher.gridMode ? launcher.gridItems.length : list.count) === 0
                        text: launcher.runMode ? "Type a command to run"
                            : launcher.fileMode ? "Type at least 2 characters to find files"
                            : "No applications found"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                        color: Theme.muted
                    }

                    // A-Z jump index
                    Column {
                        id: strip
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: launcher.query === "" ? 22 : 0
                        visible: launcher.query === ""
                        spacing: 0

                        Repeater {
                            model: launcher.letters

                            Text {
                                required property string modelData
                                width: strip.width
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                font.family: Theme.font
                                font.pixelSize: Math.max(9, Math.min(Theme.fontSize, (main.height - 120) / Math.max(1, launcher.letters.length) - 2))
                                color: stripMa.containsMouse ? Theme.accent : Theme.muted
                                Behavior on color { ColorAnimation { duration: Theme.fast } }
                                MouseArea {
                                    id: stripMa
                                    anchors { fill: parent; margins: -1 }
                                    hoverEnabled: true
                                    onClicked: launcher.jumpTo(parent.modelData)
                                }
                            }
                        }
                    }
                }
            }

            Rectangle { width: 1; height: parent.height; color: Theme.border }

            Column {
                id: side
                width: 320
                height: parent.height
                spacing: 12

                Text {
                    text: "\uf005  Favourites"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    font.bold: true
                    color: Theme.text
                    height: box.height
                    verticalAlignment: Text.AlignVCenter
                }

                Text {
                    visible: launcher.favorites.length === 0
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: "Click the star next to an app to pin it here. Drag to reorder."
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }

                Flickable {
                    width: parent.width
                    height: parent.height - 60
                    contentHeight: launcher.favorites.length * 60
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Repeater {
                        model: launcher.favorites

                        Item {
                            id: slot
                            required property int index
                            required property var modelData
                            y: index * 60
                            width: parent.width
                            height: 60

                            Rectangle {
                                id: fav
                                width: parent.width
                                height: 56
                                radius: Theme.radius
                                z: favMa.drag.active ? 10 : 0
                                opacity: favMa.drag.active ? 0.85 : 1
                                color: favMa.drag.active ? Theme.cardBg : favMa.containsMouse ? Theme.hover : "transparent"
                                Behavior on color { ColorAnimation { duration: Theme.fast } }
                                border.color: favMa.drag.active ? Theme.accent : "transparent"

                                MouseArea {
                                    id: favMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    drag.target: fav
                                    drag.axis: Drag.YAxis
                                    onClicked: launcher.launch({ kind: "app", entry: slot.modelData })
                                    onReleased: {
                                        const target = Math.max(0, Math.min(launcher.favorites.length - 1,
                                            Math.round((slot.y + fav.y) / 60)));
                                        fav.y = 0;
                                        if (target !== slot.index) {
                                            Conf.moveFavorite(Conf.favorites.indexOf(slot.modelData.id),
                                                Conf.favorites.indexOf(launcher.favorites[target].id));
                                        }
                                    }
                                }

                                Image {
                                    id: favIcon
                                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                                    width: 36; height: 36
                                    sourceSize: Qt.size(72, 72)
                                    source: Quickshell.iconPath(slot.modelData.icon, "application-x-executable")
                                }
                                Text {
                                    anchors { left: favIcon.right; leftMargin: 12; right: favStar.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: slot.modelData.name
                                    elide: Text.ElideRight
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize + 1
                                    color: Theme.text
                                }
                                Star {
                                    id: favStar
                                    on: true
                                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                    onToggled: Conf.toggleFavorite(slot.modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
