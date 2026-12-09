import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Wi-Fi list opened from the bar (nmcli): connect to known or new networks, toggle the radio.
PanelWindow {
    id: popup
    property bool open: false
    property var networks: []      // { inUse, ssid, signal, secure }
    property var profiles: []      // saved wireless profiles, mapped by SSID
    property bool profilesLoaded: false
    property bool radio: true
    property string lastSsid: ""
    property string asking: ""     // SSID waiting for a password
    property string status: ""
    property string pendingPassword: ""
    property bool sendPassword: false

    // nmcli -t escapes ":" inside values as "\:"
    function splitFields(line) {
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
        if (!lister.running) lister.running = true;
        if (!profilesProc.running) profilesProc.running = true;
        if (!radioProc.running) radioProc.running = true;
    }

    function profileFor(ssid) {
        return profiles.find(p => p.ssid === ssid) || null;
    }

    function rescan() {
        status = "Scanning…";
        scan.running = true;
    }

    function connectTo(net, password) {
        status = "Connecting to " + net.ssid + "…";
        lastSsid = net.ssid;
        const profile = profileFor(net.ssid);
        const hasPassword = password !== undefined;
        if (hasPassword) {
            connector.command = profile
                ? ["nmcli", "--ask", "connection", "up", "uuid", profile.uuid]
                : ["nmcli", "--ask", "device", "wifi", "connect", net.ssid];
            pendingPassword = password;
        } else {
            connector.command = profile
                ? ["nmcli", "connection", "up", "uuid", profile.uuid]
                : ["nmcli", "device", "wifi", "connect", net.ssid];
        }
        sendPassword = hasPassword;
        connector.stdinEnabled = hasPassword;
        connector.running = true;
    }

    function pick(net) {
        if (net.inUse) return;
        if (!profilesLoaded) {
            status = "Loading saved Wi-Fi connections…";
            return;
        }
        if (net.secure && !profileFor(net.ssid)) asking = net.ssid;
        else connectTo(net);
    }

    onOpenChanged: if (open) { asking = ""; status = ""; refresh(); }

    Timer { interval: 6000; running: popup.open; repeat: true; onTriggered: popup.refresh() }

    Process {
        id: lister
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {};
                const out = [];
                for (const line of this.text.split("\n")) {
                    if (line === "") continue;
                    const f = popup.splitFields(line);
                    const ssid = f[1];
                    if (!ssid || seen[ssid]) continue;
                    seen[ssid] = true;
                    out.push({ inUse: f[0] === "*", ssid: ssid, signal: parseInt(f[2]) || 0, secure: (f[3] || "") !== "" });
                }
                out.sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal));
                popup.networks = out;
            }
        }
    }

    Process {
        id: profilesProc
        command: ["bash", Quickshell.shellPath("scripts/network-profiles.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                popup.profiles = this.text.split("\n").filter(l => l !== "").map(l => l.split("\t"))
                    .filter(f => (f[1] || "") !== "").map(f => ({ uuid: f[0], ssid: f[1] }));
            }
        }
        stderr: StdioCollector { id: profilesErr }
        onExited: code => {
            popup.profilesLoaded = true;
            if (code !== 0)
                popup.status = "Unable to read saved Wi-Fi connections: " + profilesErr.text.trim().split("\n")[0];
        }
    }

    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector { onStreamFinished: popup.radio = this.text.trim() === "enabled" }
    }

    Process {
        id: radioSet
        onExited: popup.refresh()
    }

    Process {
        id: scan
        command: ["nmcli", "dev", "wifi", "rescan"]
        onExited: { popup.status = ""; popup.refresh(); }
    }

    Process {
        id: connector
        stdout: StdioCollector {}
        stderr: StdioCollector { id: err }
        stdinEnabled: false
        onStarted: {
            if (popup.sendPassword) {
                write(popup.pendingPassword + "\n");
                popup.pendingPassword = "";
                popup.sendPassword = false;
                stdinEnabled = false;
            }
        }
        onExited: code => {
            const msg = err.text.trim().split("\n")[0];
            popup.status = code === 0 ? "Connected" : "Failed: " + msg;
            // A saved profile without a usable password: ask for one instead of just failing
            popup.asking = code !== 0 && /password|secrets/i.test(err.text) ? popup.lastSsid : "";
            popup.refresh();
        }
    }

    property real shown: (open) ? 1 : 0
    Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
    visible: (open) || shown > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
    implicitWidth: (popup.screen ? Math.min(380, popup.screen.width - 2 * Theme.edge) : 380) + 2 * Theme.shadowPad
    implicitHeight: (Math.min(560, content.implicitHeight + 32)) + 2 * Theme.shadowPad
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-wifi"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.open
        onCleared: popup.open = false
    }

    Card {
        anchors { fill: parent; margins: Theme.shadowPad }
        shown: popup.shown
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: popup.open = false

        Flickable {
            anchors { fill: parent; margins: 16 }
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: content
                width: parent.width
                spacing: 8

                Row {
                    width: parent.width
                    spacing: 10
                    Text {
                        width: parent.width - radioToggle.width - rescanBtn.width - 20
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Wi-Fi"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 2
                        font.bold: true
                        color: Theme.text
                    }
                    Btn { id: rescanBtn; label: "\uf021"; onClicked: popup.rescan() }
                    Toggle {
                        id: radioToggle
                        anchors.verticalCenter: parent.verticalCenter
                        checked: popup.radio
                        onToggled: v => {
                            radioSet.command = ["nmcli", "radio", "wifi", v ? "on" : "off"];
                            radioSet.running = true;
                        }
                    }
                }

                Text {
                    visible: popup.status !== ""
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: popup.status
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    color: Theme.muted
                }

                Text {
                    visible: popup.networks.length === 0
                    text: popup.radio ? "No networks found" : "Wi-Fi is off"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.muted
                }

                Repeater {
                    model: popup.radio ? popup.networks : []

                    Column {
                        id: net
                        required property var modelData
                        width: content.width
                        spacing: 6

                        Rectangle {
                            width: parent.width
                            height: 36
                            radius: Theme.radiusSm
                            color: net.modelData.inUse ? Theme.accentSoft
                                 : (ma.containsMouse ? Theme.hover : "transparent")
                            Behavior on color { ColorAnimation { duration: Theme.fast } }

                            Text {
                                anchors { left: parent.left; leftMargin: 10; right: info.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                text: net.modelData.ssid
                                elide: Text.ElideRight
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                color: net.modelData.inUse ? Theme.accent : Theme.text
                            }
                            Text {
                                id: info
                                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                text: (net.modelData.secure ? "\uf023  " : "") + net.modelData.signal + "%"
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                color: Theme.muted
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: popup.pick(net.modelData)
                            }
                        }

                        Row {
                            visible: popup.asking === net.modelData.ssid
                            width: parent.width
                            spacing: 8
                            Field {
                                id: pw
                                width: parent.width - go.width - 8
                                password: true
                                placeholder: "Password"
                                onAccepted: t => { popup.connectTo(net.modelData, t); pw.text = ""; }
                            }
                            Btn { id: go; label: "Connect"; primary: true; onClicked: { popup.connectTo(net.modelData, pw.text); pw.text = ""; } }
                        }
                    }
                }

                Row {
                    topPadding: 6
                    spacing: 8
                    Btn {
                        label: "\uf013  Advanced…"
                        onClicked: { popup.open = false; Quickshell.execDetached(["nm-connection-editor"]); }
                    }
                }
            }
        }
    }
}
