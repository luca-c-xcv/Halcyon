import QtQuick
import Quickshell

// Grid of wallpapers found in Pictures/Wallpapers and the Hyprland wallpaper directory.
Item {
    id: root
    signal picked(string path)

    property string current: ""
    property var files: []

    function refresh() {
        const home = Quickshell.env("HOME");
        finder.run(["sh", "-c",
            'p=$(xdg-user-dir PICTURES 2>/dev/null); '
            + 'find "$1/Pictures/Wallpapers" "$1/pictures/Wallpapers" "$p/Wallpapers" "$2/wallpapers" -maxdepth 3 -type f '
            + '\\( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" -o -iname "*.bmp" -o -iname "*.avif" \\) 2>/dev/null | sort -u',
            "sh", home, Conf.dir]);
        currentReader.run([Quickshell.shellPath("scripts/wallpaper.sh"), "current"]);
    }

    function choose(path) {
        current = path;
        Quickshell.execDetached([Quickshell.shellPath("scripts/wallpaper.sh"), "set", path]);
        if (Conf.ui.autoAccent === true) Conf.accentFrom(path);
        picked(path);
    }

    Component.onCompleted: refresh()
    onVisibleChanged: if (visible) refresh()

    Cmd { id: finder; onFinished: text => root.files = text.split("\n").filter(f => f !== "") }
    Cmd { id: currentReader; onFinished: text => root.current = text.trim() }

    GridView {
        id: grid
        anchors.fill: parent
        cellWidth: 190
        cellHeight: 120
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.files

        delegate: Item {
            required property string modelData
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors { fill: parent; margins: 4 }
                radius: Theme.radiusSm
                color: Theme.hover
                border.width: 2
                border.color: modelData === root.current ? Theme.accent : "transparent"
                clip: true

                Image {
                    anchors { fill: parent; margins: 2 }
                    source: "file://" + modelData
                    sourceSize.width: 380
                    sourceSize.height: 240
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.choose(modelData)
                }
            }
        }

        Text {
            visible: root.files.length === 0
            anchors.centerIn: parent
            text: "No images found.\nPut some in ~/Pictures/Wallpapers"
            horizontalAlignment: Text.AlignHCenter
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            color: Theme.muted
        }
    }
}
