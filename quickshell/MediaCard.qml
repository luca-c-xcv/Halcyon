import QtQuick
import Quickshell.Services.Mpris

// Album art, track, seek bar and transport controls for the active MPRIS player.
Item {
    id: root

    property int picked: -1
    readonly property var players: Mpris.players.values
    readonly property var player: {
        if (picked >= 0 && picked < players.length) return players[picked];
        const playing = players.find(p => p.isPlaying);
        return playing || (players.length > 0 ? players[0] : null);
    }
    readonly property bool seekable: player !== null && player.positionSupported && player.lengthSupported && player.length > 0

    implicitHeight: col.implicitHeight

    function fmt(s) {
        s = Math.max(0, Math.floor(s));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // Position is not pushed by MPRIS; poll it while playing.
    Timer {
        interval: 1000
        repeat: true
        running: root.visible && root.player !== null && root.player.isPlaying && root.seekable
        onTriggered: root.player.positionChanged()
    }

    component Ctl: Text {
        signal clicked()
        font.family: Theme.font
        font.pixelSize: Theme.fontSize + 4
        color: Theme.text
        MouseArea { anchors { fill: parent; margins: -6 } onClicked: parent.clicked() }
    }

    Column {
        id: col
        width: parent.width
        spacing: 10

        Text {
            visible: root.player === null
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "Nothing playing"
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            color: Theme.muted
        }

        Row {
            visible: root.player !== null
            width: parent.width
            spacing: 12

            Rectangle {
                width: 72; height: 72
                radius: Theme.radiusSm
                color: Theme.hover
                clip: true
                Image {
                    anchors.fill: parent
                    source: root.player ? root.player.trackArtUrl : ""
                    sourceSize: Qt.size(144, 144)
                    fillMode: Image.PreserveAspectCrop
                }
                Text {
                    anchors.centerIn: parent
                    visible: !root.player || root.player.trackArtUrl === ""
                    text: "\uf001"
                    font.family: Theme.font
                    font.pixelSize: 26
                    color: Theme.muted
                }
            }

            Column {
                width: parent.width - 84
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                    width: parent.width
                    text: root.player ? (root.player.trackTitle || "Unknown title") : ""
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 1
                    font.bold: true
                    color: Theme.text
                }
                Text {
                    width: parent.width
                    text: root.player ? root.player.trackArtist : ""
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }
                Text {
                    width: parent.width
                    // Click to switch between several running players
                    text: root.player ? root.player.identity + (root.players.length > 1 ? "  \uf0ec" : "") : ""
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                    color: Theme.accent
                    MouseArea {
                        anchors.fill: parent
                        enabled: root.players.length > 1
                        onClicked: root.picked = (root.players.indexOf(root.player) + 1) % root.players.length
                    }
                }
            }
        }

        Column {
            visible: root.seekable
            width: parent.width
            spacing: 4

            Rectangle {
                id: track
                width: parent.width
                height: 6
                radius: 3
                color: Theme.hover

                Rectangle {
                    width: root.seekable ? parent.width * Math.min(1, root.player.position / root.player.length) : 0
                    height: parent.height
                    radius: 3
                    color: Theme.accent
                }
                MouseArea {
                    anchors { fill: parent; topMargin: -6; bottomMargin: -6 }
                    enabled: root.player !== null && root.player.canSeek
                    onClicked: m => root.player.position = Math.max(0, Math.min(1, m.x / track.width)) * root.player.length
                }
            }
            Item {
                width: parent.width
                height: pos.implicitHeight
                Text {
                    id: pos
                    text: root.seekable ? root.fmt(root.player.position) : ""
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 3
                    color: Theme.muted
                }
                Text {
                    anchors.right: parent.right
                    text: root.seekable ? root.fmt(root.player.length) : ""
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 3
                    color: Theme.muted
                }
            }
        }

        Row {
            visible: root.player !== null
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 28

            Ctl {
                text: "\uf074"
                visible: root.player && root.player.shuffleSupported
                color: root.player && root.player.shuffle ? Theme.accent : Theme.muted
                onClicked: root.player.shuffle = !root.player.shuffle
            }
            Ctl { text: "\uf048"; opacity: root.player && root.player.canGoPrevious ? 1 : 0.4; onClicked: root.player.previous() }
            Ctl {
                text: root.player && root.player.isPlaying ? "\uf04c" : "\uf04b"
                color: Theme.accent
                onClicked: root.player.togglePlaying()
            }
            Ctl { text: "\uf051"; opacity: root.player && root.player.canGoNext ? 1 : 0.4; onClicked: root.player.next() }
        }
    }
}
