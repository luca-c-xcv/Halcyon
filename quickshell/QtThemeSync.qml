import QtQuick
import Quickshell

// Keeps the optional qt6ct color scheme (install.sh --qt-theme) in line with the accent and the
// light/dark mode, including the automatic switch at 07:00 and 19:00. scripts/qt-accent.py does
// nothing unless that installer step was run.
Scope {
    id: root

    function sync() {
        Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/qt-accent.py"),
            "--mode", Theme.light ? "light" : "dark", Theme.accent.toString()]);
    }

    // Waits for the accent and the mode to settle, e.g. when the wallpaper slideshow changes both
    Timer {
        id: settle
        interval: 400
        onTriggered: root.sync()
    }

    Connections {
        target: Theme
        function onLightChanged() { settle.restart(); }
        function onAccentChanged() { settle.restart(); }
    }

    Component.onCompleted: settle.restart()
}
