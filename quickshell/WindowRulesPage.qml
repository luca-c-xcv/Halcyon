import QtQuick
import Quickshell
import Quickshell.Hyprland

// Per-app window rules (float / tile / workspace / pin / centre / opacity), written to qs-windowrules.conf.
Page {
    id: page

    readonly property var openClasses: {
        const seen = {};
        for (const t of Hyprland.toplevels.values) {
            const c = t.lastIpcObject && t.lastIpcObject.class ? t.lastIpcObject.class : (t.wayland ? t.wayland.appId : "");
            if (c) seen[c] = true;
        }
        return Object.keys(seen).sort();
    }

    Heading { text: "Window rules" }
    Text {
        width: parent.width
        text: "Set a default opacity for all windows, then add per-app rules below if you want exceptions. Rules apply to windows opened after you press Apply (Hyprland reload)."
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
        bottomPadding: 8
    }

    SettingRow {
        label: "Focused-window opacity"
        hint: "1.00 is fully opaque"
        Slider {
            width: 240
            from: 0.3; to: 1; stepSize: 0.05
            showValue: true; decimals: 2
            value: Conf.activeOpacity
            onCommitted: v => Conf.setWindowOpacity(v, Conf.inactiveOpacity)
        }
    }

    SettingRow {
        label: "Unfocused-window opacity"
        hint: "1.00 is fully opaque"
        Slider {
            width: 240
            from: 0.3; to: 1; stepSize: 0.05
            showValue: true; decimals: 2
            value: Conf.inactiveOpacity
            onCommitted: v => Conf.setWindowOpacity(Conf.activeOpacity, v)
        }
    }

    SettingRow {
        label: "Add a rule for an open window"
        hint: "Pick one of the running apps"
    }
    Flow {
        width: parent.width
        spacing: 6
        Repeater {
            model: page.openClasses
            Btn {
                required property string modelData
                label: "+ " + modelData
                onClicked: Conf.addRule(modelData)
            }
        }
    }

    SettingRow {
        label: "Add by class name"
        hint: "Exact window class, e.g. firefox"
        Row {
            spacing: 8
            Field { id: manual; width: 200; placeholder: "class"; onAccepted: t => { Conf.addRule(t); manual.text = ""; } }
            Btn { label: "Add"; onClicked: { Conf.addRule(manual.text); manual.text = ""; } }
        }
    }

    Repeater {
        model: Conf.rules

        Rectangle {
            id: card
            required property var modelData
            required property int index
            width: parent.width
            height: inner.implicitHeight + 24
            radius: Theme.radiusSm
            color: Theme.hover

            Column {
                id: inner
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                spacing: 0

                Row {
                    width: parent.width
                    Text {
                        width: parent.width - del.width
                        text: card.modelData.cls
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                        font.bold: true
                        color: Theme.accent
                    }
                    Btn { id: del; label: "Remove"; danger: true; onClicked: Conf.removeRule(card.index) }
                }
                SettingRow {
                    label: "Mode"
                    Dropdown {
                        width: 200
                        readonly property var modes: ["", "float", "tile"]
                        model: ["Default", "Always float", "Always tile"]
                        currentIndex: Math.max(0, modes.indexOf(card.modelData.mode))
                        onActivated: i => Conf.setRuleField(card.index, "mode", modes[i])
                    }
                }
                SettingRow {
                    label: "Open on workspace"
                    Dropdown {
                        width: 200
                        model: ["Current", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
                        currentIndex: Math.max(0, Math.min(10, card.modelData.ws))
                        onActivated: i => Conf.setRuleField(card.index, "ws", i)
                    }
                }
                SettingRow {
                    label: "Do not switch to that workspace"
                    Toggle { checked: card.modelData.silent === true; onToggled: v => Conf.setRuleField(card.index, "silent", v) }
                }
                SettingRow {
                    label: "Pin (show on every workspace)"
                    Toggle { checked: card.modelData.pin === true; onToggled: v => Conf.setRuleField(card.index, "pin", v) }
                }
                SettingRow {
                    label: "Centre on open"
                    Toggle { checked: card.modelData.center === true; onToggled: v => Conf.setRuleField(card.index, "center", v) }
                }
                SettingRow {
                    label: "Opacity"
                    Slider {
                        width: 240
                        from: 0.3; to: 1; stepSize: 0.05
                        showValue: true; decimals: 2
                        value: card.modelData.opacity
                        onCommitted: v => Conf.setRuleField(card.index, "opacity", v)
                    }
                }
            }
        }
    }

    Text {
        visible: Conf.rules.length === 0
        topPadding: 8
        text: "No rules yet."
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.muted
    }

    SettingRow {
        label: "Apply"
        hint: "Reloads Hyprland so the rules take effect"
        Btn { label: "Apply rules"; primary: true; onClicked: Quickshell.execDetached(["sh", "-c", "sleep 0.5; hyprctl reload"]) }
    }
}
