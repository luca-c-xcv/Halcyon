import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Pipewire

// Everything at a glance: clock, weather, media, sliders, toggles, system load and latest notifications.
// Open with the launcher button's right click or `qs ipc call dashboard toggle`.
PanelWindow {
    id: dash
    property bool open: false
    property var hub: null

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null

    property real shown: open ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: open || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; left: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; left: Theme.edge - Theme.shadowPad }
    implicitWidth: 720 + 2 * Theme.shadowPad
    implicitHeight: Math.max(left.implicitHeight, right.implicitHeight) + 40 + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-dashboard"

    onOpenChanged: if (open) Weather.refresh()
    StatsConsumer { active: dash.visible }

    HyprlandFocusGrab {
        windows: [dash]
        active: dash.open
        onCleared: dash.open = false
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    component Panel: Rectangle {
        default property alias content: inner.data
        width: parent.width
        height: inner.implicitHeight + 24
        radius: Theme.radius
        color: Theme.cardBg
        Column {
            id: inner
            anchors { fill: parent; margins: 12 }
            spacing: 8
        }
    }

    component Label: Text {
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.text
    }

    component Meter: Item {
        property string name
        property real value: 0
        property color tone: Theme.accent
        width: parent.width
        height: 20
        Label { text: parent.name; width: 44; color: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
        Rectangle {
            id: bar
            anchors { left: parent.left; leftMargin: 52; right: parent.right; rightMargin: 48; verticalCenter: parent.verticalCenter }
            height: 6; radius: 3; color: Theme.hover
            Rectangle {
                width: bar.width * Math.min(1, parent.parent.value / 100)
                height: parent.height; radius: 3; color: parent.parent.tone
                Behavior on width { NumberAnimation { duration: Theme.normal } }
            }
        }
        Label { text: Math.round(parent.value) + "%"; anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: dash.shown
        focus: true
        Keys.onEscapePressed: dash.open = false

        Row {
            anchors { fill: parent; margins: 20 }
            spacing: 16

            Column {
                id: left
                width: (parent.width - 16) / 2
                spacing: 12

                Panel {
                    Label {
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        font.pixelSize: 44
                        font.bold: true
                        color: Theme.accent
                    }
                    Label { text: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy"); color: Theme.muted }
                }

                Panel {
                    visible: Weather.ok
                    Row {
                        spacing: 12
                        Label { text: Weather.icon; font.pixelSize: 34; anchors.verticalCenter: parent.verticalCenter }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Label { text: Weather.temp + Weather.unit + "  " + Weather.desc; font.bold: true }
                            Label {
                                text: Weather.place + "  ·  feels " + Weather.feels + "°  ·  " + Weather.humidity + "% humidity"
                                color: Theme.muted
                                font.pixelSize: Theme.fontSize - 2
                            }
                        }
                    }
                    Row {
                        spacing: 16
                        Repeater {
                            model: Weather.days
                            Column {
                                required property var modelData
                                Label { text: Qt.formatDate(new Date(modelData.date), "ddd"); color: Theme.muted; font.pixelSize: Theme.fontSize - 2 }
                                Label { text: Weather.iconFor(modelData.code) + " " + modelData.max + "° / " + modelData.min + "°"; font.pixelSize: Theme.fontSize - 1 }
                            }
                        }
                    }
                }

                Panel { MediaCard { width: parent.width } }
            }

            Column {
                id: right
                width: (parent.width - 16) / 2
                spacing: 12

                Panel {
                    Row {
                        spacing: 10
                        Label { text: dash.audio && dash.audio.muted ? "\uf026" : "\uf028"; width: 20; anchors.verticalCenter: parent.verticalCenter }
                        Slider {
                            width: parent.parent.width - 30
                            anchors.verticalCenter: parent.verticalCenter
                            from: 0; to: 100
                            showValue: true; suffix: "%"
                            value: dash.audio ? dash.audio.volume * 100 : 0
                            onCommitted: v => { if (dash.audio) dash.audio.volume = v / 100; }
                        }
                    }
                    Row {
                        visible: Brightness.available
                        spacing: 10
                        Label { text: "\uf185"; width: 20; anchors.verticalCenter: parent.verticalCenter }
                        Slider {
                            width: parent.parent.width - 30
                            anchors.verticalCenter: parent.verticalCenter
                            from: 0; to: 100
                            showValue: true; suffix: "%"
                            value: Brightness.percent
                            onCommitted: v => Brightness.setPercent(v)
                        }
                    }
                }

                Grid {
                    width: parent.width
                    columns: 2
                    spacing: 8
                    Tile {
                        width: (parent.width - 8) / 2; height: 48
                        icon: dash.hub && dash.hub.dnd ? "\uf1f6" : "\uf0f3"
                        label: "DND"
                        active: dash.hub ? dash.hub.quiet : false
                        onClicked: if (dash.hub) dash.hub.dnd = !dash.hub.dnd
                    }
                    Tile {
                        width: (parent.width - 8) / 2; height: 48
                        icon: "\uf186"
                        label: "Night light"
                        active: Ui.night
                        onClicked: Ui.toggleNight()
                    }
                    Tile {
                        width: (parent.width - 8) / 2; height: 48
                        icon: "\uf0f4"
                        label: "Keep awake"
                        active: Ui.caffeine
                        onClicked: Ui.caffeine = !Ui.caffeine
                    }
                    Tile {
                        width: (parent.width - 8) / 2; height: 48
                        icon: Theme.light ? "\uf185" : "\uf186"
                        label: Theme.light ? "Light" : "Dark"
                        onClicked: Conf.setSection("ui", "theme", Theme.light ? "dark" : "light")
                    }
                }

                Panel {
                    Meter { name: "CPU"; value: Stats.cpu; tone: Stats.cpu >= 90 ? Theme.critical : Stats.cpu >= 70 ? Theme.warning : Theme.accent }
                    Meter { name: "RAM"; value: Stats.mem; tone: Stats.mem >= 90 ? Theme.critical : Stats.mem >= 75 ? Theme.warning : Theme.accent }
                    Label {
                        text: "\uf063 " + Stats.speed(Stats.down) + "    \uf062 " + Stats.speed(Stats.up)
                            + (Stats.temp > 0 ? "    \uf2c9 " + Stats.temp + "°" : "")
                        color: Theme.muted
                        font.pixelSize: Theme.fontSize - 1
                    }
                }

                Panel {
                    Row {
                        width: parent.width
                        Label { text: "Notifications"; font.bold: true; width: parent.width - more.width }
                        Label {
                            id: more
                            text: "Open"
                            color: Theme.accent
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { dash.open = false; if (dash.hub) dash.hub.centerOpen = true; }
                            }
                        }
                    }
                    Label {
                        visible: !dash.hub || dash.hub.list.length === 0
                        text: "Nothing new"
                        color: Theme.muted
                    }
                    Repeater {
                        model: dash.hub ? dash.hub.list.slice(0, 3) : []
                        Label {
                            required property var modelData
                            width: parent.width
                            text: modelData.appName + ": " + modelData.summary
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.pixelSize: Theme.fontSize - 1
                        }
                    }
                }
            }
        }
    }
}
