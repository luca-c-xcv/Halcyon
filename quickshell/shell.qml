//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: shell
    property bool barVisible: true
    property bool settingsOpen: false

    // Singletons are lazy: touching this one starts the wallpaper slideshow timer.
    readonly property var slideshow: Slideshow

    NotificationHub { id: notifHub }
    Lock { id: locker }
    Osd {}

    PowerMenu {
        id: power
        onLockRequested: locker.lock()
    }

    QuickSettings {
        id: quick
        hub: notifHub
        onSettingsRequested: shell.settingsOpen = true
        onLockRequested: locker.lock()
        onPowerRequested: power.open = true
    }

    Launcher {
        id: launcher
        onPowerRequested: power.open = true
        onSettingsRequested: shell.settingsOpen = true
    }
    Clipboard { id: clipboard }
    WallpaperPicker { id: wallpaper }
    CalendarPopup { id: calendar }
    MediaPopup { id: mediaPopup }
    Dashboard { id: dashboard; hub: notifHub }
    Mixer { id: mixer }
    UsbPopup { id: usb }
    WifiPopup { id: wifi }
    BluetoothPopup { id: bluetooth }
    BatteryPopup { id: battery }
    KeybindSheet { id: keybinds }
    AppMenu { id: appMenu }

    // Keeps cliphist fed from the Wayland clipboard.
    Process { running: true; command: [Quickshell.shellPath("scripts/clipwatch.sh"), "text"] }
    Process { running: true; command: [Quickshell.shellPath("scripts/clipwatch.sh"), "image"] }

    // Idle inhibitor ("Keep awake"): needs a mapped surface, so it gets its own 1x1 transparent window.
    PanelWindow {
        id: inhibitWindow
        anchors { bottom: true; left: true }
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "qs-inhibitor"
        IdleInhibitor { window: inhibitWindow; enabled: Ui.caffeine }
    }

    LazyLoader {
        active: shell.settingsOpen
        SettingsWindow {
            open: true
            onOpenChanged: if (!open) shell.settingsOpen = false
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: scr
            required property var modelData
            readonly property bool secondary: !Conf.isPrimary(modelData.name)
            readonly property bool wanted: shell.barVisible && (!secondary || Conf.bar.secondary !== false)

            // Auto-hide: a thin strip on the screen edge reveals the bar while hovered.
            property bool revealed: false
            readonly property bool wantBar: hotZone.hovered || bar.hovered
            onWantBarChanged: { if (wantBar) revealed = true; else hideTimer.restart(); }

            Timer { id: hideTimer; interval: 600; onTriggered: if (!wantBar) revealed = false }

            PanelWindow {
                id: hotZone
                property bool hovered: hotHover.hovered
                screen: modelData
                visible: wanted && Conf.bar.autoHide
                anchors { top: !Theme.atBottom; bottom: Theme.atBottom; left: true; right: true }
                implicitHeight: 3
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "qs-bar-hotzone"
                HoverHandler { id: hotHover }
            }

            Bar {
                id: bar
                screen: modelData
                hub: notifHub
                secondary: scr.secondary
                visible: wanted && (!Conf.bar.autoHide || revealed)
                onWifiToggled: wifi.open = !wifi.open
                onBluetoothToggled: bluetooth.open = !bluetooth.open
                onBatteryToggled: battery.open = !battery.open
                onLauncherRequested: launcher.toggle("")
                onCalendarToggled: calendar.open = !calendar.open
                onMediaToggled: mediaPopup.open = !mediaPopup.open
                onDashboardToggled: dashboard.open = !dashboard.open
                onMixerToggled: mixer.open = !mixer.open
                onUsbToggled: usb.open = !usb.open
                onAppMenuRequested: (t, x) => appMenu.show(t, x)
                onNotificationsToggled: notifHub.centerOpen = !notifHub.centerOpen
                onDndToggled: notifHub.dnd = !notifHub.dnd
                onPowerRequested: power.open = true
                onQuickSettingsRequested: quick.open = !quick.open
                onSettingsRequested: shell.settingsOpen = true
            }
        }
    }

    Overview { id: overview }

    QtThemeSync {}

    PowerManager {
        id: powerManager
        onMenuRequested: power.open = true
        onLockRequested: locker.lock()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/workspace-gaps.py"), "restore"]);
        }
    }
    Component.onCompleted:
        Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/workspace-gaps.py"), "restore"])

    NotificationPopups { hub: notifHub }
    NotificationCenter { hub: notifHub }

    // qs ipc call <target> <function>   (bound in hyprland.conf)
    IpcHandler {
        target: "notifications"
        function toggle(): void { notifHub.centerOpen = !notifHub.centerOpen; }
        function toggleDnd(): void { notifHub.dnd = !notifHub.dnd; }
        function clear(): void { notifHub.clearAll(); }
    }

    IpcHandler {
        target: "power"
        function toggle(): void { power.open = !power.open; }
        function lid(state: string): void { powerManager.lid(state); }
        function button(): void { powerManager.button(); }
    }

    IpcHandler {
        target: "bar"
        function toggle(): void { shell.barVisible = !shell.barVisible; }
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { shell.settingsOpen = !shell.settingsOpen; }
    }

    IpcHandler {
        target: "quicksettings"
        function toggle(): void { quick.open = !quick.open; }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle(""); }
        function toggleRun(): void { launcher.toggle(">"); }
    }

    IpcHandler {
        target: "keybinds"
        function toggle(): void { keybinds.toggle(); }
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { clipboard.toggle(); }
    }

    IpcHandler {
        target: "calendar"
        function toggle(): void { calendar.open = !calendar.open; }
    }

    IpcHandler {
        target: "dashboard"
        function toggle(): void { dashboard.open = !dashboard.open; }
    }

    IpcHandler {
        target: "overview"
        function toggle(): void { overview.open = !overview.open; }
    }

    IpcHandler {
        target: "media"
        function toggle(): void { mediaPopup.open = !mediaPopup.open; }
        function playPause(): void { Quickshell.execDetached(["playerctl", "play-pause"]); }
    }

    IpcHandler {
        target: "mixer"
        function toggle(): void { mixer.open = !mixer.open; }
    }

    IpcHandler {
        target: "nightlight"
        function toggle(): void { Ui.toggleNight(); }
    }

    IpcHandler {
        target: "caffeine"
        function toggle(): void { Ui.caffeine = !Ui.caffeine; }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { wallpaper.open = !wallpaper.open; }
        function next(): void { Slideshow.next(); }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { locker.lock(); }
        function secure(): bool { return locker.secure; }
    }

    IpcHandler {
        target: "osd"
        function brightnessUp(): void { Brightness.step(5); }
        function brightnessDown(): void { Brightness.step(-5); }
        function keyboardUp(): void { Brightness.stepKeyboard(5); }
        function keyboardDown(): void { Brightness.stepKeyboard(-5); }
    }
}
