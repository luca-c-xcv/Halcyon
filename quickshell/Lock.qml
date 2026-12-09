import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

// Session lock screen. Triggered by `qs ipc call lock lock`, which hypridle's lock_cmd calls
// (so `loginctl lock-session` and idle locking both end up here).
Scope {
    id: root
    property bool locked: false
    property bool failed: false
    property bool checking: false
    property string authError: ""
    property string pending: ""
    property string wallpaper: ""

    function lock() {
        if (locked) return;
        failed = false;
        authError = "";
        wallCmd.run([Quickshell.shellPath("scripts/wallpaper.sh"), "current"]);
        locked = true;
    }

    function submit(password) {
        if (pam.active || password === "") return;
        pending = password;
        checking = true;
        failed = false;
        authError = "";
        if (!pam.start()) {
            pending = "";
            checking = false;
            failed = true;
            authError = "Authentication unavailable";
            console.error("Could not start PAM authentication.");
        }
    }

    Cmd { id: wallCmd; onFinished: text => root.wallpaper = text.trim() }

    PamContext {
        id: pam
        configDirectory: Quickshell.shellPath("pam")
        config: "password.conf"

        onPamMessage: {
            if (this.responseRequired) this.respond(root.pending);
        }

        onCompleted: result => {
            root.pending = "";
            root.checking = false;
            if (result === PamResult.Success) root.locked = false;
            else {
                root.failed = true;
                root.authError = result === PamResult.Failed ? "Wrong password" : "Authentication unavailable";
                if (result !== PamResult.Failed)
                    console.error("PAM authentication failed: " + PamResult.toString(result));
            }
        }
    }

    readonly property bool seconds: Conf.ui.lockSeconds === true
    readonly property bool h24: Conf.ui.lock24h !== false
    readonly property int clockSize: Conf.ui.lockClock === "small" ? 48 : Conf.ui.lockClock === "medium" ? 72 : 96
    SystemClock { id: clock; precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes }

    WlSessionLock {
        locked: root.locked

        WlSessionLockSurface {
            id: surface
            // Fully opaque so nothing can show through before the wallpaper loads; still follows
            // the current theme/accent instead of a hardcoded colour.
            color: Qt.rgba(Theme.cardBg.r, Theme.cardBg.g, Theme.cardBg.b, 1)

            Image {
                anchors.fill: parent
                source: root.wallpaper !== "" ? "file://" + root.wallpaper : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 1920
                layer.enabled: true
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blur: 1.0
                    blurMax: 64
                    brightness: -0.1
                }
            }

            Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.35) }

            Column {
                anchors.centerIn: parent
                spacing: 16

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(clock.date, (root.h24 ? "HH:mm" : "h:mm") + (root.seconds ? ":ss" : "") + (root.h24 ? "" : " AP"))
                    font.family: Theme.font
                    font.pixelSize: root.clockSize
                    font.bold: true
                    color: Theme.text
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: Conf.ui.lockDate !== false
                    text: Qt.formatDate(clock.date, "dddd, d MMMM")
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 5
                    color: Theme.muted
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(320, surface.width - 2 * Theme.xl)
                    height: 46
                    radius: height / 2
                    color: Qt.rgba(1, 1, 1, 0.1)
                    border.width: 2
                    border.color: root.failed ? Theme.critical : (input.activeFocus ? Theme.accent : "transparent")

                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                        verticalAlignment: TextInput.AlignVCenter
                        horizontalAlignment: TextInput.AlignHCenter
                        echoMode: TextInput.Password
                        enabled: !root.checking
                        focus: true
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 3
                        color: Theme.text
                        onAccepted: { root.submit(text); text = ""; }
                        Component.onCompleted: forceActiveFocus()
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: input.text === ""
                        text: root.checking ? "Checking…" : "Password"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                        color: Theme.muted
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.failed ? root.authError : " "
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.critical
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: Weather.ok
                    topPadding: 24
                    text: Weather.icon + "  " + Weather.temp + Weather.unit + "  " + Weather.desc
                        + (Weather.place ? "  ·  " + Weather.place : "")
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 3
                    color: Theme.text
                }

                MediaCard {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(360, surface.width - 2 * Theme.xl)
                    visible: Conf.ui.lockMedia !== false && player !== null
                }
            }
        }
    }
}
