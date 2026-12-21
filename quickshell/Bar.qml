import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire

PanelWindow {
    id: bar

    property var hub
    // Bars on non-primary screens use the secondary layout (Settings > Bar > Layout)
    property bool secondary: false
    readonly property var order: secondary ? Conf.bar.order2 : Conf.bar.order
    readonly property var hiddenIds: secondary ? Conf.bar.hidden2 : Conf.bar.hidden
    readonly property var overflowIds: (secondary ? Conf.bar.overflow2 : Conf.bar.overflow) || []
    // Items moved into the "more" dropdown panel (Settings > Bar > Layout) that currently have something to show
    readonly property var overflowItems: order.filter(k => k !== "sep" && k !== "more"
        && overflowIds.indexOf(k) >= 0 && hiddenIds.indexOf(k) < 0 && kindOn(k))
    property bool overflowOpen: false

    signal launcherRequested()
    signal notificationsToggled()
    signal dndToggled()
    signal powerRequested()
    signal quickSettingsRequested()
    signal settingsRequested()
    signal calendarToggled()
    signal mixerToggled()
    signal usbToggled()
    signal wifiToggled()
    signal bluetoothToggled()
    signal batteryToggled()
    signal mediaToggled()
    signal dashboardToggled()
    signal appMenuRequested(var toplevel, real x)

    readonly property bool showStats: Conf.widgets.stats !== false
    readonly property bool showWeather: Conf.widgets.weather !== false && Weather.ok
    readonly property bool showMedia: Conf.widgets.media !== false

    // True while the pointer is over the bar (used by auto-hide).
    readonly property bool hovered: hover.hovered
    readonly property var adapter: Bluetooth.defaultAdapter
    // Lowest battery among connected Bluetooth devices that report one (-1 = none)
    readonly property int btBattery: {
        if (!adapter) return -1;
        const levels = adapter.devices.values.filter(d => d.connected && d.batteryAvailable)
            .map(d => Math.round(d.battery * 100));
        return levels.length > 0 ? Math.min.apply(null, levels) : -1;
    }

    anchors { top: !Theme.atBottom; bottom: Theme.atBottom; left: true; right: true }
    margins {
        top: Theme.barMargin
        bottom: Theme.barMargin
        left: Theme.docked ? 0 : Theme.barMargin + 4
        right: Theme.docked ? 0 : Theme.barMargin + 4
    }
    exclusionMode: Conf.bar.autoHide ? ExclusionMode.Ignore : ExclusionMode.Auto

    HoverHandler { id: hover }
    implicitHeight: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "qs-bar"

    // "single" and "docked": one continuous strip behind all sections
    Rectangle {
        visible: Theme.flat
        anchors.fill: parent
        radius: Theme.pillRadius
        color: Theme.pillBg
        border.color: Theme.border
        Rectangle {
            visible: Theme.docked
            height: 2
            color: Theme.accent
            opacity: 0.6
            anchors {
                left: parent.left; right: parent.right
                top: Theme.atBottom ? parent.top : undefined
                bottom: Theme.atBottom ? undefined : parent.bottom
            }
        }
    }

    // Scrolling anywhere on the bar: vertical = volume, horizontal or Shift = brightness.
    // Items with their own wheel handling (volume, brightness) take priority.
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: w => {
            const horizontal = Math.abs(w.angleDelta.x) > Math.abs(w.angleDelta.y) || (w.modifiers & Qt.ShiftModifier);
            const delta = horizontal ? (w.angleDelta.x !== 0 ? w.angleDelta.x : w.angleDelta.y) : w.angleDelta.y;
            if (delta === 0) return;
            if (horizontal) {
                Brightness.step(delta > 0 ? 5 : -5);
            } else {
                const a = Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null;
                if (a) a.volume = Math.max(0, Math.min(1, a.volume + (delta > 0 ? 0.02 : -0.02)));
            }
        }
    }

    // ---- Hover tooltips: one shared popup, shown after a short delay
    property Item tipItem: null
    property string tipText: ""

    function showTip(item, text) {
        tipTimer.stop();
        tipWin.visible = false;
        if (!item || !text) { tipItem = null; return; }
        tipItem = item;
        tipText = text;
        tipTimer.restart();
    }

    function hideTip() {
        tipTimer.stop();
        tipItem = null;
        tipWin.visible = false;
    }

    Timer {
        id: tipTimer
        interval: 500
        onTriggered: {
            if (!bar.tipItem) return;
            const p = bar.tipItem.mapToItem(null, 0, 0);
            tipWin.anchor.rect.x = p.x;
            tipWin.anchor.rect.y = p.y - 4;
            tipWin.anchor.rect.width = bar.tipItem.width;
            tipWin.anchor.rect.height = bar.tipItem.height + 8;
            tipWin.visible = true;
        }
    }

    PopupWindow {
        id: tipWin
        anchor.window: bar
        anchor.edges: Theme.atBottom ? Edges.Top : Edges.Bottom
        anchor.gravity: Theme.atBottom ? Edges.Top : Edges.Bottom
        anchor.margins.top: 0
        implicitWidth: tipLabel.implicitWidth + 20
        implicitHeight: tipLabel.implicitHeight + 12
        color: "transparent"
        visible: false

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusSm
            color: Theme.surface
            border.color: Theme.border
            Text {
                id: tipLabel
                anchors.centerIn: parent
                text: bar.tipText
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                color: Theme.text
            }
        }
    }

    component Glyph: Text {
        // Hover tooltip text (empty = none)
        property string tip: ""
        signal clicked()
        signal rightClicked()
        font.family: Theme.font
        font.pixelSize: Theme.barFontSize
        color: Theme.text
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        // Text after the icon: hidden in compact mode until hovered
        property string icon: ""
        property string detail: ""
        text: icon + (detail !== "" && (!Theme.compact || gh.hovered) ? " " + detail : "")
        HoverHandler { id: gh }
        MouseArea {
            anchors { fill: parent; margins: -3 }
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => mouse.button === Qt.RightButton ? parent.rightClicked() : parent.clicked()
        }
    }

    component Sep: Rectangle {
        width: 1; height: 16
        color: Theme.border
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    }

    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: Theme.barPad
        spacing: 8

        Pill {
            Glyph {
                visible: !bar.secondary
                tip: "Launcher  (right-click: dashboard)"
                text: "\uf135"
                color: Theme.accent
                font.pixelSize: Theme.barFontSize + 3
                onClicked: bar.launcherRequested()
                onRightClicked: bar.dashboardToggled()
            }
            Workspaces { monitorName: (bar.secondary || Conf.bar.wsOwnOnly === true) && bar.screen ? bar.screen.name : ""; onMenuRequested: (t, x) => bar.appMenuRequested(t, x) }
        }

        Pill {
            visible: !bar.secondary && bar.showMedia && media.visible
            Media { id: media; onExpandRequested: bar.mediaToggled() }
        }
    }

    WindowTint { id: winTint }

    Pill {
        id: center
        anchors.horizontalCenter: parent.horizontalCenter
        visible: bar.width - left.width - right.width > center.width + 48
        color: Conf.bar.autoColor && !Theme.flat ? Qt.tint(Theme.pillBg, Qt.alpha(winTint.tint, 0.25)) : Theme.flat ? "transparent" : Theme.pillBg
        Behavior on color { ColorAnimation { duration: Theme.normal } }
        ActiveWindow {}
    }

    // ---- Right side: items follow Conf.bar.order (Settings > Bar > Layout); "sep" is a divider.
    readonly property var upDev: UPower.displayDevice

    function kindOn(k) {
        switch (k) {
        case "stats": return showStats;
        case "weather": return showWeather;
        case "usb": return Devices.list.length > 0;
        case "caffeine": return Ui.caffeine;
        case "night": return Ui.night;
        case "camera": return Privacy.cam;
        case "mic": return Privacy.mic;
        case "bluetooth": return adapter !== null && adapter.enabled;
        case "brightness": return Brightness.available;
        case "more": return overflowItems.length > 0;
        case "tray": return SystemTray.items.values.filter(i => (Conf.bar.trayHidden || []).indexOf(i.id) < 0).length > 0;
        case "battery": return upDev !== null && upDev.isLaptopBattery && upDev.isPresent;
        default: return true;
        }
    }

    // Whether each entry of the order is shown; dividers only appear between two visible items.
    readonly property var layout: {
        const o = order;
        const hid = hiddenIds;
        const on = o.map(k => k !== "sep" && hid.indexOf(k) < 0 && (k === "more" || overflowIds.indexOf(k) < 0) && kindOn(k));
        const out = on.slice();
        let prev = false;
        for (let i = 0; i < o.length; i++) {
            if (o[i] !== "sep") { if (on[i]) prev = true; continue; }
            let next = false;
            for (let j = i + 1; j < o.length; j++) if (on[j]) { next = true; break; }
            out[i] = prev && next;
            if (out[i]) prev = false;
        }
        return out;
    }

    readonly property var comps: ({
        sep: cSep, stats: cStats, weather: cWeather, usb: cUsb, caffeine: cCaffeine, night: cNight,
        camera: cCamera, mic: cMic, network: cNetwork, bluetooth: cBluetooth, brightness: cBrightness,
        volume: cVolume, battery: cBattery, more: cMore, tray: cTray, clock: cClock, bell: cBell, gear: cGear, power: cPower
    })

    Component { id: cSep; Sep {} }
    Component { id: cStats; StatsView {} }
    Component {
        id: cWeather
        Glyph {
            icon: Weather.icon
            detail: Weather.temp + Weather.unit
            tip: Weather.desc + (Weather.place ? " · " + Weather.place : "") + (Weather.feels ? "\nFeels like " + Weather.feels + Weather.unit : "")
            onClicked: bar.calendarToggled()
        }
    }
    Component {
        id: cUsb
        Glyph {
            icon: "\uf287"
            detail: Devices.list.length > 1 ? "" + Devices.list.length : ""
            tip: Devices.list.map(d => d.label).join("\n")
            onClicked: bar.usbToggled()
        }
    }
    Component {
        id: cCaffeine
        Glyph { icon: "\uf0f4"; tip: "Keeping awake - click to disable"; color: Theme.accent; onClicked: Ui.caffeine = false }
    }
    Component {
        id: cNight
        Glyph { icon: "\uf186"; tip: "Night light on - click to disable"; color: Theme.warning; onClicked: Ui.night = false }
    }
    Component {
        id: cCamera
        Glyph { icon: "\uf030"; tip: "Camera in use: " + Privacy.camApps.join(", "); detail: Privacy.camApps.join(", "); color: Theme.critical }
    }
    Component {
        id: cMic
        Glyph {
            icon: "\uf130"
            tip: "Microphone in use: " + Privacy.micApps.join(", ") + "\nClick to toggle mute"
            detail: Privacy.micApps.join(", ")
            color: Theme.warning
            onClicked: Privacy.toggleMicMute()
        }
    }
    Component { id: cNetwork; Network { onClicked: bar.wifiToggled() } }
    Component {
        id: cBluetooth
        Glyph {
            icon: "\uf293"
            detail: bar.btBattery >= 0 ? bar.btBattery + "%" : ""
            tip: {
                const d = bar.adapter ? bar.adapter.devices.values.filter(x => x.connected) : [];
                return d.length === 0 ? "Bluetooth - no device connected"
                    : d.map(x => (x.name || x.address) + (x.batteryAvailable ? "  " + Math.round(x.battery * 100) + "%" : "")).join("\n");
            }
            color: {
                const d = bar.adapter ? bar.adapter.devices.values : [];
                return d.some(x => x.connected) ? Theme.accent : Theme.muted;
            }
            onClicked: bar.bluetoothToggled()
        }
    }
    Component {
        id: cBrightness
        Glyph {
            icon: "\uf185"
            detail: Math.round(Brightness.percent) + "%"
            tip: "Brightness " + Math.round(Brightness.percent) + "%\nScroll to adjust, Ctrl+scroll: keyboard"
            // scroll = screen backlight, Ctrl+scroll = keyboard backlight
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                onWheel: w => {
                    const d = w.angleDelta.y > 0 ? 5 : -5;
                    if (w.modifiers & Qt.ControlModifier) Brightness.stepKeyboard(d);
                    else Brightness.step(d);
                }
            }
        }
    }
    Component { id: cVolume; Volume { onClicked: bar.mixerToggled() } }
    Component { id: cBattery; Battery { onClicked: bar.batteryToggled() } }
    Component {
        id: cMore
        Glyph {
            icon: bar.overflowOpen ? "\uf077" : "\uf078"
            tip: "More  (" + bar.overflowItems.length + ")"
            onClicked: bar.overflowOpen = !bar.overflowOpen
        }
    }
    Component { id: cTray; Tray { window: bar } }
    Component { id: cClock; Clock { onClicked: bar.calendarToggled() } }
    Component {
        id: cBell
        Glyph {
            readonly property int count: bar.hub ? bar.hub.list.length : 0
            icon: bar.hub && bar.hub.quiet ? "\uf1f6" : "\uf0f3"
            tip: (count > 0 ? count + " notifications" : "No notifications") + (bar.hub && bar.hub.quiet ? " (quiet)" : "") + "\nRight-click: do not disturb"
            detail: count > 0 ? "" + count : ""
            color: count > 0 ? Theme.accent : Theme.text
            onClicked: bar.notificationsToggled()
            onRightClicked: bar.dndToggled()
        }
    }
    Component {
        id: cGear
        Glyph {
            icon: "\uf013"
            tip: "Quick settings  (right-click: Settings)"
            onClicked: bar.quickSettingsRequested()
            onRightClicked: bar.settingsRequested()
        }
    }
    Component {
        id: cPower
        Glyph { icon: "\uf011"; tip: "Power menu"; color: Theme.critical; onClicked: bar.powerRequested() }
    }


    // ---- "More" dropdown panel: the items marked as low priority in Settings > Bar > Layout
    PanelWindow {
        id: overflowWin
        screen: bar.screen
        property real shown: bar.overflowOpen ? 1 : 0
        property string hint: ""
        Behavior on shown { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        visible: bar.overflowOpen || shown > 0
        anchors { top: !Theme.atBottom; bottom: Theme.atBottom; right: true }
        margins { top: Theme.popupInset; bottom: Theme.popupInset; right: Theme.edge - Theme.shadowPad }
        // Fits the icons; they wrap to a new row beyond 340 px (never narrower than the hint line)
        readonly property real flowWidth: Math.max(140, flow.childrenRect.width)
        implicitWidth: flowWidth + 32 + 2 * Theme.shadowPad
        implicitHeight: flow.height + 8 + hintText.height + 32 + 2 * Theme.shadowPad
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: bar.overflowOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        WlrLayershell.namespace: "qs-overflow"

        HyprlandFocusGrab {
            windows: [overflowWin]
            active: bar.overflowOpen
            onCleared: bar.overflowOpen = false
        }

        Card {
            anchors { fill: parent; margins: Theme.shadowPad }
            shown: overflowWin.shown
            border.color: Theme.border
            focus: true
            Keys.onEscapePressed: bar.overflowOpen = false

            Column {
                anchors { fill: parent; margins: 16 }
                spacing: 8

                Flow {
                    id: flow
                    width: 340
                    spacing: 16

                    Repeater {
                        model: bar.overflowItems

                        Loader {
                            id: oslot
                            required property string modelData
                            sourceComponent: modelData === "tray" ? cOverflowTray : bar.comps[modelData]
                            HoverHandler {
                                onHoveredChanged: overflowWin.hint = hovered && oslot.item && oslot.item.tip ? oslot.item.tip.split("\n").join("  ·  ") : ""
                            }
                        }
                    }
                }

                // One fixed line so the window does not resize while hovering
                Text {
                    id: hintText
                    width: parent.width
                    height: Math.ceil(font.pixelSize * 1.4)
                    text: overflowWin.hint
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 2
                    color: Theme.muted
                }
            }
        }
    }
    // Tray menus must be anchored to the window that holds the icons
    Component { id: cOverflowTray; Tray { window: overflowWin } }

    Row {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: Theme.barPad
        spacing: 8

        Pill {
            spacing: 10
            Repeater {
                model: bar.order

                Loader {
                    id: slot
                    required property string modelData
                    required property int index
                    anchors.verticalCenter: parent.verticalCenter
                    visible: bar.layout[index] === true
                    sourceComponent: bar.comps[modelData]
                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered) bar.showTip(slot, slot.item && slot.item.tip ? slot.item.tip : "");
                            else bar.hideTip();
                        }
                    }
                }
            }
        }
    }
}
