import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Page {
    id: page

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && !n.isSink)

    PwObjectTracker { objects: page.sinks.concat(page.sources) }

    function label(n) { return n.description || n.nickname || n.name; }

    Heading { text: "Output" }

    Repeater {
        model: page.sinks

        Column {
            required property var modelData
            readonly property bool isDefault: Pipewire.defaultAudioSink === modelData
            width: parent.width
            spacing: 0

            SettingRow {
                label: page.label(modelData)
                hint: isDefault ? "Default output" : ""
                Row {
                    spacing: 8
                    Btn {
                        visible: !isDefault
                        label: "Make default"
                        onClicked: Quickshell.execDetached(["pactl", "set-default-sink", modelData.name])
                    }
                    Btn {
                        label: modelData.audio.muted ? "Unmute" : "Mute"
                        onClicked: modelData.audio.muted = !modelData.audio.muted
                    }
                }
            }
            SettingRow {
                label: "Volume"
                Slider {
                    width: 300
                    from: 0; to: 1.5; stepSize: 0.01
                    showValue: false
                    value: modelData.audio.volume
                    onMoved: v => modelData.audio.volume = v
                }
            }
        }
    }

    Heading { text: "Input" }

    Repeater {
        model: page.sources

        Column {
            required property var modelData
            readonly property bool isDefault: Pipewire.defaultAudioSource === modelData
            width: parent.width
            spacing: 0

            SettingRow {
                label: page.label(modelData)
                hint: isDefault ? "Default input" : ""
                Row {
                    spacing: 8
                    Btn {
                        visible: !isDefault
                        label: "Make default"
                        onClicked: Quickshell.execDetached(["pactl", "set-default-source", modelData.name])
                    }
                    Btn {
                        label: modelData.audio.muted ? "Unmute" : "Mute"
                        onClicked: modelData.audio.muted = !modelData.audio.muted
                    }
                }
            }
            SettingRow {
                label: "Level"
                Slider {
                    width: 300
                    from: 0; to: 1.5; stepSize: 0.01
                    value: modelData.audio.volume
                    onMoved: v => modelData.audio.volume = v
                }
            }
        }
    }

    Row {
        topPadding: 12
        Btn { label: "Open pavucontrol"; onClicked: Quickshell.execDetached(["pavucontrol"]) }
    }
}
