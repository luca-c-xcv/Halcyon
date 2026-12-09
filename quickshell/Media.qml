import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Prev / play-pause / next and the current track of the active MPRIS player.
Row {
    id: root
    spacing: 10

    readonly property var players: Mpris.players.values
    readonly property var player: {
        const playing = players.find(p => p.isPlaying);
        return playing || (players.length > 0 ? players[0] : null);
    }
    readonly property string track: player
        ? (player.trackArtist ? player.trackArtist + " – " : "") + (player.trackTitle || "") : ""

    signal expandRequested()

    visible: player !== null

    component Ctl: Text {
        signal clicked()
        font.family: Theme.font
        font.pixelSize: Theme.barFontSize
        color: Theme.text
        anchors.verticalCenter: parent.verticalCenter
        MouseArea { anchors.fill: parent; onClicked: parent.clicked() }
    }

    Image {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.player && root.player.trackArtUrl !== ""
        width: visible ? 22 : 0
        height: 22
        source: root.player ? root.player.trackArtUrl : ""
        sourceSize: Qt.size(44, 44)
        fillMode: Image.PreserveAspectCrop
    }

    Ctl { text: "\uf048"; opacity: root.player && root.player.canGoPrevious ? 1 : 0.4; onClicked: if (root.player) root.player.previous() }
    Ctl {
        text: root.player && root.player.isPlaying ? "\uf04c" : "\uf04b"
        color: Theme.accent
        onClicked: if (root.player) root.player.togglePlaying()
    }
    Ctl { text: "\uf051"; opacity: root.player && root.player.canGoNext ? 1 : 0.4; onClicked: if (root.player) root.player.next() }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 260)
        text: root.track
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.barFontSize
        color: Theme.text
        MouseArea { anchors.fill: parent; onClicked: root.expandRequested() }
    }
}
