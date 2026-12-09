import QtQuick
import Quickshell

Page {
    id: page

    property bool wifiOn: true
    property var nets: []
    property string selected: ""
    property string status: ""

    // nmcli -t escapes ':' as '\:' inside fields
    function splitTerse(line) {
        const out = [];
        let cur = "";
        for (let i = 0; i < line.length; i++) {
            const c = line[i];
            if (c === "\\" && i + 1 < line.length) { cur += line[i + 1]; i++; }
            else if (c === ":") { out.push(cur); cur = ""; }
            else cur += c;
        }
        out.push(cur);
        return out;
    }

    function refresh() {
        radio.run(["nmcli", "radio", "wifi"]);
        scan.run(["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]);
    }

    function parseNets(text) {
        const seen = {};
        const list = [];
        for (const line of text.split("\n")) {
            if (!line.trim()) continue;
            const f = splitTerse(line);
            const ssid = f[1];
            if (!ssid || seen[ssid]) continue;
            seen[ssid] = true;
            list.push({ active: f[0] === "*", ssid: ssid, signal: parseInt(f[2]) || 0, secure: (f[3] || "") !== "" });
        }
        list.sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
        nets = list;
    }

    function connect(ssid, password) {
        status = "Connecting to " + ssid + "…";
        const cmd = ["nmcli", "dev", "wifi", "connect", ssid];
        if (password) cmd.push("password", password);
        connector.run(cmd);
    }

    Component.onCompleted: refresh()
    onVisibleChanged: if (visible) refresh()

    Cmd { id: radio; onFinished: text => page.wifiOn = text.trim() === "enabled" }
    Cmd { id: scan; onFinished: text => page.parseNets(text) }
    Cmd {
        id: connector
        onFinished: text => {
            page.status = text.trim();
            page.selected = "";
            page.refresh();
        }
    }
    Cmd { id: toggler; onFinished: text => page.refresh() }

    Timer { interval: 8000; repeat: true; running: page.visible; onTriggered: page.refresh() }

    Heading { text: "Wi-Fi" }

    SettingRow {
        label: "Wi-Fi"
        Toggle {
            checked: page.wifiOn
            onToggled: v => toggler.run(["nmcli", "radio", "wifi", v ? "on" : "off"])
        }
    }

    Text {
        visible: page.status !== ""
        width: parent.width
        text: page.status
        wrapMode: Text.WordWrap
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 2
        color: Theme.muted
    }

    Repeater {
        model: page.wifiOn ? page.nets : []

        Column {
            required property var modelData
            width: parent.width
            spacing: 4

            Rectangle {
                width: parent.width
                height: 40
                radius: Theme.radiusSm
                color: ma.containsMouse ? Theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.fast } }

                Text {
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    text: (modelData.secure ? "\uf023  " : "      ") + modelData.ssid
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: modelData.active ? Theme.accent : Theme.text
                }
                Text {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: (modelData.active ? "connected  " : "") + modelData.signal + "%"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    color: Theme.muted
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (modelData.active) return;
                        page.selected = modelData.ssid;
                        if (!modelData.secure) page.connect(modelData.ssid, "");
                    }
                }
            }

            Row {
                visible: page.selected === modelData.ssid && modelData.secure
                spacing: 8
                leftPadding: 8
                Field {
                    id: pass
                    width: 260
                    password: true
                    placeholder: "Password (empty = saved connection)"
                    onAccepted: t => page.connect(modelData.ssid, t)
                }
                Btn { label: "Connect"; primary: true; onClicked: page.connect(modelData.ssid, pass.text) }
            }
        }
    }

    Row {
        topPadding: 12
        spacing: 8
        Btn { label: "Rescan"; onClicked: scan.run(["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list", "--rescan", "yes"]) }
        Btn { label: "Advanced…"; onClicked: Quickshell.execDetached(["nm-connection-editor"]) }
    }
}
