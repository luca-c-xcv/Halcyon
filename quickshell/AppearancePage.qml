import QtQuick

Page {
    id: page

    // Installed Nerd Font families (the bar relies on their glyphs)
    readonly property var fonts: Qt.fontFamilies().filter(f => /Nerd Font/i.test(f))
    readonly property int idx: fonts.indexOf(Theme.font)

    readonly property var modes: ["dark", "light", "auto"]
    readonly property var presets: [
        { name: "Blue", c: "#8ab4f8" }, { name: "Mauve", c: "#c58af9" }, { name: "Rose", c: "#ff8bcb" },
        { name: "Red", c: "#f28b82" }, { name: "Peach", c: "#ffab70" }, { name: "Yellow", c: "#fdd663" },
        { name: "Green", c: "#81c995" }, { name: "Teal", c: "#78d9ec" }, { name: "Mono", c: "#e0e0e0" }
    ]

    Heading { text: "Appearance" }

    SettingRow {
        label: "Theme"
        hint: "Auto is light from 07:00 to 19:00"
        Dropdown {
            width: 300
            model: ["Dark", "Light", "Auto (by time)"]
            currentIndex: Math.max(0, page.modes.indexOf(Theme.mode))
            onActivated: i => Conf.setSection("ui", "theme", page.modes[i])
        }
    }
    SettingRow {
        label: "Soft shadows"
        hint: "Drop shadow under popups and panels"
        Toggle { checked: Theme.shadows; onToggled: v => Conf.setSection("ui", "shadows", v) }
    }

    Heading { text: "Accent" }

    Flow {
        width: parent.width
        spacing: 10
        Repeater {
            model: page.presets

            Rectangle {
                required property var modelData
                width: 96; height: 34; radius: Theme.radiusSm
                color: Theme.hover
                border.width: 2
                border.color: Qt.colorEqual(Theme.accent, modelData.c) ? modelData.c : "transparent"
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Rectangle { width: 14; height: 14; radius: 7; color: modelData.c; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: modelData.name
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        color: Theme.text
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Conf.applyAccent(modelData.c)
                }
            }
        }
    }
    SettingRow {
        label: "Custom colour"
        hint: "Hex value such as #ff9800; press Enter to apply"
        Field {
            width: 140
            placeholder: Theme.accent.toString()
            onAccepted: t => { if (/^#[0-9a-fA-F]{6}$/.test(t.trim())) Conf.applyAccent(t.trim()); }
        }
    }

    Heading { text: "Font" }

    SettingRow {
        label: "Family"
        hint: "Nerd Font families only, so icons keep working. Applies to the whole shell"
        Dropdown {
            width: 300
            model: page.fonts
            currentIndex: page.idx
            onActivated: i => Conf.setSection("ui", "font", page.fonts[i])
        }
    }
    SettingRow {
        label: "Font size"
        Slider {
            width: 300
            from: 11; to: 18; stepSize: 1
            showValue: true
            suffix: " px"
            value: Theme.fontSize
            onCommitted: v => Conf.setSection("ui", "fontSize", Math.round(v))
        }
    }
    SettingRow {
        label: "Reset fonts"
        Btn {
            label: "Defaults"
            onClicked: {
                Conf.setSection("ui", "font", "");
                Conf.setSection("ui", "fontSize", 0);
            }
        }
    }

    Heading { text: "Quick settings tiles" }
    Text {
        width: parent.width
        text: "Drag \uf0c9 to reorder the tiles of the quick settings panel; the eye hides a tile."
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }
    ReorderList {
        width: parent.width
        order: Conf.quick.order
        hidden: Conf.quick.hidden
        names: ({
            wifi: "Wi-Fi", bluetooth: "Bluetooth", dnd: "Do not disturb", power: "Power profile",
            night: "Night light", caffeine: "Keep awake", animations: "Animations", blur: "Blur", theme: "Theme"
        })
        onMoved: (f, t) => Conf.moveQuick(f, t)
        onToggled: id => Conf.toggleQuick(id)
    }
    SettingRow {
        label: "Reset tiles"
        Btn { label: "Defaults"; onClicked: Conf.resetQuick() }
    }

    Heading { text: "Lock screen" }
    SettingRow {
        label: "Fingerprint unlock"
        hint: "Requires fprintd, pam_fprintd and an enrolled fingerprint; password remains available"
        Toggle { checked: Conf.ui.lockFingerprint === true; onToggled: v => Conf.setSection("ui", "lockFingerprint", v) }
    }
    SettingRow {
        label: "Clock size"
        Dropdown {
            width: 200
            readonly property var sizes: ["large", "medium", "small"]
            model: ["Large", "Medium", "Small"]
            currentIndex: Math.max(0, sizes.indexOf(Conf.ui.lockClock || "large"))
            onActivated: i => Conf.setSection("ui", "lockClock", sizes[i])
        }
    }
    SettingRow {
        label: "24-hour clock"
        Toggle { checked: Conf.ui.lock24h !== false; onToggled: v => Conf.setSection("ui", "lock24h", v) }
    }
    SettingRow {
        label: "Show seconds"
        Toggle { checked: Conf.ui.lockSeconds === true; onToggled: v => Conf.setSection("ui", "lockSeconds", v) }
    }
    SettingRow {
        label: "Show date"
        Toggle { checked: Conf.ui.lockDate !== false; onToggled: v => Conf.setSection("ui", "lockDate", v) }
    }
    SettingRow {
        label: "Media controls"
        hint: "Track, play/pause and skip on the lock screen while a player is running"
        Toggle { checked: Conf.ui.lockMedia !== false; onToggled: v => Conf.setSection("ui", "lockMedia", v) }
    }

    Heading { text: "Developer" }
    SettingRow {
        label: "Developer mode"
        hint: "Adds a Developer page to Settings: dependency self-check and the Quickshell log"
        Toggle { checked: Conf.ui.devMode === true; onToggled: v => Conf.setSection("ui", "devMode", v) }
    }
}
