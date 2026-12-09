import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire

// Small on-screen display for volume / mute / brightness changes.
PanelWindow {
    id: osd

    property string icon: ""
    property real level: 0
    property bool shown: false
    property bool armed: false   // ignore the initial values reported at startup

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null

    function show(ic, lv) {
        if (!armed) return;
        icon = ic;
        level = Math.max(0, Math.min(1, lv));
        shown = true;
        hideTimer.restart();
    }

    function volumeIcon() {
        return !audio || audio.muted ? "\uf6a9" : audio.volume < 0.34 ? "\uf026" : audio.volume < 0.67 ? "\uf027" : "\uf028";
    }

    visible: shown
    anchors { bottom: true }
    margins { bottom: 90 }
    implicitWidth: 300
    implicitHeight: 56
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}   // never intercept clicks
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-osd"

    PwObjectTracker { objects: [osd.sink] }

    Timer { interval: 2500; running: true; onTriggered: osd.armed = true }
    Timer { id: hideTimer; interval: 1500; onTriggered: osd.shown = false }

    Connections {
        target: osd.audio
        function onVolumeChanged() { osd.show(osd.volumeIcon(), osd.audio.volume); }
        function onMutedChanged() { osd.show(osd.volumeIcon(), osd.audio.muted ? 0 : osd.audio.volume); }
    }

    Connections {
        target: Brightness
        function onChanged() { osd.show("\uf185", Brightness.percent / 100); }
    }

    Connections {
        target: Brightness
        function onKbdChanged() { osd.show("\uf11c", Brightness.kbdPercent / 100); }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusLg
        color: Theme.surface
        border.color: Theme.border

        Row {
            anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
            spacing: 14

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                text: osd.icon
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 6
                color: Theme.text
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24 - 50 - 28
                height: 6
                radius: 3
                color: Theme.hover
                Rectangle {
                    width: parent.width * osd.level
                    height: parent.height
                    radius: 3
                    color: Theme.accent
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 50
                horizontalAlignment: Text.AlignRight
                text: Math.round(osd.level * 100) + "%"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                color: Theme.muted
            }
        }
    }
}
