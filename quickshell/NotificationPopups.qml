import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Top-right toasts. Timeouts: low 5s, normal 10s, critical sticky. DND / quiet hours hide non-critical (unless the app is "priority"); "quiet" apps never pop up.
PanelWindow {
    id: popups
    required property var hub

    // Toasts beyond this many collapse into a "+N more" chip
    readonly property int maxToasts: 4
    property int overflow: 0

    function recount() {
        let shown = 0, over = 0;
        for (let i = 0; i < rep.count; i++) {
            const it = rep.itemAt(i);
            if (!it) continue;
            if (it.eligible) {
                if (shown < maxToasts) { it.allowed = true; shown++; }
                else { it.allowed = false; over++; }
            }
        }
        overflow = over;

        // Summed by hand: a Column skips items of a hidden window, so its
        // implicitHeight would stay 0 and the window would never map.
        let h = 0, n = 0;
        for (let i = 0; i < rep.count; i++) {
            const it = rep.itemAt(i);
            if (it && it.shown) { h += it.height; n++; }
        }
        if (over > 0) { h += 26; n++; }
        stackHeight = n > 0 ? h + (n - 1) * col.spacing : 0;
    }

    property int stackHeight: 0

    visible: stackHeight > 0
    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
    margins { top: Theme.popupTop; bottom: Theme.popupTop; right: Theme.edge }
    implicitWidth: 400
    implicitHeight: stackHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-popups"

    Column {
        id: col
        width: parent.width
        spacing: 8

        Repeater {
            id: rep
            onCountChanged: popups.recount()
            model: ScriptModel { values: popups.hub.list }

            Item {
                id: slot
                required property var modelData
                property bool toast: true
                readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
                readonly property int timeout: critical ? 0
                    : modelData.expireTimeout > 0 ? modelData.expireTimeout
                    : modelData.urgency === NotificationUrgency.Low ? 5000 : 10000

                property bool allowed: true
                readonly property bool eligible: toast && !popups.hub.centerOpen
                    && popups.hub.ruleOf(modelData.appName) !== "quiet"
                    && (!popups.hub.quiet || critical || popups.hub.ruleOf(modelData.appName) === "priority")
                onEligibleChanged: popups.recount()
                // Not `visible`: that is false while the window is hidden,
                // which would keep the window from ever showing.
                readonly property bool shown: eligible && allowed
                visible: shown
                width: col.width
                height: shown ? card.implicitHeight : 0
                onHeightChanged: popups.recount()
                onShownChanged: popups.recount()

                Timer {
                    interval: slot.timeout
                    running: slot.timeout > 0 && slot.toast
                    onTriggered: slot.toast = false
                }

                NotificationCard {
                    id: card
                    n: slot.modelData
                    hub: popups.hub
                    width: parent.width
                    slideIn: true
                }
            }
        }

        Rectangle {
            visible: popups.overflow > 0
            width: more.implicitWidth + 24
            height: 26
            radius: 13
            anchors.right: parent.right
            color: Theme.surface
            border.color: Theme.border
            Text {
                id: more
                anchors.centerIn: parent
                text: "+" + popups.overflow + " more"
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                color: Theme.accent
            }
            MouseArea { anchors.fill: parent; onClicked: popups.hub.centerOpen = true }
        }
    }
}
