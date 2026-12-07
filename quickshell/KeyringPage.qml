import QtQuick
import Quickshell

// Secret Service (keyring) status and basic control; works with any provider (gnome-keyring, KWallet, KeePassXC...).
Page {
    id: page
    property string state: "stopped"
    property string lockState: "-"
    property string count: "0"
    property var items: []
    readonly property string script: Quickshell.shellPath("scripts/keyring.sh")

    function refresh() {
        statusCmd.run([script, "status"]);
        listCmd.run([script, "list"]);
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
