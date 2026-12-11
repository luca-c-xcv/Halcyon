# Using the desktop

The shortcuts below come from the supplied `hypr/hyprland.conf`. `Super` is the Windows or
logo key. Your own Hyprland configuration can define different bindings; the searchable
cheat sheet reads bindings loaded by Hyprland.

## Essential shortcuts

| Shortcut | Action |
|---|---|
| `Super + Space` | Open the launcher. |
| `Super + Ctrl + Shift + Space` | Open the launcher in command mode. |
| `Super + C` | Open Settings. |
| `Super + S` | Open quick settings. |
| `Super + D` | Open the dashboard. |
| `Super + O` | Open the workspace overview. |
| `Super + Shift + N` | Open the notification center. |
| `Super + Alt + N` | Toggle do-not-disturb. |
| `Super + Shift + Alt + N` | Clear current notifications. |
| `Super + Shift + V` | Open clipboard history. |
| `Super + Alt + W` | Open the wallpaper picker. |
| `Super + Alt + M` | Open the volume mixer. |
| `Super + Alt + P` | Open the mini media player. |
| `Super + Alt + K` / `Super + Alt + I` | Toggle keep-awake / night light. |
| `Super + Alt + H` | Search the loaded keybindings. |
| `Super + Shift + P` | Open the power menu. |
| `Super + Shift + Escape` | Request a session lock. |
| `Super + I` | Toggle the bar. |
| `Super + Alt + G` | Enter workspace gap adjustment mode. |

The bundled configuration also binds `Super + Return` to a terminal, `Super + N` to
Strata, `Super + Q` to close the active window and `Super + F` to fullscreen it. Number
keys select workspaces; add Shift to move a window. Some inherited bindings point to
personal scripts or optional applications not provided by Halcyon. Inspect or change
them in Settings → Shortcuts or `hyprland.conf`.

In gap adjustment mode, press `I` or `O` to increase the current workspace's inner or
outer gaps by 5 pixels. Hold Shift to decrease them, and press Escape or Enter to exit.
The adjustment starts from an exact workspace rule if present, otherwise the global
value; it does not calculate matching wildcard rules. Overrides last for the Hyprland
session and are restored after configuration reloads by Quickshell. Python 3 and
`hyprctl` are required. The installer preserves an existing Hyprland configuration, so
add the bundled gap-mode bindings yourself if upgrading an existing configuration.

## Launcher and workspaces

Open the launcher from the bar or with `Super + Space`. Search applications, switch between
list and grid views, or jump through the alphabetical list. Star applications to pin them
and drag favorites to reorder them. Prefix text with `>` to run a command or `/` to search
for files in your home directory. File search uses `plocate` when available.

Workspace icons in the bar represent open windows. Click to focus, middle-click to close,
or right-click for window actions. The overview shows workspace miniatures and an open-window
list; drag a window to another workspace, click to focus or middle-click to close.

## Bar and panels

The bar can show workspaces, media playback, statistics, weather, connectivity, battery,
brightness, audio, tray icons, clock, notifications and quick settings. Click indicators to
open their corresponding panels. Right-clicking the gear opens Settings; right-clicking the
bell toggles do-not-disturb. The volume panel exposes output and per-application controls.
Scroll over brightness to adjust the display; Ctrl+scroll adjusts keyboard backlight.

The dashboard combines clock, weather, media, controls, system statistics and recent
notifications. The calendar includes a short forecast. The USB panel can mount, open,
unmount or eject removable devices through udisks2. Camera and microphone indicators
appear when use is detected; clicking the microphone toggles mute.

The notification center groups and searches notifications and supports per-app rules.
Current notifications and history are separate views; history stores up to 300 entries
across restarts and can be cleared. Clipboard history requires `cliphist` and
`wl-clipboard`; the shell starts text and image watchers.

## Customizing the bar

Settings → Bar controls position, shape, opacity, compact mode, auto-hide, workspace
presentation and layout. Items can be reordered, hidden or moved into a More panel.
Choose a primary screen and configure a separate layout for other screens, or hide
secondary bars. Quick-settings tiles have their own editor in Appearance.

The bar's controls and panels depend on system services and optional tools. For example,
weather needs network access, and night light needs `hyprsunset`. See
[System integration](https://github.com/luca-c-xcv/Halcyon/wiki/System-integration) when a control is unavailable.

## IPC

The supplied Hyprland bindings call Quickshell's IPC interface. Inspect available targets
with `qs ipc show`; examples include:

```bash
qs ipc call settings toggle
qs ipc call overview toggle
qs ipc call notifications toggleDnd
qs ipc call lock lock
```

These calls require a running Quickshell instance and an appropriate session.

[Home](https://github.com/luca-c-xcv/Halcyon/wiki/Home) · [Settings and customization](https://github.com/luca-c-xcv/Halcyon/wiki/Settings-and-customization)
