import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Page {
    id: page
    property bool editSecondary: false
    Heading { text: "Bar" }

    SettingRow {
        label: "Auto-hide"
        hint: "The bar slides away and reappears when the pointer touches the top edge"
        Toggle { checked: Conf.bar.autoHide === true; onToggled: v => Conf.setSection("bar", "autoHide", v) }
    }
    SettingRow {
        label: "Shape"
        hint: "Islands: separate pills. Single: one rounded strip. Docked: full-width, flush to the screen edge (ignores margin and radius)"
        Dropdown {
            width: 300
            model: ["Islands", "Single bar", "Docked"]
            currentIndex: Math.max(0, ["islands", "single", "docked"].indexOf(Theme.shape))
            onActivated: i => Conf.setSection("bar", "shape", ["islands", "single", "docked"][i])
        }
    }
    SettingRow {
        label: "Position"
        Dropdown {
            width: 300
            model: ["Top", "Bottom"]
            currentIndex: Theme.atBottom ? 1 : 0
            onActivated: i => Conf.setSection("bar", "position", i === 1 ? "bottom" : "top")
        }
    }
    SettingRow {
        label: "Workspace style"
        hint: "Number with app icons, app icons only, numbers only, or dots. Workspaces shown on other monitors get an outline"
        Dropdown {
            width: 300
            model: ["Number and app icons", "App icons only", "Numbers", "Dots"]
            currentIndex: Math.max(0, ["icons", "iconsonly", "numbers", "dots"].indexOf(Conf.bar.wsStyle || "icons"))
            onActivated: i => Conf.setSection("bar", "wsStyle", ["icons", "iconsonly", "numbers", "dots"][i])
        }
    }
    SettingRow {
        label: "Only this screen's workspaces"
        hint: "The primary bar lists only the workspaces on its own monitor. Bars on other screens always do"
        Toggle { checked: Conf.bar.wsOwnOnly === true; onToggled: v => Conf.setSection("bar", "wsOwnOnly", v) }
    }
    SettingRow {
        label: "Icon size"
        hint: "Size of icons and text in the bar (also grows the bar height)"
        Slider {
            width: 300
            from: 11; to: 22; stepSize: 1
            showValue: true
            suffix: " px"
            value: Theme.barFontSize
            onCommitted: v => Conf.setSection("bar", "iconSize", Math.round(v))
        }
    }
    SettingRow {
        label: "Auto colour"
        hint: "Tint the active-window pill with a colour derived from the focused app"
        Toggle { checked: Conf.bar.autoColor === true; onToggled: v => Conf.setSection("bar", "autoColor", v) }
    }
    SettingRow {
        label: "Compact"
        hint: "Icons only; values and names appear while hovering an item"
        Toggle { checked: Conf.bar.compact === true; onToggled: v => Conf.setSection("bar", "compact", v) }
    }
    SettingRow {
        label: "Floating margin"
        hint: "Gap between the bar and the screen edge"
        Slider {
            width: 300
            from: 0; to: 24; stepSize: 1
            showValue: true
            suffix: " px"
            value: Conf.bar.margin
            onCommitted: v => Conf.setSection("bar", "margin", Math.round(v))
        }
    }
    SettingRow {
        label: "Corner radius"
        Slider {
            width: 300
            from: 0; to: 20; stepSize: 1
            showValue: true
            suffix: " px"
            value: Conf.bar.radius
            onCommitted: v => Conf.setSection("bar", "radius", Math.round(v))
        }
    }
    SettingRow {
        label: "Opacity"
        Slider {
            width: 300
            from: 0.3; to: 1; stepSize: 0.05
            decimals: 2
            showValue: true
            value: Conf.bar.opacity
            onCommitted: v => Conf.setSection("bar", "opacity", Math.round(v * 100) / 100)
        }
    }
    Heading { text: "Screens" }

    SettingRow {
        label: "Primary screen"
        hint: "Gets the full bar layout; every other screen uses the secondary layout"
        Dropdown {
            width: 300
            readonly property var names: Quickshell.screens.map(s => s.name)
            model: names
            currentIndex: Math.max(0, names.findIndex(n => Conf.isPrimary(n)))
            onActivated: i => Conf.setSection("bar", "primary", names[i])
        }
    }
    SettingRow {
        label: "Bar on other screens"
        hint: "Turn off to show the bar on the primary screen only"
        Toggle { checked: Conf.bar.secondary !== false; onToggled: v => Conf.setSection("bar", "secondary", v) }
    }

    Heading { text: "Layout" }

    SettingRow {
        label: "Edit layout for"
        Row {
            spacing: 8
            Btn { label: "Primary"; primary: !page.editSecondary; onClicked: page.editSecondary = false }
            Btn { label: "Other screens"; primary: page.editSecondary; onClicked: page.editSecondary = true }
        }
    }

    Text {
        width: parent.width
        text: "Drag \uf0c9 to reorder the right side of the bar, use the eye to hide an item and \uf078 to move it into the \"More\" dropdown panel (low-priority items; the button appears only when the panel has something to show). Dividers only show between visible items."
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }

    ReorderList {
        width: parent.width
        order: page.editSecondary ? Conf.bar.order2 : Conf.bar.order
        hidden: page.editSecondary ? Conf.bar.hidden2 : Conf.bar.hidden
        overflow: (page.editSecondary ? Conf.bar.overflow2 : Conf.bar.overflow) || []
        names: ({
            stats: "System stats", weather: "Weather", usb: "USB devices", caffeine: "Keep-awake indicator",
            night: "Night-light indicator", camera: "Camera in use", mic: "Microphone in use", network: "Network",
            bluetooth: "Bluetooth", brightness: "Brightness", volume: "Volume", battery: "Battery",
            tray: "System tray", more: "More (dropdown panel)", clock: "Clock", bell: "Notifications", gear: "Quick settings", power: "Power"
        })
        onMoved: (f, t) => Conf.moveBarItem(f, t, page.editSecondary)
        onToggled: id => Conf.toggleBarItem(id, page.editSecondary)
        onOverflowToggled: id => Conf.toggleOverflowItem(id, page.editSecondary)
        onRemoved: i => Conf.removeBarItem(i, page.editSecondary)
    }

    SettingRow {
        label: "Tray apps"
        hint: "Running tray apps. Turn one off to hide its icon (the app keeps running)"
        Column {
            spacing: 6
            Repeater {
                model: SystemTray.items
                Row {
                    required property var modelData
                    spacing: 10
                    Toggle {
                        checked: (Conf.bar.trayHidden || []).indexOf(modelData.id) < 0
                        onToggled: v => Conf.toggleTrayHidden(modelData.id)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.title || modelData.id
                        color: Theme.text
                        font.family: Theme.font
                    }
                }
            }
        }
    }

    SettingRow {
        label: "Layout actions"
        Row {
            spacing: 8
            Btn { label: "Add divider"; onClicked: Conf.addBarSeparator(page.editSecondary) }
            Btn { label: "Reset layout"; onClicked: Conf.resetBarLayout(page.editSecondary) }
        }
    }

    SettingRow {
        label: "Reset"
        Btn {
            label: "Defaults"
            onClicked: {
                Conf.setSection("bar", "compact", false);
                Conf.setSection("bar", "shape", "islands");
                Conf.setSection("bar", "position", "top");
                Conf.setSection("bar", "wsStyle", "icons");
                Conf.setSection("bar", "wsOwnOnly", false);
                Conf.setSection("bar", "iconSize", 0);
                Conf.setSection("bar", "margin", 8);
                Conf.setSection("bar", "radius", 12);
                Conf.setSection("bar", "opacity", 0.95);
            }
        }
    }
}
