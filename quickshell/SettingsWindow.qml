import QtQuick
import QtQuick.Layouts
import Quickshell

FloatingWindow {
    id: win
    property bool open: false
    property int page: 0

    visible: open
    title: "qs-settings"
    implicitWidth: 1040
    implicitHeight: 720
    color: Theme.cardBg
    onVisibleChanged: if (!visible) open = false

    readonly property var pages: [
        { icon: "\uf245", label: "Mouse & touchpad" },
        { icon: "\uf108", label: "Displays" },
        { icon: "\uf11c", label: "Keyboard" },
        { icon: "\uf028", label: "Sound" },
        { icon: "\uf1eb", label: "Network" },
        { icon: "\uf293", label: "Bluetooth" },
        { icon: "\uf0e7", label: "Power & idle" },
        { icon: "\uf03e", label: "Wallpaper & theme" },
        { icon: "\uf085", label: "Widgets & effects" },
        { icon: "\uf02f", label: "Printers" },
        { icon: "\uf0f3", label: "Notifications" },
        { icon: "\uf2d0", label: "Bar" },
        { icon: "\uf031", label: "Appearance" },
        { icon: "\uf013", label: "Default apps" },
        { icon: "\uf2d2", label: "Window rules" },
        { icon: "\uf120", label: "Shortcuts" },
        { icon: "\uf017", label: "Date & time" },
        { icon: "\uf084", label: "Keyring" },
        { icon: "\uf0c7", label: "Backup" },
        { icon: "\uf121", label: "Developer", dev: true }
    ]

    // ---- Search: indexes every SettingRow (items with string label + hint) of every page at query time
    property var results: []

    function collect(item, out) {
        for (const c of item.children) {
            if (typeof c.label === "string" && typeof c.hint === "string" && c.label !== "") out.push(c);
            collect(c, out);
        }
    }

    function search(q) {
        q = q.trim().toLowerCase();
        if (q === "") { results = []; return; }
        const out = [];
        for (let i = 0; i < pages.length; i++) {
            if (pages[i].dev && Conf.ui.devMode !== true) continue;
            const rows = [];
            collect(stack.children[i], rows);
            for (const r of rows)
                if (r.label.toLowerCase().indexOf(q) >= 0 || r.hint.toLowerCase().indexOf(q) >= 0)
                    out.push({ page: i, item: r, label: r.label, where: pages[i].label });
            if (pages[i].label.toLowerCase().indexOf(q) >= 0)
                out.push({ page: i, item: null, label: pages[i].label, where: "Page" });
        }
        results = out.slice(0, 12);
    }

    function jump(r) {
        page = r.page;
        searchField.text = "";
        const flick = stack.children[r.page];
        if (r.item && flick && flick.contentItem) {
            const y = r.item.mapToItem(flick.contentItem, 0, 0).y;
            flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, y - 20));
        }
    }

    function show(index) {
        if (index !== undefined) page = index;
        open = true;
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.cardBg

        Rectangle {
            id: sidebar
            width: 230
            height: parent.height
            color: Theme.hover

            Flickable {
                anchors { fill: parent; margins: 12 }
                contentWidth: width
                contentHeight: sideCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

            Column {
                id: sideCol
                width: parent.width
                spacing: 4

                Text {
                    bottomPadding: 10
                    text: "Settings"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 5
                    font.bold: true
                    color: Theme.text
                }

                Field {
                    id: searchField
                    width: parent.width
                    placeholder: "\uf002  Search settings"
                    onTextChanged: win.search(text)
                }

                Repeater {
                    model: searchField.text.trim() !== "" ? win.results : []

                    Rectangle {
                        required property var modelData
                        width: parent.width
                        height: 46
                        radius: Theme.radiusSm
                        color: sr.containsMouse ? Theme.hover : "transparent"
                        Column {
                            anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            Text {
                                width: parent.width
                                text: modelData.label
                                elide: Text.ElideRight
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                color: Theme.text
                            }
                            Text {
                                text: modelData.where
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 3
                                color: Theme.muted
                            }
                        }
                        MouseArea {
                            id: sr
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: win.jump(modelData)
                        }
                    }
                }

                Text {
                    visible: searchField.text.trim() !== "" && win.results.length === 0
                    leftPadding: 12
                    text: "No matching setting"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }

                Repeater {
                    model: searchField.text.trim() === "" ? win.pages : []

                    Rectangle {
                        required property int index
                        required property var modelData
                        visible: !modelData.dev || Conf.ui.devMode === true
                        width: parent.width
                        height: 40
                        radius: Theme.radiusSm
                        color: index === win.page ? Theme.accentSoft
                             : (ma.containsMouse ? Theme.hover : "transparent")
                        Behavior on color { ColorAnimation { duration: Theme.fast } }

                        Row {
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 12
                            Text {
                                width: 20
                                text: modelData.icon
                                horizontalAlignment: Text.AlignHCenter
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize + 1
                                color: index === win.page ? Theme.accent : Theme.muted
                            }
                            Text {
                                text: modelData.label
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                color: index === win.page ? Theme.accent : Theme.text
                            }
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: win.page = index
                        }
                    }
                }
            }
            }
        }

        StackLayout {
            id: stack
            anchors { left: sidebar.right; right: parent.right; top: settingsError.visible ? settingsError.bottom : parent.top; bottom: parent.bottom; margins: 24 }
            currentIndex: win.page

            MousePage {}
            DisplayPage {}
            KeyboardPage {}
            SoundPage {}
            NetworkPage {}
            BluetoothPage {}
            PowerPage {}
            WallpaperPage {}
            WidgetsPage {}
            PrintersPage {}
            NotificationsPage {}
            BarPage {}
            AppearancePage {}
            DefaultAppsPage {}
            WindowRulesPage {}
            ShortcutsPage {}
            DateTimePage {}
            KeyringPage {}
            BackupPage {}
            DeveloperPage {}
        }

        Text {
            id: settingsError
            anchors { left: sidebar.right; right: parent.right; top: parent.top; margins: 12 }
            visible: Conf.storageError !== ""
            text: Conf.storageError
            wrapMode: Text.Wrap
            color: Theme.critical
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }
}
