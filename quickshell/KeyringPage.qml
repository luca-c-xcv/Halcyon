import QtQuick
import Quickshell

// Secret Service (keyring) status and basic control; works with any provider (gnome-keyring, KWallet, KeePassXC...).
Page {
    id: page
    property string state: "stopped"
    property string lockState: "-"
    property string count: "0"
    property var items: []
    // Providers offered in the dropdown: id/label pairs, installed ones only (plus the saved one if missing).
    property var providers: []
    readonly property string script: Quickshell.shellPath("scripts/keyring.sh")
    readonly property string startScript: Quickshell.shellPath("scripts/secret-service.sh")
    readonly property var choices: {
        const out = [{ id: "auto", label: "Automatic (first installed)" }];
        for (const p of providers) out.push(p);
        out.push({ id: "none", label: "None (start nothing)" });
        const saved = Conf.secrets.provider;
        if (!out.some(c => c.id === saved)) out.push({ id: saved, label: saved + " (not installed)" });
        return out;
    }

    function refresh() {
        statusCmd.run([script, "status"]);
        listCmd.run([script, "list"]);
        providerCmd.run([startScript, "list"]);
    }

    Cmd {
        id: statusCmd
        onFinished: text => {
            const p = text.trim().split("\t");
            page.state = p[0] || "stopped";
            page.lockState = p[1] || "-";
            page.count = p[2] || "0";
        }
    }
    Cmd { id: listCmd; onFinished: text => page.items = text.split("\n").filter(l => l.trim() !== "") }
    Cmd {
        id: providerCmd
        onFinished: text => page.providers = text.split("\n").filter(l => l.trim() !== "")
            .map(l => { const f = l.split("\t"); return { id: f[0], label: f[1] || f[0] }; })
    }
    Cmd { id: actionCmd; onFinished: page.refresh() }

    onVisibleChanged: if (visible) refresh()

    Heading { text: "Keyring" }

    SettingRow {
        label: "Secret Service"
        hint: page.state === "running"
            ? "Running, " + page.lockState + " - " + page.count + " saved secrets (Wi-Fi passwords, browsers, apps)"
            : "Not running: start a provider such as gnome-keyring-daemon --start --components=secrets"
        Btn { label: "Refresh"; onClicked: page.refresh() }
    }
    SettingRow {
        label: "Default provider"
        hint: "Started at login and used by apps and the XDG portal. Takes effect at your next login; "
            + "secrets already saved in another provider are not moved."
        Dropdown {
            width: 260
            model: page.choices.map(c => c.label)
            currentIndex: Math.max(0, page.choices.findIndex(c => c.id === Conf.secrets.provider))
            onActivated: i => Conf.setSection("secrets", "provider", page.choices[i].id)
        }
    }
    SettingRow {
        visible: page.state === "running"
        label: page.lockState === "locked" ? "Unlock" : "Lock"
        hint: "Unlocking asks for the keyring password"
        Btn {
            label: page.lockState === "locked" ? "Unlock" : "Lock"
            primary: page.lockState === "locked"
            onClicked: actionCmd.run([page.script, page.lockState === "locked" ? "unlock" : "lock"])
        }
    }
    SettingRow {
        label: "Manage passwords and keys"
        hint: "Opens Seahorse (Passwords and Keys) to add, edit or delete entries"
        Btn { label: "Open Seahorse"; onClicked: Quickshell.execDetached(["seahorse"]) }
    }

    Heading { text: "Saved items"; visible: page.items.length > 0 }
    Repeater {
        model: page.items
        Text {
            required property string modelData
            width: page.width - 16
            text: modelData
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 1
            color: Theme.muted
        }
    }
}
