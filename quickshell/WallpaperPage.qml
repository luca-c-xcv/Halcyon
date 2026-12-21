import QtQuick
import Quickshell

Page {
    id: page

    readonly property var swatches: ["#8ab4f8", "#81c995", "#f28b82", "#fdd663", "#c58af9", "#78d9ec", "#ff8bcb", "#ffffff"]

    onVisibleChanged: if (visible) grid.refresh()

    Heading { text: "Wallpaper" }

    WallpaperGrid {
        id: grid
        width: parent.width
        height: 330
    }

    Heading { text: "Slideshow" }

    SettingRow {
        label: "Change wallpaper automatically"
        hint: "Rotates through the images in your Pictures/Wallpapers folder"
        Toggle { checked: Conf.slideshow.enabled === true; onToggled: v => Conf.setSection("slideshow", "enabled", v) }
    }
    SettingRow {
        label: "Interval"
        Slider {
            width: 300
            from: 1; to: 240; stepSize: 1
            showValue: true
            suffix: " min"
            value: Conf.slideshow.minutes
            onCommitted: v => Conf.setSection("slideshow", "minutes", Math.round(v))
        }
    }
    SettingRow {
        label: "Random order"
        Toggle { checked: Conf.slideshow.shuffle !== false; onToggled: v => Conf.setSection("slideshow", "shuffle", v) }
    }
    SettingRow {
        label: "Next wallpaper now"
        Btn { label: "\uf051  Next"; onClicked: Slideshow.next() }
    }

    Heading { text: "Accent colour" }

    Text {
        width: parent.width
        text: "Used by Quickshell and for the active window border."
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }

    Row {
        topPadding: 8
        spacing: 10

        Repeater {
            model: page.swatches

            Rectangle {
                required property string modelData
                width: 34; height: 34; radius: 17
                color: modelData
                border.width: 3
                border.color: Qt.colorEqual(Theme.accent, modelData) ? Theme.text : "transparent"

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Conf.applyAccent(modelData)
                }
            }
        }
    }

    Row {
        topPadding: 10
        spacing: 10
        Btn {
            label: "\uf1fc  Pick from current wallpaper"
            primary: true
            onClicked: Conf.accentFrom(grid.current)
        }
    }

    SettingRow {
        label: "Follow the wallpaper"
        hint: "Pick a new accent automatically whenever the wallpaper changes"
        Toggle {
            checked: Conf.ui.autoAccent === true
            onToggled: v => { Conf.setSection("ui", "autoAccent", v); if (v) Conf.accentFrom(grid.current); }
        }
    }
}
