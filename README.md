# Halcyon

**A complete, desktop-environment-neutral Wayland desktop built on [Hyprland](https://hyprland.org) and [Quickshell](https://quickshell.org).**

Halcyon replaces the usual pile of waybar / swaync / wofi / i3 helper scripts with a single
Quickshell shell, and adds a full **Settings window** so you rarely need to edit config files.
It does not depend on GNOME or KDE: secrets, authentication and networking are handled by
standalone components.

![Halcyon desktop](docs/screenshot.png)

## Contents

1. [About](#1-about)
2. [Requirements](#2-requirements)
3. [Installation](#3-installation)
4. [Usage](#4-usage) (keymap, bar, settings)
5. [Reference](#5-reference) (known limits, design notes)

## 1. About

What you get:

- **Bar** with workspaces and window icons, media, system stats, weather, clock, network, Bluetooth,
  volume, battery, tray and a configurable "More" overflow menu.
- **Launcher**, **dashboard**, **overview**, **notification centre** (with history), **quick settings**,
  **clipboard history**, **volume mixer**, **wallpaper picker**, OSDs and a **lock screen**.
- **Settings window**: mouse/touchpad, displays, keyboard, sound, Wi-Fi, Bluetooth, power & idle,
  keyring, shortcuts editor, date & time, wallpaper & theme, window rules, backup and more.
- **Generic keyring and Wi-Fi secrets**: `gnome-keyring` used only as a standalone Secret Service,
  `nm-applet` as the NetworkManager secret agent and a polkit agent, all started from `hyprland.conf`.
- **Laptop-aware power handling**: lid, docking and external-monitor behaviour, idle/lock/suspend.
- **Optional remote desktop** with `wayvnc`, reachable only through an SSH tunnel.

Your Hyprland `.conf` and keymap are kept; only the pieces that used other bars/launchers now call Quickshell.

> **Status:** developed and used daily on Ubuntu 26.04 (ThinkPad T590). Other distros are
> supported by the installer but less tested. If something fails on first start, run `qs` in a
> terminal: errors are printed there.

## 2. Requirements

Halcyon needs Hyprland and Quickshell plus the tools below. Everything is in the distro
repositories except where noted.

| Group | Packages (upstream names) |
|---|---|
| Compositor / shell | `hyprland hyprlock hypridle quickshell swaybg` |
| Audio | `pipewire wireplumber pactl` (PulseAudio compatibility), `pavucontrol`, `playerctl`, `sound-theme-freedesktop` |
| Network / Bluetooth | `networkmanager nm-applet`, `bluez blueman` |
| Secrets / auth | `gnome-keyring` (Secret Service only), a polkit agent (`hyprpolkitagent`, `polkit-gnome`, ...), `polkit` (`pkexec`) |
| Power / hardware | `upower power-profiles-daemon brightnessctl udisks2` |
| Utilities | `jq curl imagemagick unzip fontconfig git python3 glib2` (`gdbus`) `xdg-utils libnotify` |
| Clipboard / screenshots | `wl-clipboard cliphist grim flameshot wofi` |
| Screen sharing | `xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk pipewire wireplumber` |
| Printing | `cups system-config-printer` |
| Night light | `hyprsunset` |
| Remote desktop | `wayvnc openssh-server` |
| Font | *SauceCodePro Nerd Font Propo* (the installer downloads it) |
| Optional | `plocate` (launcher file search), `terminator` (second-terminal bind), `seahorse` (keyring browser) |

### Install the requirements by hand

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
Quickshell is not packaged for apt: build it from source (see below, or `./install.sh --build-quickshell`).
`libpam-gnome-keyring` unlocks the keyring with your login password.

Brightness control needs your user in the `video` group:
`sudo usermod -aG video $USER`, then log out and in.

Screen sharing uses XDG Desktop Portal. The installer installs the Hyprland backend and
selects it for `ScreenCast` and `Screenshot`; browser and meeting apps must be restarted
after installation so they use the portal.

## 3. Installation

### Option A: with the installer (recommended)

```bash
git clone <this repository> Halcyon && cd Halcyon
./install.sh --dry-run --all     # preview what would change
./install.sh --all               # dependencies + font + wallpaper + configs
```

Then log out and pick **Hyprland** in your display manager (or run `qs` in a running session).

| Option | Effect |
|---|---|
| `--all` | deps + font + wallpaper + Hyprland configs + disables conflicting notification daemons |
| `--deps` | install dependencies with pacman / dnf / apt (uses `sudo`) |
| `--build-quickshell` | build and install Quickshell from source (use when no package exists) |
| `--font` | install SauceCodePro Nerd Font into `~/.local/share/fonts` |
| `--wallpaper` | generate a default wallpaper if missing |
| `--with-hypr` | install `hypr/hyprland.conf`, `hypridle.conf` (the old `hyprland.conf` is backed up) |
| `--disable-services` | disable swaync/dunst/mako user services (they conflict with Quickshell) |
| `--dry-run`, `-y`, `-h` | preview, no confirmation, help |

With no option the script only copies the Quickshell config. Replaced files are kept as `*.bak.<timestamp>`.

### Option B: by hand

1. Install the [requirements](#install-the-requirements-by-hand) for your distro.
2. Install Quickshell (`quickshell` package, or build from source:
   `git clone https://github.com/quickshell-mirror/quickshell && cd quickshell &&
   cmake -GNinja -B build -DCMAKE_BUILD_TYPE=Release -DCRASH_REPORTER=OFF && cmake --build build &&
   sudo cmake --install build`; the build needs the Qt 6 development packages, PAM and PipeWire headers).
3. Copy the configuration:
   ```bash
   mkdir -p ~/.config/quickshell ~/.config/hypr
   cp -r quickshell/. ~/.config/quickshell/
   cp -n hypr/hypridle.conf ~/.config/hypr/
   cp -b hypr/hyprland.conf ~/.config/hypr/      # or merge it into your own file
   touch ~/.config/hypr/qs-windowrules.conf
   ```
4. Install the *SauceCodePro Nerd Font* (`SourceCodePro.zip` from the
   [Nerd Fonts releases](https://github.com/ryanoasis/nerd-fonts/releases)) into `~/.local/share/fonts` and run `fc-cache -f`.
5. Add your user to the `video` group, log out and start Hyprland.

### Repository layout

The repository mirrors `~/.config`; the repo is the source of truth and `install.sh` copies each folder to its place:

```
Halcyon/
├── install.sh            installer (run from here)
├── README.md             this documentation
├── quickshell/           -> ~/.config/quickshell/
│   ├── shell.qml, *.qml, qmldir
│   ├── scripts/          helper shell/python scripts
│   └── pam/              lock-screen PAM config
└── hypr/                 -> ~/.config/hypr/
    ├── hyprland.conf
    └── hypridle.conf
```

Installed files:

| What | Where |
|---|---|
| Quickshell config | `~/.config/quickshell/` (from `quickshell/`: `shell.qml` + components, `pam/`, `scripts/`) |
| Hyprland config | `~/.config/hypr/hyprland.conf` (backup kept as `.bak.<timestamp>`) |
| Generated settings | `~/.config/hypr/qs-settings.{json,conf}` (sourced at the end of `hyprland.conf`) |
| Idle config | `~/.config/hypr/hypridle.conf` (rewritten by the Power page) |

## 4. Usage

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
| autostart | swaybg, swaync, waybar | wallpaper script, `qs`, `hypridle` |

New binds (previously unused): `SUPER+S` quick settings, `SUPER+SHIFT+N` notification centre,
`SUPER+ALT+N` do-not-disturb, `SUPER+SHIFT+ALT+N` clear notifications, `SUPER+ALT+W` wallpaper picker,
`SUPER+ALT+V` clipboard history, `SUPER+ALT+M` volume mixer, `SUPER+ALT+K` keep awake,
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
- **Clipboard history** (`SUPER+ALT+V`) uses `cliphist` + `wl-clipboard`; Quickshell starts the watchers itself.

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
- **Printers** – CUPS printers, default printer, test page, print queue.

Mechanism: values are applied live with `hyprctl keyword …` and saved to
`~/.config/hypr/qs-settings.json`; `qs-settings.conf` is generated from it and sourced last in
`hyprland.conf`, so it overrides the defaults above. Per-device overrides apply via `hyprctl reload`.
Delete both files to return to your original config.

## 5. Reference

### Secrets, authentication and remote desktop

Secrets and authentication are DE-neutral and started from `hyprland.conf`; they are needed for Wi-Fi passwords, app
keyrings and password prompts: `gnome-keyring` (standalone Secret Service only), `nm-applet` (the NetworkManager secret agent)
and a polkit agent (`hyprpolkitagent`, or `lxqt-policykit` / `polkit-gnome` / `polkit-kde-agent-1`).

Remote desktop: `wayvnc` is started from `hyprland.conf` on `127.0.0.1:5900` only (nothing is exposed on the network) and
`openssh-server` provides the tunnel. Enable SSH with `sudo systemctl enable --now ssh`, then from another machine run
`ssh -L 5900:localhost:5900 user@laptop` and open a VNC client on `localhost:5900`. It only runs while you are logged in to Hyprland.

Settings > Shortcuts needs `python3` (it edits `hyprland.conf` through `quickshell/scripts/binds.py`).

### License and contributing

Copyright (C) 2026 Luca Canessa (luca-c-xcv). Halcyon is free software under the
[GNU Affero General Public License v3.0](LICENSE): you may use, modify and redistribute it, and if you
distribute it or offer a modified version over a network you must make the corresponding source available under the same
license. See [CONTRIBUTING.md](CONTRIBUTING.md) to contribute.

### Known limits

- The file manager (`SUPER+N`) is `~/.local/bin/strata`.
- Auto-hide only reveals the bar from the top edge; popups opened from it stay until you click away.
- Brightness (slider, keys, scroll) needs `brightnessctl` and your user in the `video` group (`sudo usermod -aG video $USER`, then log out and in); without it changes fail with "Permission denied".
- Flameshot on Wayland needs `useGrimAdapter=true` in `~/.config/flameshot/flameshot.ini` (and `grim`) to capture without warnings.
- AppImages need FUSE 2 (`libfuse2t64` on Ubuntu 24.04+, `libfuse2` on older Debian/Ubuntu).
- Night light needs `hyprsunset`; the clipboard needs `cliphist`; weather needs network access to wttr.in.
- Animations/blur switches write `animations`/`decoration:blur` into `qs-settings.conf` only once toggled.

- Unlock uses PAM `pam_unix` (`pam/password.conf`); fingerprint is not supported.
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
