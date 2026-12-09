import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Text {
    signal clicked()

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property real vol: audio ? audio.volume : 0
    readonly property bool muted: audio ? audio.muted : true
    readonly property string tip: (muted ? "Muted" : "Volume " + Math.round(vol * 100) + "%") + "\nScroll to adjust, right-click: mute"

    // Required to make the sink's audio properties valid
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    readonly property bool detail: !Theme.compact || hh.hovered
    HoverHandler { id: hh }

    text: muted ? "\uf026" + (detail ? "  muted" : "")
        : (vol < 0.34 ? "\uf026" : vol < 0.67 ? "\uf027" : "\uf028") + (detail ? "  " + Math.round(vol * 100) + "%" : "")
    font.family: Theme.font
    font.pixelSize: Theme.barFontSize
    color: muted ? Theme.muted : Theme.text

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (audio) audio.muted = !audio.muted;
            } else if (mouse.button === Qt.MiddleButton) {
                Quickshell.execDetached(["pavucontrol"]);
            } else {
                parent.clicked();
            }
        }
        onWheel: wheel => {
            if (!audio) return;
            const step = wheel.angleDelta.y > 0 ? 0.02 : -0.02;
            audio.volume = Math.max(0, Math.min(1, audio.volume + step));
        }
    }
}
