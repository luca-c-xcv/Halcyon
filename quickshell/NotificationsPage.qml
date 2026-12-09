import QtQuick

Page {
    id: page
    readonly property var modes: ["normal", "silent", "priority", "quiet"]
    readonly property var modeText: ({
        normal: "Normal",
        silent: "Silent (popup, no sound)",
        priority: "Priority (ignores Do Not Disturb)",
        quiet: "Quiet (no popup, no sound)"
    })

    function validTime(t) { return /^([01]?[0-9]|2[0-3]):[0-5][0-9]$/.test(t.trim()); }

    Heading { text: "Sound" }

    SettingRow {
        label: "Notification sound"
        hint: "Plays the freedesktop \"message\" sound (needs sound-theme-freedesktop and pulseaudio-utils)"
        Toggle { checked: Conf.notif.sound !== false; onToggled: v => Conf.setSection("notif", "sound", v) }
    }

    Heading { text: "Quiet hours" }

    SettingRow {
        label: "Schedule Do Not Disturb"
        hint: "Non-critical popups and sounds are held back during these hours (they still reach the panel)"
        Toggle { checked: Conf.notif.schedule === true; onToggled: v => Conf.setSection("notif", "schedule", v) }
    }
    SettingRow {
        label: "From"
        hint: "24-hour time, HH:MM. Press Enter to apply."
        Field {
            width: 100
            text: Conf.notif.from
            onAccepted: t => { if (page.validTime(t)) Conf.setSection("notif", "from", t.trim()); }
        }
    }
    SettingRow {
        label: "To"
        Field {
            width: 100
            text: Conf.notif.to
            onAccepted: t => { if (page.validTime(t)) Conf.setSection("notif", "to", t.trim()); }
        }
    }

    Heading { text: "Per-app rules" }

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: "You can also click the bell next to an app's name in the notification panel to cycle its rule."
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }

    SettingRow {
        label: "Add a rule"
        hint: "App name exactly as shown in the notification panel"
        Row {
            spacing: 8
            Field { id: newApp; width: 180; placeholder: "App name" }
            Btn {
                label: "Add"
                primary: true
                onClicked: { if (newApp.text.trim() !== "") { Conf.setRule(newApp.text.trim(), "silent"); newApp.text = ""; } }
            }
        }
    }

    Repeater {
        model: Object.keys(Conf.notif.rules)

        SettingRow {
            required property string modelData
            label: modelData
            hint: page.modeText[Conf.notif.rules[modelData]] || ""
            Row {
                spacing: 8
                Btn {
                    label: "Change"
                    onClicked: {
                        const cur = page.modes.indexOf(Conf.notif.rules[modelData]);
                        Conf.setRule(modelData, page.modes[(cur + 1) % page.modes.length]);
                    }
                }
                Btn { label: "Remove"; danger: true; onClicked: Conf.setRule(modelData, "normal") }
            }
        }
    }

    Heading { text: "Muted apps" }

    Text {
        visible: Object.keys(Conf.muted).length === 0
        text: "None. Muted apps are dropped completely (except critical notifications)."
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }
    Repeater {
        model: Object.keys(Conf.muted)

        SettingRow {
            required property string modelData
            label: modelData
            Btn {
                label: "Unmute"
                onClicked: { delete Conf.muted[modelData]; Conf.touch(); }
            }
        }
    }
}
