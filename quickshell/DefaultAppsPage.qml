import QtQuick
import Quickshell
import Quickshell.Io

// Default applications (xdg-mime). Applies to xdg-open, links, and "open" actions in the launcher and panels.
Page {
    id: page

    readonly property var categories: [
        { label: "File manager", mimes: ["inode/directory"] },
        { label: "Web browser", mimes: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"] },
        { label: "Text editor", mimes: ["text/plain"] },
        { label: "Image viewer", mimes: ["image/png", "image/jpeg", "image/webp", "image/gif"] },
        { label: "Video player", mimes: ["video/mp4", "video/x-matroska", "video/webm"] },
        { label: "Music player", mimes: ["audio/mpeg", "audio/flac", "audio/ogg"] },
        { label: "PDF viewer", mimes: ["application/pdf"] },
        { label: "Email", mimes: ["x-scheme-handler/mailto"] },
        { label: "Archive manager", mimes: ["application/zip", "application/x-tar"] }
    ]

    Heading { text: "Default applications" }

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: "Used when a file or link is opened (xdg-open). The SUPER+N key still starts the program set as "
            + "$fileManager in hyprland.conf."
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }

    Repeater {
        model: page.categories

        SettingRow {
            id: row
            required property var modelData
            property var apps: []        // [{ id, name }]
            property string current: ""
            readonly property int index: apps.findIndex(a => a.id === current)

            label: modelData.label
            hint: apps.length === 0 ? "No application found for this type" : ""

            Process {
                id: lister
                command: [Quickshell.shellPath("scripts/mimeapps.sh"), "candidates", row.modelData.mimes[0]]
                running: true
                stdout: StdioCollector {
                    onStreamFinished: {
                        row.apps = this.text.split("\n").filter(l => l !== "").map(l => {
                            const p = l.split("\t");
                            return { id: p[0], name: p[1] || p[0] };
                        });
                        query.running = true;
                    }
                }
            }

            Process {
                id: query
                command: [Quickshell.shellPath("scripts/mimeapps.sh"), "query", row.modelData.mimes[0]]
                stdout: StdioCollector { onStreamFinished: row.current = this.text.trim() }
            }

            Dropdown {
                width: 260
                visible: row.apps.length > 0
                model: row.apps.map(a => a.name)
                currentIndex: row.index
                onActivated: i => {
                    row.current = row.apps[i].id;
                    Quickshell.execDetached([Quickshell.shellPath("scripts/mimeapps.sh"), "set", row.apps[i].id]
                        .concat(row.modelData.mimes));
                }
            }
        }
    }
}
