import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Pipewire

// Volume mixer opened from the bar: default output, master volume and one slider per playing app.
PanelWindow {
    id: mixer
    property bool open: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.audio && n.isStream && !n.isSink)

    function label(n) { return n.description || n.nickname || n.name; }
    function appName(n) {
        const p = n.properties || {};
        return p["application.name"] || n.nickname || n.description || n.name;
    }

    PwObjectTracker { objects: mixer.sinks.concat(mixer.streams) }

    property real shown: (open) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
    implicitWidth: 380 + 2 * Theme.shadowPad
    implicitHeight: (Math.min(560, content.implicitHeight + 32)) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-mixer"

    HyprlandFocusGrab {
        windows: [mixer]
        active: mixer.open
        onCleared: mixer.open = false
    }

    component Strip: Row {
        id: strip
        property var node: null
        property string title: ""
        width: parent.width
        spacing: 10

        Text {
            width: 24
            anchors.verticalCenter: parent.verticalCenter
            text: strip.node && strip.node.audio.muted ? "\uf6a9" : "\uf028"
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 2
            color: strip.node && strip.node.audio.muted ? Theme.muted : Theme.text
            MouseArea { anchors.fill: parent; onClicked: strip.node.audio.muted = !strip.node.audio.muted }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 34
            spacing: 2
            Text {
                width: parent.width
                text: strip.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                color: Theme.text
            }
            Slider {
                width: parent.width
                from: 0; to: 1.5; stepSize: 0.01
                value: strip.node ? strip.node.audio.volume : 0
                onMoved: v => strip.node.audio.volume = v
            }
        }
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: mixer.shown
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: mixer.open = false

        Flickable {
            anchors { fill: parent; margins: 16 }
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: content
                width: parent.width
                spacing: 12

                Text {
                    text: "Output"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 2
                    font.bold: true
                    color: Theme.text
                }

                Repeater {
                    model: mixer.sinks

                    Rectangle {
                        required property var modelData
                        readonly property bool isDefault: Pipewire.defaultAudioSink === modelData
                        width: content.width
                        height: 32
                        radius: Theme.radiusSm
                        color: isDefault ? Theme.accentSoft
                             : (devMa.containsMouse ? Theme.hover : "transparent")
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Text {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            verticalAlignment: Text.AlignVCenter
                            text: (parent.isDefault ? "\uf00c  " : "     ") + mixer.label(parent.modelData)
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            color: parent.isDefault ? Theme.accent : Theme.text
                        }
                        MouseArea {
                            id: devMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Quickshell.execDetached(["pactl", "set-default-sink", parent.modelData.name])
                        }
                    }
                }

                Strip { node: mixer.sink; title: "Master" }

                Text {
                    text: "Applications"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 2
                    font.bold: true
                    color: Theme.text
                }

                Text {
                    visible: mixer.streams.length === 0
                    text: "Nothing is playing"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }

                Repeater {
                    model: mixer.streams

                    Strip {
                        required property var modelData
                        node: modelData
                        title: mixer.appName(modelData)
                    }
                }

                Btn {
                    label: "\uf013  Open pavucontrol"
                    onClicked: { mixer.open = false; Quickshell.execDetached(["pavucontrol"]); }
                }
            }
        }
    }
}
