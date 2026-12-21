# Using the desktop

The shortcuts below come from the supplied `hypr/hyprland.conf`. `Super` is the Windows or
logo key. Your own Hyprland configuration can define different bindings; the searchable
cheat sheet reads bindings loaded by Hyprland. In slash-separated directional groups,
the listed modifiers apply to every direction.

## Applications and shell

| Shortcut | Action |
|---|---|
| `Super + Space` | Open the launcher. |
| `Super + Ctrl + Space` | Open the launcher in command mode. |
| `Super + Return` | Open the default terminal. |
| `Super + Ctrl + Return` | Open Terminator if available, otherwise the default terminal. |
| `Super + Shift + Return` | Open `$EDITOR` (falling back to `vi`) in the default terminal. |
| `Super + B` | Open the default browser. |
| `Super + N` | Open Strata. |
| `Super + W` | Open the workspace overview and window list. |
| `Super + C` | Open Settings. |
| `Super + S` | Open quick settings. |
| `Super + D` | Open the dashboard. |
| `Super + Alt + H` | Search loaded keybindings. |
| `Super + Shift + N` | Open the notification center. |
| `Super + Alt + N` | Toggle do-not-disturb. |
| `Super + Shift + Alt + N` | Clear current notifications. |
| `Super + Shift + V` | Open clipboard history. |
| `Super + Alt + M` | Open the volume mixer. |
| `Super + Alt + P` | Open the mini media player. |
| `Super + Alt + K` | Toggle keep-awake. |
| `Super + Alt + I` | Toggle night light. |
| `Super + I` | Toggle the bar. |

The configured terminal must support `-e`. `EDITOR` must be visible to the Hyprland session,
for example exported from `~/.profile` or set with `env = EDITOR,nvim` in `hyprland.conf`;
a variable set only in your interactive shell is not seen, and `vi` is used instead.

## Session and screenshots

| Shortcut | Action |
|---|---|
| `Super + Shift + P` | Open the power menu. |
| `Super + Shift + Escape` | Request a session lock. |
| `Super + Ctrl + Escape` | Suspend. |
| `Super + Shift + R` | Reload Hyprland. |
| `Super + Ctrl + R` | Reload Hyprland. |
| `Print` | Select a screenshot area with Flameshot and copy/save it. |
| `Shift + Print` | Capture the screen with Flameshot and copy/save it. |
| `Ctrl + Print` | Capture all screens with Flameshot. |

Screenshots saved by the first two commands go to `~/Pictures/Screenshots/`. Flameshot
must be installed.

## Windows and workspaces

| Shortcut | Action |
|---|---|
| `Super + Q` | Close the focused window. |
| `Super + Ctrl + Q` | Force-kill the focused window's process (`SIGKILL`); unsaved work may be lost. |
| `Super + F` | Toggle fullscreen. |
| `Super + Shift + F` | Toggle floating. |
| `Super + T` | Toggle a window group. |
| `Super + Shift + T` | Switch focus between tiled and floating windows. |
| `Super + V` | Preselect a downward split. |
| `Super + G` | Preselect a rightward split. |
| `Super + Backspace` | Toggle the split direction. |
| `Super + P` | Toggle pseudotiling. |
| `Super + Left` / `Up` / `Right` / `Down` | Cycle backward / backward / forward / forward in a window group; otherwise move focus in that direction. |
| `Super + Shift + Left` / `Down` / `Up` / `Right` | Move the focused window in that direction. |
| `Super + Ctrl + Shift + Left` / `Down` / `Up` / `Right` | Move the current workspace to the monitor in that direction. |
| `Super + Tab` / `Super + Shift + Tab` | Switch to the next / previous existing workspace. |
| `Super + Ctrl + Tab` / `Super + Ctrl + Shift + Tab` | Switch to the next / previous workspace on the current monitor. |
| `Super + Ctrl + V` | Toggle the scratchpad workspace. |
| `Super + Ctrl + N` | Move the focused window to the scratchpad. |
| `Super + scroll down` / `Super + scroll up` | Switch to the next / previous existing workspace. |
| `Super + left mouse drag` | Move a window. |
| `Super + right mouse drag` | Resize a window. |
| `Super + R` | Enter resize mode; see below. |
| `Super + Ctrl + Alt + Left` / `Down` / `Up` / `Right` | Resize the focused window by 3 pixels in the selected direction. |
| `Super + Ctrl + Alt + -` / `Super + Ctrl + Alt + =` | Decrease / increase current-workspace inner gaps by 3 pixels. |

For workspace keys, Shift moves the focused window without following it; Alt moves it
and follows. Each column below is a separate shortcut.

