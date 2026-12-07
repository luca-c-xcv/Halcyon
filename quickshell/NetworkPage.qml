import QtQuick
import Quickshell
import Quickshell.Io

Page {
    id: page

    property bool wifiOn: true
    property var nets: []
    property var profiles: []
    property bool profilesLoaded: false
    property string selected: ""
    property string status: ""
    property string lastSsid: ""
    property string pendingPassword: ""
    property bool sendPassword: false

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
        if (!profilesReader.running) profilesReader.running = true;
    }

    function profileFor(ssid) {
        return profiles.find(p => p.ssid === ssid) || null;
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
        if (!profilesLoaded) {
            status = "Loading saved Wi-Fi connections…";
            return;
        }
        status = "Connecting to " + ssid + "…";
        lastSsid = ssid;
        const profile = profileFor(ssid);
        const hasPassword = password !== undefined;
        if (hasPassword) {
            connector.command = profile
                ? ["nmcli", "--ask", "connection", "up", "uuid", profile.uuid]
                : ["nmcli", "--ask", "device", "wifi", "connect", ssid];
            pendingPassword = password;
        } else {
            connector.command = profile
                ? ["nmcli", "connection", "up", "uuid", profile.uuid]
                : ["nmcli", "device", "wifi", "connect", ssid];
        }
        sendPassword = hasPassword;
        connector.stdinEnabled = hasPassword;
        connector.running = true;
    }

    Component.onCompleted: refresh()
    onVisibleChanged: if (visible) refresh()

    Cmd { id: radio; onFinished: text => page.wifiOn = text.trim() === "enabled" }
    Cmd { id: scan; onFinished: text => page.parseNets(text) }
    Process {
        id: profilesReader
        command: ["bash", Quickshell.shellPath("scripts/network-profiles.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                page.profiles = this.text.split("\n").filter(l => l !== "").map(l => l.split("\t"))
                .filter(f => (f[1] || "") !== "").map(f => ({ uuid: f[0], ssid: f[1] }));
            }
        }
        stderr: StdioCollector { id: profilesErr }
        onExited: code => {
            page.profilesLoaded = true;
            if (code !== 0)
                page.status = "Unable to read saved Wi-Fi connections: " + profilesErr.text.trim().split("\n")[0];
        }
    }
    Process {
        id: connector
        stdout: StdioCollector { id: connectorOut }
        stderr: StdioCollector { id: connectorErr }
        onStarted: {
            if (page.sendPassword) {
                write(page.pendingPassword + "\n");
                page.pendingPassword = "";
                page.sendPassword = false;
                stdinEnabled = false;
            }
        }
        onExited: code => {
            const error = connectorErr.text.trim();
            page.status = code === 0 ? "Connected" : "Failed: " + (error.split("\n")[0] || connectorOut.text.trim());
            page.selected = code !== 0 && /password|secrets/i.test(error) ? page.lastSsid : "";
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
                        if (!modelData.secure || page.profileFor(modelData.ssid)) page.connect(modelData.ssid);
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
                    placeholder: "Network password"
                    onAccepted: t => { page.connect(modelData.ssid, t); pass.text = ""; }
                }
                Btn { label: "Connect"; primary: true; onClicked: { page.connect(modelData.ssid, pass.text); pass.text = ""; } }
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
