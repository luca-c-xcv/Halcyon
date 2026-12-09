import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

PanelWindow {
    id: panel
    required property var hub
    property bool open: false
    signal settingsRequested()
    signal lockRequested()
    signal powerRequested()

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var adapter: Bluetooth.defaultAdapter
    property bool wifiOn: true

    property real shown: (open) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
    implicitWidth: 372 + 2 * Theme.shadowPad
    implicitHeight: (content.implicitHeight + 32) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-quicksettings"

    onOpenChanged: if (open) { wifiState.run(["nmcli", "radio", "wifi"]); Brightness.refresh(); }

    PwObjectTracker { objects: [panel.sink, panel.source] }
    Cmd { id: wifiState; onFinished: text => panel.wifiOn = text.trim() === "enabled" }
    Cmd { id: wifiSet; onFinished: text => wifiState.run(["nmcli", "radio", "wifi"]) }

    HyprlandFocusGrab {
        windows: [panel]
        active: panel.open
        onCleared: panel.open = false
    }

    Component {
        id: t_wifi
            Tile {
        width: (content.width - 8) / 2
                icon: "\uf1eb"
                label: "Wi-Fi"
                detail: panel.wifiOn ? "On" : "Off"
                active: panel.wifiOn
                onClicked: wifiSet.run(["nmcli", "radio", "wifi", panel.wifiOn ? "off" : "on"])
            }
    }
    Component {
        id: t_bluetooth
            Tile {
        width: (content.width - 8) / 2
                icon: "\uf293"
                label: "Bluetooth"
                detail: !panel.adapter ? "No adapter" : panel.adapter.enabled ? "On" : "Off"
                active: panel.adapter ? panel.adapter.enabled : false
                onClicked: if (panel.adapter) panel.adapter.enabled = !panel.adapter.enabled
            }
    }
    Component {
        id: t_dnd
            Tile {
        width: (content.width - 8) / 2
                icon: panel.hub.dnd ? "\uf1f6" : "\uf0f3"
                label: "Do not disturb"
                detail: panel.hub.dnd ? "On" : panel.hub.scheduled ? "Quiet hours" : "Off"
                active: panel.hub.quiet
                onClicked: panel.hub.dnd = !panel.hub.dnd
            }
    }
    Component {
        id: t_power
            Tile {
        width: (content.width - 8) / 2
                icon: "\uf0e7"
                label: PowerProfiles.profile === PowerProfile.PowerSaver ? "Power saver"
                     : PowerProfiles.profile === PowerProfile.Performance ? "Performance" : "Balanced"
                detail: "Tap to cycle"
                active: PowerProfiles.profile !== PowerProfile.Balanced
                onClicked: {
                    const p = PowerProfiles.profile;
                    if (p === PowerProfile.PowerSaver) PowerProfiles.profile = PowerProfile.Balanced;
                    else if (p === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile)
                        PowerProfiles.profile = PowerProfile.Performance;
                    else PowerProfiles.profile = PowerProfile.PowerSaver;
                }
            }
    }
    Component {
        id: t_night
            Tile {
        width: (content.width - 8) / 2
                icon: "\uf186"
                label: "Night light"
                detail: Ui.night ? Conf.night.temp + " K" : "Off"
                active: Ui.night
                onClicked: Ui.toggleNight()
            }
    }
    Component {
        id: t_caffeine
            Tile {
        width: (content.width - 8) / 2
                icon: "\uf0f4"
                label: "Keep awake"
                detail: Ui.caffeine ? "Idle inhibited" : "Off"
                active: Ui.caffeine
                onClicked: Ui.caffeine = !Ui.caffeine
            }
    }
    Component {
        id: t_animations
            Tile {
        width: (content.width - 8) / 2
                icon: "\uf008"
                label: "Animations"
                detail: Conf.ui.animations === false ? "Off" : "On"
                active: Conf.ui.animations !== false
                onClicked: Conf.setUi("animations", Conf.ui.animations === false)
            }
    }
    Component {
        id: t_blur
            Tile {
        width: (content.width - 8) / 2
                icon: "\uf043"
                label: "Blur"
                detail: Conf.ui.blur === false ? "Off" : "On"
                active: Conf.ui.blur !== false
                onClicked: Conf.setUi("blur", Conf.ui.blur === false)
            }
    }
    Component {
        id: t_theme
        Tile {
            width: (content.width - 8) / 2
            icon: Theme.light ? "\uf185" : "\uf186"
            label: "Theme"
            detail: Conf.ui.theme === "light" ? "Light" : Conf.ui.theme === "dark" ? "Dark" : "Auto"
            active: Theme.light
            onClicked: Conf.setSection("ui", "theme", Conf.ui.theme === "light" ? "dark" : Conf.ui.theme === "dark" ? "auto" : "light")
        }
    }

    readonly property var tiles: ({
        wifi: t_wifi, bluetooth: t_bluetooth, dnd: t_dnd, power: t_power, night: t_night,
        caffeine: t_caffeine, animations: t_animations, blur: t_blur, theme: t_theme
    })

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: panel.shown
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: panel.open = false

        Column {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 14

            Row {
                width: parent.width
                spacing: 10
                visible: panel.sink !== null
                Text {
                    width: 24
                    anchors.verticalCenter: parent.verticalCenter
                    text: panel.sink && panel.sink.audio.muted ? "\uf6a9" : "\uf028"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    color: Theme.text
                    MouseArea {
                        anchors.fill: parent
                        onClicked: panel.sink.audio.muted = !panel.sink.audio.muted
                    }
                }
                Slider {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 34
                    from: 0; to: 1; stepSize: 0.01
                    value: panel.sink ? panel.sink.audio.volume : 0
                    onMoved: v => panel.sink.audio.volume = v
                }
            }

            Row {
                width: parent.width
                spacing: 10
                visible: panel.source !== null
                Text {
                    width: 24
                    anchors.verticalCenter: parent.verticalCenter
                    text: panel.source && panel.source.audio.muted ? "\uf131" : "\uf130"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    color: Theme.text
                    MouseArea {
                        anchors.fill: parent
                        onClicked: panel.source.audio.muted = !panel.source.audio.muted
                    }
                }
                Slider {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 34
                    from: 0; to: 1; stepSize: 0.01
                    value: panel.source ? panel.source.audio.volume : 0
                    onMoved: v => panel.source.audio.volume = v
                }
            }

            Row {
                width: parent.width
                spacing: 10
                visible: Brightness.available
                Text {
                    width: 24
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\uf185"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    color: Theme.text
                }
                Slider {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 34
                    from: 1; to: 100; stepSize: 1
                    value: Brightness.percent
                    onCommitted: v => Brightness.setPercent(v)
                }
            }

            Grid {
                columns: 2
                spacing: 8
                width: parent.width

                Repeater {
                    model: Conf.quick.order.filter(k => Conf.quick.hidden.indexOf(k) < 0)
                    Loader {
                        required property string modelData
                        sourceComponent: panel.tiles[modelData]
                    }
                }
            }

            Row {
                spacing: 8
                Btn { label: "\uf013  Settings"; onClicked: { panel.open = false; panel.settingsRequested(); } }
                Btn { label: "\uf023  Lock"; onClicked: { panel.open = false; panel.lockRequested(); } }
                Btn { label: "\uf011"; danger: true; onClicked: { panel.open = false; panel.powerRequested(); } }
            }
        }
    }
}