| Workspace | Switch | Move window | Move and follow |
|---|---|---|---|
| 1 | `Super + 1` | `Super + Shift + 1` | `Super + Alt + 1` |
| 2 | `Super + 2` | `Super + Shift + 2` | `Super + Alt + 2` |
| 3 | `Super + 3` | `Super + Shift + 3` | `Super + Alt + 3` |
| 4 | `Super + 4` | `Super + Shift + 4` | `Super + Alt + 4` |
| 5 | `Super + 5` | `Super + Shift + 5` | `Super + Alt + 5` |
| 6 | `Super + 6` | `Super + Shift + 6` | `Super + Alt + 6` |
| 7 | `Super + 7` | `Super + Shift + 7` | `Super + Alt + 7` |
| 8 | `Super + 8` | `Super + Shift + 8` | `Super + Alt + 8` |
| 9 | `Super + 9` | `Super + Shift + 9` | `Super + Alt + 9` |
| 10 | `Super + 0` | `Super + Shift + 0` | `Super + Alt + 0` |
| 11 | `Super + F1` | `Super + Shift + F1` | `Super + Alt + F1` |
| 12 | `Super + F2` | `Super + Shift + F2` | `Super + Alt + F2` |
| 13 | `Super + F3` | `Super + Shift + F3` | `Super + Alt + F3` |
| 14 | `Super + F4` | `Super + Shift + F4` | `Super + Alt + F4` |
| 15 | `Super + F5` | `Super + Shift + F5` | `Super + Alt + F5` |
| 16 | `Super + F6` | `Super + Shift + F6` | `Super + Alt + F6` |
| 17 | `Super + F7` | `Super + Shift + F7` | `Super + Alt + F7` |
| 18 | `Super + F8` | `Super + Shift + F8` | `Super + Alt + F8` |
| 19 | `Super + F9` | `Super + Shift + F9` | `Super + Alt + F9` |
| 20 | `Super + F10` | `Super + Shift + F10` | `Super + Alt + F10` |
| 21 | `Super + F11` | `Super + Shift + F11` | `Super + Alt + F11` |
| 22 | `Super + F12` | `Super + Shift + F12` | `Super + Alt + F12` |

`Super + T` groups windows; while a window is grouped, the arrow keys cycle through
its tabs (Left/Up backward, Right/Down forward). Outside a group, they move focus in
the arrow's direction. Hyprland's dwindle layout has no equivalent of i3's
focus-parent/focus-child commands, and window grouping and split behavior are
approximations. `Super + Ctrl + R` reloads Hyprland rather than restarting it.

## Resize mode

Press `Super + R` to enter this mode. The keys below work while it is active.

| Shortcut | Action |
|---|---|
| `Left` / `Down` / `Up` / `Right` | Resize the focused window by 4 pixels in that direction. |
| `Shift + Left` / `Down` / `Up` / `Right` | Resize the focused window by 12 pixels in that direction. |
| `-` / `=` | Decrease / increase current-workspace inner gaps by 4 pixels. |
| `Shift + -` / `Shift + =` | Decrease / increase current-workspace inner gaps by 12 pixels. |
| `Return` / `Escape` / `Super + R` | Exit resize mode. |

On the supplied US keyboard layout, `=` is the key that also produces `+` with Shift.

Gap adjustments start from an exact workspace rule if present, otherwise the global
value; they do not calculate matching wildcard rules. Overrides last for the Hyprland
session and are restored after configuration reloads by Quickshell. Python 3 and
`hyprctl` are required. The installer preserves an existing Hyprland configuration, so
add the bundled bindings yourself if upgrading an existing configuration.

## Hardware keys

| Shortcut | Action |
|---|---|
| `XF86AudioRaiseVolume` / `XF86AudioLowerVolume` | Raise / lower output volume by 2%. |
| `XF86AudioMute` | Toggle output mute. |
| `XF86AudioMicMute` | Toggle microphone mute. |
| `XF86MonBrightnessUp` / `XF86MonBrightnessDown` | Raise / lower display brightness. |
| `XF86KbdBrightnessUp` / `XF86KbdBrightnessDown` | Raise / lower keyboard brightness. |
| `XF86AudioPlay` / `XF86AudioPause` | Toggle media playback. |
| `XF86AudioNext` / `XF86AudioPrev` | Skip to the next / previous track. |

When enabled in Settings → Power & idle, Quickshell also handles the power key and
laptop lid switches; their actions are configurable.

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
presentation and layout. "Only this screen's workspaces" limits the primary bar to the
workspaces on its own monitor; bars on other screens always do this. Items can be reordered, hidden or moved into a More panel.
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
