import QtQuick
import Quickshell

// CUPS printers and print queue (lpstat / lpoptions / cancel).
Page {
    id: page

    property var printers: []
    property string defaultPrinter: ""
    property var jobs: []

    function refresh() {
        printerList.run(["lpstat", "-p", "-d"]);
        jobList.run(["lpstat", "-o"]);
    }

    onVisibleChanged: if (visible) refresh()

    Cmd {
        id: printerList
        onFinished: text => {
            const list = [];
            let def = "";
            for (const line of text.split("\n")) {
                let m = line.match(/^printer (\S+) (.*)$/);
                if (m) {
                    list.push({ name: m[1], disabled: m[2].indexOf("disabled") >= 0, status: m[2].split(".")[0] });
                    continue;
                }
                m = line.match(/destination: (\S+)/);
                if (m) def = m[1];
            }
            page.printers = list;
            page.defaultPrinter = def;
        }
    }

    Cmd {
        id: jobList
        onFinished: text => page.jobs = text.split("\n").filter(l => l.trim() !== "").map(l => {
            const p = l.trim().split(/\s+/);
            return { id: p[0], user: p[1], size: p[2] };
        })
    }

    Timer {
        interval: 5000
        running: page.visible
        repeat: true
        onTriggered: page.refresh()
    }

    Heading { text: "Printers" }

    Text {
        visible: page.printers.length === 0
        width: parent.width
        wrapMode: Text.WordWrap
        text: "No printers found. Make sure CUPS is installed and running:\n"
            + "sudo apt install cups system-config-printer && sudo systemctl enable --now cups"
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.muted
    }

    Repeater {
        model: page.printers

        SettingRow {
            required property var modelData
            label: modelData.name + (modelData.name === page.defaultPrinter ? "  (default)" : "")
            hint: modelData.status
            Row {
                spacing: 8
                Btn {
                    visible: modelData.name !== page.defaultPrinter
                    label: "Make default"
                    onClicked: {
                        Quickshell.execDetached(["lpoptions", "-d", modelData.name]);
                        page.defaultPrinter = modelData.name;
                    }
                }
                Btn {
                    label: "Test page"
                    onClicked: Quickshell.execDetached(["sh", "-c",
                        'f=/usr/share/cups/data/testprint; [ -f "$f" ] && lp -d "$1" "$f"', "sh", modelData.name])
                }
            }
        }
    }

    Row {
        topPadding: 8
        spacing: 8
        Btn { label: "Refresh"; onClicked: page.refresh() }
        Btn {
            label: "Add / manage printers"
            primary: true
            onClicked: Quickshell.execDetached(["sh", "-c",
                "command -v system-config-printer >/dev/null && exec system-config-printer; exec xdg-open http://localhost:631/admin"])
        }
    }

    Heading { text: "Print queue" }

    Text {
        visible: page.jobs.length === 0
        text: "No pending jobs"
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.muted
    }

    Repeater {
        model: page.jobs

        SettingRow {
            required property var modelData
            label: modelData.id
            hint: modelData.user + " · " + modelData.size + " bytes"
            Btn {
                label: "Cancel"
                danger: true
                onClicked: {
                    Quickshell.execDetached(["cancel", modelData.id]);
                    page.jobs = page.jobs.filter(j => j.id !== modelData.id);
                }
            }
        }
    }
}
