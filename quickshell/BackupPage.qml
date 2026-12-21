import QtQuick
import Quickshell

// Export / import of the Quickshell settings (qs-settings.json, optionally hyprland.conf).
Page {
    id: page
    property string status: ""
    property bool withHypr: false
    readonly property string script: Quickshell.shellPath("scripts/backup.sh")

    Cmd {
        id: exporter
        onFinished: text => page.status = text.trim() !== "" ? "Saved: " + text.trim() : "Export failed"
    }
    Cmd {
        id: importer
        onFinished: text => {
            if (text.trim().startsWith("restored")) { page.status = "Imported - applying…"; Conf.reloadFromDisk(); }
            else page.status = "Import failed (check the file path)";
        }
    }

    Heading { text: "Backup" }

    SettingRow {
        label: "Export settings"
        hint: "Creates a .tar.gz with qs-settings.json and your hyprland.conf in the folder below"
        Btn { label: "Export"; primary: true; onClicked: exporter.run([page.script, "export", folder.text.trim() || Quickshell.env("HOME")]) }
    }
    SettingRow {
        label: "Export folder"
        Field { id: folder; width: 300; placeholder: "~ (home folder)" }
    }

    Heading { text: "Restore" }

    SettingRow {
        label: "Backup file"
        hint: "Full path of a halcyon-backup-*.tar.gz"
        Field { id: file; width: 300; placeholder: "/path/to/backup.tar.gz" }
    }
    SettingRow {
        label: "Also restore hyprland.conf"
        hint: "Off = keep this machine's hyprland.conf; settings still regenerate your Hyprland overrides. Only import backups you trust. The old files are kept as .bak"
        Toggle { checked: page.withHypr; onToggled: v => page.withHypr = v }
    }
    SettingRow {
        label: "Import"
        Btn {
            label: "Import"
            onClicked: {
                const cmd = [page.script, "import", file.text.trim()];
                if (page.withHypr) cmd.push("--hypr");
                importer.run(cmd);
            }
        }
    }

    Text {
        visible: page.status !== ""
        topPadding: 8
        width: parent.width
        wrapMode: Text.Wrap
        text: page.status
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        color: Theme.accent
    }
}
