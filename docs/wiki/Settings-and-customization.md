# Settings and customization

Open Settings with `Super + C` in the bundled keymap, or right-click the bar's gear. The
sidebar search finds settings by name or description. Changes commonly apply immediately
and are persisted, but some actions require external tools or authorization.

## Settings pages

| Page | What it controls |
|---|---|
| Mouse and touchpad | Pointer sensitivity, acceleration, scrolling, focus behavior, tapping and per-device overrides. |
| Displays | Arrangement, resolution, refresh rate, scale, rotation, enablement and brightness. Changes have a 15-second keep/revert prompt. |
| Keyboard | Layouts, variants, XKB options, repeat and NumLock. |
| Sound, Network, Bluetooth | Devices, audio and network connectivity. Wi-Fi authentication uses NetworkManager. |
| Power and idle | Profiles, idle timers, lid and power-button behavior, battery actions and brightness limits. |
| Keyring | Default Secret Service provider, its status, lock/unlock and saved items; Seahorse opens as the external manager. |
| Appearance | Theme, accent, fonts, shadows, quick-settings tiles, lock-screen options and developer mode. |
| Wallpaper | Wallpaper selection, slideshow and optional wallpaper-derived accent. Images are read only from `~/Pictures/Wallpapers` (or `Wallpapers` inside your XDG pictures folder) and the Hyprland `wallpapers` folder, not from other folders in Pictures. |
| Widgets and effects | Weather, statistics, media, default window gaps and desktop effects. |
| Bar | Screen selection, layouts, position, appearance, overflow, tray visibility and auto-hide. |
| Notifications | Sounds, quiet hours and per-application notification rules. |
| Shortcuts | Search, record, edit, add or delete bindings in the Hyprland config. |
| Date and time | Clock format, time zone and automatic synchronization. System changes require authorization. |
| Default apps | MIME defaults for common application categories using XDG tools. |
| Window rules | Per-application floating, workspace, pin, center and opacity rules. |
| Backup | Export or import settings and optionally restore Hyprland configuration. |
| Printers | CUPS printers, default printer, test pages and print queue. |
| Developer | Dependency self-check, logs and diagnostics; enable developer mode in Appearance first. |

Pages rely on the corresponding programs and services. For example, changing a time zone
uses `timedatectl` and polkit, while window-rule changes require Hyprland.

## Persistent and generated files

Halcyon uses `$XDG_CONFIG_HOME/hypr`, or `~/.config/hypr` when the variable is unset:

| File | Purpose |
|---|---|
| `qs-settings.json` | Persistent settings and the settings UI's source of truth. |
| `qs-settings.conf` | Generated Hyprland settings, sourced by the bundled config. It also defines `$primary` (the bar's primary screen) and the Flameshot overlay rule spanning all screens. |
| `qs-windowrules.conf` | Generated application rules, sourced by the bundled config. |
| `hypridle.conf` | Idle configuration; regenerated when idle settings change. |
| `qs-history.json` | Persistent notification history. |
| `hyprland.conf` | Main Hyprland configuration, including bindings and generated-file sources. |

Many settings apply immediately using `hyprctl`; generated configuration makes them
survive reloads. Per-device changes can trigger a reload. Do not treat generated `.conf`
files as permanent places for manual edits: Settings can overwrite them. If maintaining
your own `hyprland.conf`, add the appropriate `source` lines from the bundled config and
ensure the generated files exist. The settings source belongs after defaults so that its
values take precedence.

Under Settings → Widgets & effects → Window gaps, set the default inner and outer gaps
in pixels. Each slider sets all four sides equally; until changed, existing Hyprland gap
settings are left intact. Workspace-specific rules can override these defaults.

If the JSON file cannot be parsed, Halcyon reports a storage error and prevents settings
from being saved rather than overwriting the file. Preserve a copy before investigating.
To reset settings, back up `qs-settings.json` and `qs-settings.conf` before removing them;
this does not automatically undo other generated files or changes to the main config.

## Shortcuts, rules and backups

The shortcut editor modifies `hyprland.conf` through `scripts/binds.py`, saves a
`hyprland.conf.binds.bak` backup and reloads Hyprland. It requires Python 3. Window rules
are generated into `qs-windowrules.conf`; apply the rules to reload Hyprland.

The Backup page exports settings and `hyprland.conf` to a `.tar.gz` archive and can import
them, optionally restoring the main Hyprland config. Existing files are backed up during
import. This is a configuration backup, not a backup of all application data, packages or
the complete desktop. Inspect archives and keep independent backups before restoring.
Imported settings feed the generated Hyprland files (`qs-settings.conf`,
`qs-windowrules.conf`) even when `hyprland.conf` is not restored, so import only backups
you trust. Values containing control characters or braces, and malformed monitor, input,
device, rule, accent or animation/blur entries, are rejected and nothing is saved.

## Appearance

Dark, light and time-based automatic themes are available; automatic mode uses light
between 07:00 and 19:00. The lock screen remains dark. Accent colors can be chosen directly
or derived from the wallpaper. Animations, blur and soft shadows can be adjusted separately.
The supplied Hyprland configuration includes a layer rule for Quickshell blur; if using
your own configuration, copy the relevant rule and enable blur.

### Qt applications

Halcyon does not theme Qt applications by itself. To give them a matching palette, install
qt6ct and run `./install.sh --qt-theme`. The shipped `hyprland.conf` sets
`QT_QPA_PLATFORMTHEME=kde`, so Qt and KDE apps read `~/.config/kdeglobals` (see below); qt6ct
only supplies the scheme and fonts that are copied there.
This writes the `halcyon` color scheme and selects it in `~/.config/qt6ct/qt6ct.conf`
(the previous file is kept as `qt6ct.conf.bak.<timestamp>`).

Afterwards the running shell keeps the scheme up to date: whenever the accent or the light/dark
theme changes, including the automatic switch at 07:00 and 19:00, and when the shell starts, it
runs `scripts/qt-accent.py`. No separate service is needed. Qt applications pick up the new
colors after a restart. If you change `qs-settings.json` by hand while Halcyon is not running,
run the script without arguments to refresh the scheme. Without `--qt-theme` the script does
nothing. Qt 5 applications and the qt6ct font and style settings are not changed.

KDE applications such as Dolphin take their colors from `~/.config/kdeglobals` instead of
qt6ct. At login `hyprland.conf` runs `scripts/kdeglobals-session.py halcyon`, which saves the
current `kdeglobals` as `kdeglobals.plasma` and installs a copy whose colors follow the
`halcyon` scheme (marked with a `[Halcyon]` group). It does nothing until the scheme exists.
It also copies the qt6ct fonts and icon theme. `--qt-theme` installs
`~/.config/plasma-workspace/env/halcyon-kdeglobals.sh`, which runs
`scripts/kdeglobals-session.py plasma` in a Plasma session to put the saved file back. A `kdeglobals` without the
marker is never replaced without being saved first. The colors are applied at login, and
`qt-accent.py` refreshes them whenever it changes the scheme (accent or light/dark change),
but only while the Halcyon `kdeglobals` is installed. It also asks running KDE apps to
reload it; apps that ignore that need a restart.

[Home](https://github.com/luca-c-xcv/Halcyon/wiki/Home) · [System integration](https://github.com/luca-c-xcv/Halcyon/wiki/System-integration)
