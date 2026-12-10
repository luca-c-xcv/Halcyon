<div align="center">

# Halcyon

**A complete, desktop-environment-neutral Wayland desktop built on [Hyprland](https://hyprland.org) and [Quickshell](https://quickshell.org).**

[![License: AGPL v3](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)
[![Checks](https://github.com/luca-c-xcv/Halcyon/actions/workflows/checks.yml/badge.svg)](https://github.com/luca-c-xcv/Halcyon/actions/workflows/checks.yml)
![Wayland](https://img.shields.io/badge/Wayland-native-ffbc00?logo=wayland&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland-0.53%2B-58e1ff)
![Quickshell](https://img.shields.io/badge/Quickshell-QML%20%2F%20Qt%206-41cd52?logo=qt&logoColor=white)
![Distros](https://img.shields.io/badge/installer-Arch%20%7C%20Fedora%20%7C%20Ubuntu%2FDebian-informational)
![No GNOME/KDE](https://img.shields.io/badge/GNOME%2FKDE-not%20required-success)

![Halcyon desktop](docs/screenshot.png)

</div>

Halcyon replaces the usual pile of waybar / swaync / wofi / i3 helper scripts with a single
Quickshell shell, and adds a full **Settings window** so you rarely need to edit config files.
It does not depend on GNOME or KDE: secrets, authentication and networking are handled by
standalone components.

> [!NOTE]
> Halcyon is a **desktop shell**, not a full desktop environment: it runs on top of the Hyprland
> compositor and ships no editor or other core apps. Its default file manager is [Strata](https://stratafiles.io/) (installed by `./install.sh --strata`, included in `--all`); bring your own for the rest.

## Contents

- [Features](#features)
- [Quick start](#quick-start)
- [Dependencies](#dependencies)
- [Installation](#installation)
- [Usage](#usage) (keymap, bar, settings)
- [Reference](#reference) (secrets, known limits, design notes)
- [Troubleshooting](#troubleshooting)
- [License and contributing](#license-and-contributing)

## Features

| Area | What you get |
|---|---|
| **Bar** | Workspaces with window icons, media, system stats, weather, clock, network, Bluetooth, volume, battery, tray and a configurable "More" overflow menu |
| **Panels** | Launcher, dashboard, overview, notification centre (with history), quick settings, clipboard history, volume mixer, wallpaper picker, OSDs, lock screen |
| **Settings window** | Mouse/touchpad, displays, keyboard, sound, Wi-Fi, Bluetooth, power & idle, keyring, shortcuts editor, date & time, wallpaper & theme, window rules, backup and more |
| **Screen sharing** | Standard XDG Desktop Portal + PipeWire, so browsers and meeting apps can share your screen |
| **Secrets & auth** | `gnome-keyring` used only as a standalone Secret Service, `nm-applet` as NetworkManager secret agent, plus a polkit agent, all started from `hyprland.conf` |
| **Laptop power** | Lid, docking and external-monitor behaviour, idle / lock / suspend |
| **Resilience** | `qs` is restarted automatically if it crashes; an in-app dependency self-check lists anything missing |
| **Remote desktop** *(optional)* | `wayvnc`, reachable only through an SSH tunnel |

Your Hyprland `.conf` and keymap are kept; only the pieces that used other bars/launchers now call Quickshell.

> [!NOTE]
> **Status:** developed and used daily on Ubuntu 26.04 (ThinkPad T590). Other distros are
> supported by the installer but less tested. If something fails on first start, run `qs` in a
> terminal: errors are printed there.

## Quick start

```bash
git clone https://github.com/luca-c-xcv/Halcyon.git && cd Halcyon
./install.sh --dry-run --all     # preview what would change
./install.sh --all               # dependencies + font + wallpaper + configs
```

Then log out and pick **Hyprland** in your display manager (or run `qs` in a running session).
`--all` installs everything required, including Quickshell (built from source on Ubuntu/Debian, where it is not packaged).

## Dependencies

Dependencies are grouped by how much breaks without them. Package names are upstream names; the
installer maps them per distro. If a bulk package install fails, it retries packages individually
and stops with an error if any still fail. Some separately installed optional tools only warn.

### Required

Without these the shell does not start or core features are missing.

| Role | Packages |
|---|---|
| Compositor & shell | `hyprland` `quickshell` (`qs`) `hypridle` `swaybg` |
| Audio | `pipewire` `wireplumber` `pactl` (PulseAudio compatibility, e.g. `pipewire-pulse`) |
| Network | `networkmanager` `nm-applet` |
| Bluetooth | `bluez` `blueman` |
| Power & hardware | `upower` `brightnessctl` `udisks2` |
| Secrets & auth | `gnome-keyring` (Secret Service only) + one polkit agent (`hyprpolkitagent`, `polkit-gnome`, `lxqt-policykit`, ...) + `polkit` (`pkexec`) |
| Clipboard | `wl-clipboard` `cliphist` |
| Utilities | `jq` `curl` `imagemagick` `python3` `glib2` (`gdbus`) `xdg-utils` `libnotify` `unzip` `fontconfig` `git` |
| Font | *SauceCodePro Nerd Font Propo* (the installer downloads it) |
| File manager | [Strata](https://stratafiles.io/) (`~/.local/bin/strata`, `SUPER+N`; `./install.sh --strata`) |

### Recommended

Each one unlocks a specific feature; the shell still runs without them.

| Feature | Packages |
|---|---|
| Screen sharing | `xdg-desktop-portal` `xdg-desktop-portal-hyprland` `xdg-desktop-portal-gtk` (+ `pipewire` `wireplumber`) |
| Power profiles | `power-profiles-daemon` |
| Night light | `hyprsunset` |
| Screenshots | `grim` `flameshot` |
| Volume mixer shortcut | `pavucontrol` `playerctl` `sound-theme-freedesktop` |
| Window switcher | `wofi` |
| Printing | `cups` `system-config-printer` |
| Keyring browser | `seahorse` |

### Optional

| Feature | Packages |
|---|---|
| Remote desktop over SSH | `wayvnc` `openssh-server` |
| Launcher file search | `plocate` |
| Second-terminal bind | `terminator` |
| Blurred lock screen (Debian/Ubuntu) | `qml6-module-qtquick-effects` |
| Lock-screen fallback | `hyprlock` (installed, but **not** used: the lock screen is Quickshell's own `Lock.qml`) |

> [!TIP]
> Check what is installed at any time: **Settings → Appearance → Developer mode**, then open
> **Settings → Developer** for a dependency self-check that shows what each missing tool breaks
> (or run `quickshell/scripts/selfcheck.sh`).

<details>
<summary><b>Install the dependencies by hand</b> (Arch, Fedora, Ubuntu/Debian)</summary>

**Arch Linux**
```bash
sudo pacman -S --needed hyprland hyprlock hypridle networkmanager network-manager-applet \
  pipewire pipewire-pulse wireplumber upower bluez blueman pavucontrol wofi swaybg flameshot \
  playerctl brightnessctl jq imagemagick unzip fontconfig git curl grim python polkit glib2 \
  wl-clipboard cliphist cups system-config-printer udisks2 xdg-utils xdg-desktop-portal \
  xdg-desktop-portal-hyprland xdg-desktop-portal-gtk libnotify gnome-keyring \
  polkit-gnome seahorse wayvnc openssh sound-theme-freedesktop power-profiles-daemon hyprsunset
yay -S quickshell            # AUR
```

**Fedora**
```bash
sudo dnf install hyprland hyprlock hypridle NetworkManager network-manager-applet pipewire \
  wireplumber upower bluez blueman pavucontrol wofi swaybg flameshot playerctl brightnessctl jq \
  ImageMagick unzip fontconfig git curl grim python3 polkit glib2 pulseaudio-utils wl-clipboard \
  cups system-config-printer udisks2 xdg-utils xdg-desktop-portal xdg-desktop-portal-hyprland \
  xdg-desktop-portal-gtk libnotify gnome-keyring polkit-gnome seahorse \
  wayvnc openssh-server sound-theme-freedesktop power-profiles-daemon
sudo dnf copr enable errornointernet/quickshell && sudo dnf install quickshell
# cliphist and hyprsunset: install from a COPR or build them if your release lacks them
```

**Ubuntu / Debian** (Hyprland packages need a recent release, e.g. Ubuntu 25.10+/26.04 or Debian testing)
```bash
sudo apt update
sudo apt install network-manager network-manager-gnome pipewire wireplumber upower bluez blueman \
  pavucontrol wofi swaybg flameshot playerctl brightnessctl jq imagemagick unzip fontconfig git \
  curl grim python3 pkexec libglib2.0-bin pulseaudio-utils wl-clipboard cups system-config-printer \
  udisks2 xdg-utils xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
  libnotify-bin gnome-keyring libpam-gnome-keyring seahorse wayvnc openssh-server \
  hyprpolkitagent sound-theme-freedesktop power-profiles-daemon hyprland hyprlock hypridle \
  cliphist hyprsunset qml6-module-qtquick-effects plocate
```
Quickshell is not packaged for apt: build it from source (see [Installation](#installation), or `./install.sh --build-quickshell`).
`libpam-gnome-keyring` unlocks the keyring with your login password.

</details>

**Brightness control** needs your user in the `video` group: `sudo usermod -aG video $USER`, then log out and in.

**Screen sharing** uses XDG Desktop Portal. The installer installs the Hyprland backend and
creates a portal configuration if none exists; it leaves existing configurations unchanged.
Restart browser and meeting apps after installation so they use the portal.

## Installation

### Option A: with the installer (recommended)

```bash
git clone https://github.com/luca-c-xcv/Halcyon.git && cd Halcyon
./install.sh --dry-run --all     # preview what would change
./install.sh --all               # dependencies + font + wallpaper + configs
```

| Option | Effect |
|---|---|
| `--all` | deps + Quickshell (built from source if no package exists) + font + wallpaper + Strata + Hyprland configs + disables conflicting notification daemons |
| `--deps` | install dependencies with pacman / dnf / apt (uses `sudo`) |
| `--build-quickshell` | build and install Quickshell from source if `qs` is missing (already part of `--all`) |
| `--font` | install SauceCodePro Nerd Font into `~/.local/share/fonts` |
| `--strata` | install the [Strata](https://stratafiles.io/) file manager and make it the default folder handler (`SUPER+N`); downloads upstream's installer, which asks before using `sudo` |
| `--wallpaper` | generate a default wallpaper if missing |
| `--with-hypr` | install missing `hypr/hyprland.conf` and `hypridle.conf` |
| `--replace-configs` | replace existing selected Quickshell, portal and Hyprland configs, keeping backups |
| `--disable-services` | disable swaync/dunst/mako user services (they conflict with Quickshell) |
| `--dry-run`, `-y`, `-h` | preview, no confirmation, help |

Existing configs are preserved by default. To update them, preview with
`./install.sh --dry-run --with-hypr --replace-configs`, then run
`./install.sh --with-hypr --replace-configs`. This replaces the selected configs rather
than merging customizations; their previous versions are moved to `*.bak.<timestamp>`.
The generated `qs-settings.json`, `qs-settings.conf` and `qs-windowrules.conf` are preserved.
To restore a backup, first move the installed file or directory to another name, then
move the desired backup back to its original name. For example, replace `TIMESTAMP`
below with the backup's suffix and ensure `quickshell.before-rollback` does not exist:

```bash
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
mv -- "$cfg/quickshell" "$cfg/quickshell.before-rollback"
mv -- "$cfg/quickshell.bak.TIMESTAMP" "$cfg/quickshell"
```

Use the same procedure for individual Hyprland or portal files.
The lock screen is Quickshell's own `Lock.qml`; no `hyprlock` config is installed.

### Option B: by hand

1. Install the [dependencies](#dependencies) for your distro.
2. Install Quickshell (`quickshell` package, or build from source:
   `git clone https://github.com/quickshell-mirror/quickshell && cd quickshell &&
   cmake -GNinja -B build -DCMAKE_BUILD_TYPE=Release -DCRASH_REPORTER=OFF && cmake --build build &&
   sudo cmake --install build`; the build needs the Qt 6 development packages, PAM and PipeWire headers).
3. Copy the configuration:
   ```bash
   mkdir -p ~/.config/quickshell ~/.config/hypr ~/.config/xdg-desktop-portal
   cp -r quickshell/. ~/.config/quickshell/
   cp -n xdg-desktop-portal/hyprland-portals.conf ~/.config/xdg-desktop-portal/
   cp -n hypr/hypridle.conf ~/.config/hypr/
   cp -b hypr/hyprland.conf ~/.config/hypr/      # or merge it into your own file
   touch ~/.config/hypr/qs-windowrules.conf
   chmod +x ~/.config/quickshell/scripts/*.sh
   ```
4. Install the *SauceCodePro Nerd Font* (`SourceCodePro.zip` from the
   [Nerd Fonts releases](https://github.com/ryanoasis/nerd-fonts/releases)) into `~/.local/share/fonts` and run `fc-cache -f`.
5. Add your user to the `video` group, log out and start Hyprland.

### Repository layout

The repository mirrors `~/.config`; the repo is the source of truth and `install.sh` copies each folder to its place:

```
Halcyon/
├── install.sh              installer (run from here)
├── README.md, CONTRIBUTING.md, LICENSE
├── .github/workflows/      CI: shell/QML syntax, ShellCheck, installer dry run
├── quickshell/             -> ~/.config/quickshell/
│   ├── shell.qml, *.qml, qmldir
│   ├── scripts/            helper scripts (incl. qs-supervise.sh, selfcheck.sh)
│   └── pam/                lock-screen PAM config
├── hypr/                   -> ~/.config/hypr/
│   ├── hyprland.conf
│   └── hypridle.conf
└── xdg-desktop-portal/     -> ~/.config/xdg-desktop-portal/
    └── hyprland-portals.conf
```

Installed files:

| What | Where |
|---|---|
| Quickshell config | `~/.config/quickshell/` (from `quickshell/`: `shell.qml` + components, `pam/`, `scripts/`) |
| Hyprland config | `~/.config/hypr/hyprland.conf` (backup kept as `.bak.<timestamp>`) |
| Portal config | `~/.config/xdg-desktop-portal/hyprland-portals.conf` (only created if missing) |
| Generated settings | `~/.config/hypr/qs-settings.{json,conf}` (sourced at the end of `hyprland.conf`) |
| Idle config | `~/.config/hypr/hypridle.conf` (rewritten by the Power page) |

## Usage

### Keymap

`hypr/hyprland.conf` is based on a stock i3-style layout. Notable binds:

| Key | Before | Now |
|---|---|---|
| `SUPER+space` | wofi drun | Full-screen Quickshell launcher: search on top, all apps A–Z in the centre, favourites on the right (star to pin; `>cmd` runs a command) |
| `SUPER+SHIFT+CTRL+space` | wofi run | launcher in run mode |
| `SUPER+C` | settings app | Quickshell Settings window |
| `SUPER+SHIFT+P` | i3 powermenu | Quickshell power menu |
| `SUPER+I` | toggle waybar | toggle Quickshell bar |
| Brightness keys | brightnessctl | same command, via Quickshell so the OSD shows |
| autostart | swaybg, swaync, waybar | wallpaper script, `qs` (restarted automatically if it crashes, via `qs-supervise.sh`), `hypridle` |

New binds (previously unused): `SUPER+S` quick settings, `SUPER+SHIFT+N` notification centre,
`SUPER+ALT+N` do-not-disturb, `SUPER+SHIFT+ALT+N` clear notifications, `SUPER+ALT+W` wallpaper picker,
`SUPER+SHIFT+V` clipboard history, `SUPER+ALT+M` volume mixer, `SUPER+ALT+K` keep awake,
`SUPER+ALT+I` night light, `SUPER+ALT+H` keybind cheat sheet, `SUPER+D` dashboard, `SUPER+ALT+P` mini media player, `SUPER+SHIFT+T` focus mode toggle (jump between floating and tiled windows, like i3).
`SUPER+SHIFT+ESCAPE` (`loginctl lock-session`) still locks: hypridle's `lock_cmd` calls the
Quickshell lock. Everything else (workspaces, resize submap, scratchpad, media keys, window rules) is unchanged.
`SUPER+W` still uses your `window-switcher.sh` (needs wofi + jq).

All Quickshell actions are `qs ipc call <target> <function>`; `qs ipc show` lists them.

### Bar and panels

- **Launcher button** (left): opens the launcher. **Workspaces**: only existing ones are shown, each with
  its windows as app icons. Click an icon to focus, middle-click to close, right-click for a menu
  (floating, fullscreen, pin, move to another or a new workspace, close).
- **Launcher** (`SUPER+space` or the bar button): full screen. Search on top, all apps A–Z in the
  centre (list or grid, toggle top-right; letter strip on the right jumps to a letter), recent apps
  above the list, favourites on the right (click a star to pin, drag to reorder). `>cmd` runs a command,
  `/text` finds files in your home folder (uses `plocate` if installed).
- **Media**: prev / play-pause / next and the track (MPRIS), hidden when nothing plays.
- **System stats**: CPU, RAM, temperature, network download/upload (`scripts/stats.sh`).
- **Weather** (wttr.in) and **clock**: click either for the calendar with today's date and a 3-day forecast.
- **Wi-Fi** (click the network label): list, connect (asks for a password on new networks), radio on/off;
  right-click opens nm-connection-editor. **Bluetooth** icon: connect/pair devices, power.
- **Battery** (click): time remaining/until full, power profile (power-profiles-daemon). Warnings are sent
  at 15 % and 5 %.
- **Brightness** (scroll over it, needs `brightnessctl`): screen backlight; Ctrl+scroll: keyboard backlight (also `XF86KbdBrightness*`).
- **Privacy indicators**: a camera icon (red) and microphone icon (orange) with the app names appear while
  a webcam or microphone is in use (`scripts/privacy.sh`, needs `pactl` + `jq`). Click the mic icon to mute/unmute it.
- **Bluetooth battery**: the Bluetooth icon shows the lowest battery of the connected devices that report one
  (bluez may need `Experimental = true` in `/etc/bluetooth/main.conf` for some devices).
- **Keybind cheat sheet** (`SUPER+ALT+H`): searchable list of the binds Hyprland has loaded (`hyprctl binds`).
- **Auto-hide** (Settings → Bar): the bar slides away and reappears when the pointer touches the top screen edge.
- **Lock screen**: blurred wallpaper, clock, weather and media controls.
- **Volume**: click opens the mixer (output device, master, one slider per app); right-click mutes,
  middle-click opens pavucontrol.
- **USB drive icon** appears when removable storage is present: mount, open, unmount, eject (udisks2).
- **Bell**: notification centre (grouped by app, searchable, per-app mute, timestamps); right-click = do-not-disturb.
- **Moon / cup icons** show when night light / keep awake are on. **Gear**: quick settings
  (Wi-Fi, Bluetooth, DND, power profile, night light, keep awake, animations, blur); right-click = Settings.
- **Clipboard history** (`SUPER+SHIFT+V`) uses `cliphist` + `wl-clipboard`; Quickshell starts the watchers itself.

### Settings window (`SUPER+C`, or right-click the gear in the bar)

- **Mouse & touchpad** – speed, acceleration profile, natural scroll, left-handed, scroll speed,
  focus-follows-mouse (4 modes, floating-window behaviour, refocus on pointer events), pointer hide, tap-to-click etc., plus per-device overrides.
- **Displays** – drag-to-arrange canvas, resolution, refresh rate, scale, rotation, enable/disable,
  brightness. Changes apply live with a 15 s "keep / revert" safety.
- **Keyboard** – layouts, variant, XKB options, repeat rate/delay, NumLock.
- **Sound**, **Network** (nmcli), **Bluetooth**.
- **Keyring** – Secret Service status (any provider), lock/unlock, list of saved items, opens Seahorse.
- **Power & idle** – power profile, idle timers, plus: lid close action on battery / on AC / with an external monitor (nothing, lock, suspend, hibernate, shut down), docked mode (only the laptop screen turns off), lock on lid close, power-button action, automatic power profile, brightness limit on battery, low-battery warning and critical action. See "Power behaviour" below.
- **Wallpaper & theme** – wallpaper picker, slideshow (interval, random/ordered), accent swatches, "pick from current wallpaper" and an
  optional "follow the wallpaper" switch.
- **Widgets & effects** – show/hide stats, media and weather, weather city and units, night-light
  temperature, keep awake, animations and blur switches.
- **Notifications** – sound, quiet hours (scheduled do-not-disturb), per-app rules (silent / priority /
  quiet). The bell next to an app name in the notification panel cycles its rule.
- **Search box** (top of the sidebar) finds any setting by name or description and jumps to it.
- **Bar** – primary screen and a separate layout for other screens (or no bar there), auto colour, shape (islands / single bar / docked), position (top / bottom), workspace style (number + icons, icons only, numbers, dots), icon size, layout editor (drag to reorder, hide items, add dividers, move low-priority items into a "More" dropdown panel with the chevron button - the chevron appears in the bar only when the panel has something to show), per-app tray icon hiding (e.g. nm-applet, blueman), compact mode, auto-hide, floating margin, corner radius and opacity.
- **Shortcuts** – lists the keybinds of `~/.config/hypr/hyprland.conf` (search, record a key combo, edit, delete, add); edits are written to that file (previous one kept as `hyprland.conf.binds.bak`) and Hyprland reloads.
- **Date & time** – bar clock format (24/12-hour, seconds, short date and its format, custom Qt format) and system time zone / automatic sync via `timedatectl` (asks for polkit authorisation).
- **Appearance** – quick-settings tile editor (reorder / hide), theme (dark / light / auto by time), soft shadows, accent presets and custom colour, font family (installed Nerd Fonts) and size.
- **Default apps** – file manager, browser, editor, image/video/music/PDF viewer, email, archives (xdg-mime).
- **Window rules** – per-app class rules (always float/tile, open on workspace, pin, centre, opacity) written to `~/.config/hypr/qs-windowrules.conf`; press Apply to reload Hyprland. If you keep your own `hyprland.conf`, add `source = ~/.config/hypr/qs-windowrules.conf` (the installer creates the file).
- **Backup** – export `qs-settings.json` + `hyprland.conf` to a `.tar.gz`, or import one (optionally restoring `hyprland.conf`; old files are kept as `.bak`).
- **Developer** (only after Appearance → Developer mode): dependency self-check (which tools are missing and what stops working) and the Quickshell log (`qs log`) with an errors-only filter.
- **Diagnostics** on the Developer page also shows supervisor and portal events from
  the user journal and the Hyprland portal service status. Lock authentication errors
  appear in the Quickshell log. Review logs before sharing them.
- **Printers** – CUPS printers, default printer, test page, print queue.

Mechanism: values are applied live with `hyprctl keyword …` and saved to
`~/.config/hypr/qs-settings.json`; `qs-settings.conf` is generated from it and sourced last in
`hyprland.conf`, so it overrides the defaults above. Per-device overrides apply via `hyprctl reload`.
Delete both files to return to your original config.

## Reference

### Secrets, authentication and remote desktop

Secrets and authentication are DE-neutral and started from `hyprland.conf`; they are needed for Wi-Fi passwords, app
keyrings and password prompts: `gnome-keyring` (standalone Secret Service only), `nm-applet` (the NetworkManager secret agent)
and a polkit agent (`hyprpolkitagent`, or `lxqt-policykit` / `polkit-gnome` / `polkit-kde-agent-1`).

Remote desktop: `wayvnc` is started from `hyprland.conf` on `127.0.0.1:5900` only (nothing is exposed on the network) and
`openssh-server` provides the tunnel. Enable SSH with `sudo systemctl enable --now ssh`, then from another machine run
`ssh -L 5900:localhost:5900 user@laptop` and open a VNC client on `localhost:5900`. It only runs while you are logged in to Hyprland.

Settings > Shortcuts needs `python3` (it edits `hyprland.conf` through `quickshell/scripts/binds.py`).

### Known limits

- The file manager (`SUPER+N`) is [Strata](https://stratafiles.io/) at `~/.local/bin/strata`; `./install.sh --strata` installs it and makes it the default for folders (`inode/directory`).
- Auto-hide only reveals the bar from the top edge; popups opened from it stay until you click away.
- Brightness (slider, keys, scroll) needs `brightnessctl` and your user in the `video` group (`sudo usermod -aG video $USER`, then log out and in); without it changes fail with "Permission denied".
- Flameshot on Wayland needs `useGrimAdapter=true` in `~/.config/flameshot/flameshot.ini` (and `grim`) to capture without warnings.
- AppImages need FUSE 2 (`libfuse2t64` on Ubuntu 24.04+, `libfuse2` on older Debian/Ubuntu).
- Night light needs `hyprsunset`; the clipboard needs `cliphist`; weather needs network access to wttr.in.
- Animations/blur switches write `animations`/`decoration:blur` into `qs-settings.conf` only once toggled.

- Password unlock uses PAM `pam_unix` (`pam/password.conf`). Fingerprint unlock is
  optional: install `fprintd` and its `pam_fprintd` module, enroll with `fprintd-enroll`,
  then enable it under Appearance → Lock screen. Password unlock remains available.
- Cursor size is an env var in `hyprland.conf` (needs a restart), so it is not in Settings.
- `hyprland.conf` uses the Hyprland 0.53 syntax (`windowrule { match:… }`, `gesture =`).

### Look and feel

- Shared design tokens live in `Theme.qml` (spacing, radii, motion, colours); popups use `Card.qml`.
- Popups, launcher and cheat sheet fade/slide in; buttons fade on hover and shrink slightly on press; the
  workspace highlight slides. All motion is switched off by the **Animations** toggle.
- Surfaces carry a faint tint of the accent colour, so wallpaper-derived accents show everywhere.
- The right side of the bar is configurable: Settings → Bar → Layout (drag `≡` to reorder, eye to hide,
  dividers only show between visible items). **Compact** mode (Settings → Bar) shows icons only; values appear while hovering an item.
- Notifications: app-initial or app-icon badge, a progress bar when the text contains `NN%`
  (heuristic), slide-in toasts, at most 4 toasts with a "+N more" chip that opens the centre.
- Icons stay on the Nerd Font glyph set (no Material Symbols).
- **Light/dark**: Settings → Appearance → Theme (auto = light 07:00–19:00). The lock screen stays dark.
- **Shadows and highlight**: popups/panels have a soft shadow and a lit top edge (toggle: Appearance →
  Soft shadows). Popup windows reserve `Theme.shadowPad` of transparent margin for the shadow.
- **Blur**: `hypr/hyprland.conf` has a `layerrule` block (`match:namespace = ^qs-`, `blur`, `ignore_alpha`).
  If you do not use `--with-hypr`, copy that block into your own config. Needs blur enabled (Quick settings → Blur).
- **Mini media player**: click the track in the bar (or `SUPER+ALT+P`): art, seek bar, shuffle, player switch.
- **Dashboard** (`SUPER+D`, or right-click the launcher button in the bar): clock, weather, media,
  volume/brightness sliders, toggles, CPU/RAM and the latest notifications.
- **Notification centre**: inline reply (for apps that support it), cards slide out when dismissed,
  "Clear all" and per-app clear animate.
- **Bar style**: Settings → Bar. Workspaces visible on another monitor get an accent outline, the focused one
  the sliding highlight. Popups follow the bar (they open below a top bar and above a bottom bar).
  Not implemented: vertical bar and the notch/island shape.
- **Multi-monitor bars**: Settings → Bar → Screens picks the primary screen (default: first). Other screens get a
  secondary bar with its own layout (default: workspaces of that screen, clock and bell), or none if you turn it off.
  Use "Edit layout for" to switch between the two layouts.
- **Hover tooltips** on bar items (network, volume, battery with time left, stats, clock date, weather, Bluetooth devices…).
- **Auto colour** (Bar, off by default): the active-window pill is tinted with the dominant colour of the app icon
  (`scripts/accent.sh`, ImageMagick); apps whose icon cannot be read get a stable colour derived from the class name.
- **Quick-settings tiles** can be reordered/hidden in Settings → Appearance (a Theme tile was added).
- **Gestures**: scroll on empty bar space = volume, Shift+scroll or horizontal scroll = brightness.
  Volume/brightness items keep their own scroll behaviour.
- **Overview** (`SUPER+O`, `qs ipc call overview toggle`): a miniature of every workspace plus a free one; drag a window onto
  another workspace to move it, click to focus, middle-click to close. The side list shows all open windows with their workspace.
- **Notification history**: the notification centre has a Current/History switch; history keeps the last 300 notifications
  (survives restarts, stored in `~/.config/hypr/qs-history.json`) and is searchable. "Clear history" wipes it.
- **Lock screen**: Appearance → Lock screen sets clock size, 24 h, seconds, date, and media controls.
- **Power behaviour** (Settings → Power & idle): when "Handle the lid/power button in Quickshell" is on, Conf writes
  `bindl` entries to `qs-settings.conf` (`switch:on/off:Lid Switch`, `XF86PowerOff`) that call `qs ipc call power lid|button`,
  and Quickshell holds a `systemd-inhibit` lock (handle-lid-switch / handle-power-key) so logind does not act as well. Turning
  the switch off releases it. Docked = at least one monitor whose name is not eDP/LVDS/DSI; the laptop screen is disabled with
  `hyprctl keyword monitor <name>,disable` and restored with `hyprctl reload` on lid open or when the external monitor is
  unplugged (the undocked action then applies). If your lid switch has another name (`hyprctl devices`), edit the generated
  `bindl` lines' device name in `Conf.qml` (`buildConf`). Low-battery critical action waits 30 s and is cancelled by plugging in.

## Troubleshooting

| Symptom | What to check |
|---|---|
| Bar/panels do not appear | Run `qs` in a terminal: QML errors are printed there. Missing tools: Settings → Developer (self-check) |
| `qs` keeps crashing | `qs-supervise.sh` stops after 5 crashes in 60 s and sends a notification; run `qs` manually to see the error |
| Screen sharing shows nothing in a browser/meeting app | Check `systemctl --user status xdg-desktop-portal-hyprland.service` and install the portal packages. If the backend is failed, `~/.config/quickshell/scripts/portal-start.sh` imports the session environment and retries it. Restart the app afterwards. |
| Brightness changes fail with "Permission denied" | Add your user to the `video` group and log out and in |
| No Wi-Fi password prompts | `nm-applet`, a polkit agent and `gnome-keyring-daemon` must be running (started by `hyprland.conf`) |
| Installer warns about a package | Your release lacks that package name: install it manually or use `--build-quickshell` for Quickshell |

## License and contributing

Copyright (C) 2026 Luca Canessa (luca-c-xcv). Halcyon is free software under the
[GNU Affero General Public License v3.0](LICENSE): you may use, modify and redistribute it, and if you
distribute it or offer a modified version over a network you must make the corresponding source available under the same
license. See [CONTRIBUTING.md](CONTRIBUTING.md) to contribute.
