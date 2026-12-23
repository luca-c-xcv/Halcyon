# Installation

## Before you start

Halcyon needs a working Wayland-capable Linux system and Hyprland. The supplied configuration
uses Hyprland 0.53 syntax. The installer supports `pacman`, `dnf` and `apt-get`; package
availability varies by distribution and release. The project is developed on Ubuntu 26.04,
while other supported distributions have had less testing.

Review the installer before running it: `--all` installs system packages, can use `sudo`,
downloads upstream software, and may build Quickshell from source. It also installs Strata
and sets it as the default folder handler, can add your user to the `video` group, and
disables conflicting user services. Do not run the installer as root.

```bash
git clone https://github.com/luca-c-xcv/Halcyon.git
cd Halcyon
./install.sh --help
./install.sh --dry-run --all
./install.sh --all
```

After installation, log out and select Hyprland at your display manager. Group membership
changes also require a new login. If you already have a Hyprland session, `qs` can be run
in a terminal for debugging, but avoid running a second instance alongside the supervised one.

## Installer options

The installer always attempts to install missing Quickshell and portal configuration, even
without options. The remaining operations are opt-in:

| Option | Effect |
|---|---|
| `--all` | Select dependencies, Quickshell build if needed, font, wallpaper, Strata, Hyprland configuration and conflicting-service handling. |
| `--deps` | Install packages through the detected package manager. |
| `--build-quickshell` | Build and install Quickshell if `qs` is missing. Builds the release tag `v0.3.2`; set `QUICKSHELL_REF` to use another tag or branch. |
| `--font` | Install SauceCodePro Nerd Font under `~/.local/share/fonts`. Downloads the pinned release `v3.5.1` and checks its SHA-256 sum; set `NERD_FONTS_VERSION` to use another release (no checksum check). |
| `--wallpaper` | Generate a default wallpaper if it is missing and ImageMagick is available. |
| `--strata` | Run the upstream Strata installer if necessary and set the folder handler. Uses the installer from the pinned tag `v1.5.0`, verified by SHA-256; set `STRATA_REF` to use another tag or branch (no checksum check). The pinned installer still downloads the latest Strata release itself, which Halcyon cannot pin. |
| `--with-hypr` | Install missing `hyprland.conf` and `hypridle.conf`, and create generated configuration placeholders. |
| `--disable-services` | Disable installed user services for swaync, dunst, mako and waybar; warn if conflicting processes are running. |
| `--qt-theme` | Make qt6ct use a `halcyon` color scheme that follows the Halcyon accent and light/dark theme. Not part of `--all`. Writes `~/.config/qt6ct/colors/halcyon.conf` and sets `custom_palette` and `color_scheme_path` in `qt6ct.conf`, keeping a timestamped backup of the existing file. qt6ct is not installed by Halcyon, and the session must set `QT_QPA_PLATFORMTHEME=qt6ct`. |
| `--replace-configs` | Replace selected existing configurations after moving them to timestamped backups. |
| `--dry-run` | Print planned commands without performing them. |
| `-y`, `--yes` | Skip installer confirmation prompts. |

`--all` includes `--with-hypr`, but **does not overwrite existing configuration by default**.
If you retain your own configuration, merge the relevant startup commands, keybindings,
layer rule and generated `source` lines from `hypr/hyprland.conf`. Similarly, an existing
Quickshell directory is left untouched, so running the installer again is not automatically
an upgrade.

On Arch the installer uses an available AUR helper for Quickshell or tries the configured
package repositories; Fedora uses a COPR; on apt systems it can build from source. Core
package installation can fail when packages are unavailable in your release. Read the
reported failure rather than assuming a partial installation is complete.

Optional steps (dependencies, Quickshell build, font, wallpaper, Strata, service handling)
do not stop the installer when they fail: the remaining steps and the Quickshell and
portal configuration are still installed, and the installer lists the incomplete steps at
the end and exits with a non-zero status. Declining the `sudo` prompt skips the dependency
step and the Quickshell build, and is reported as skipped rather than failed. Failing to
install Hyprland itself, or refusing to overwrite an existing backup, still aborts
immediately.

## Dependencies and optional features

At minimum, expect Hyprland, Quickshell (`qs`), hypridle, swaybg, PipeWire/WirePlumber,
NetworkManager, BlueZ, UPower, brightnessctl, udisks2, a polkit agent and a Secret Service.
The UI also uses command-line helpers such as `pactl`, `jq`, `curl`, ImageMagick, Python 3,
`gdbus`, `xdg-utils`, `wl-clipboard` and `cliphist`. The Nerd Font supplies interface glyphs.

Additional integrations need their own tools: XDG Desktop Portal and its Hyprland and GTK
backends for screen sharing; `power-profiles-daemon` for profiles; `hyprsunset` for night
light; `grim` and Flameshot for screenshots; and CUPS for printing. The included
`hyprlock` package is a fallback, not the primary lock screen.

Use **Settings → Appearance → Developer mode**, then **Settings → Developer**, to inspect
the dependency self-check. It can also be run from the repository:

```bash
./quickshell/scripts/selfcheck.sh
```

For exact distribution-specific package lists, consult `install.sh`: it is the source of
truth and handles differences between package managers.

## Replacing configuration and rolling back

Back up customizations independently before replacing anything. Preview first:

```bash
./install.sh --dry-run --with-hypr --replace-configs
./install.sh --with-hypr --replace-configs
```

The installer replaces selected files or directories rather than merging them. Existing
targets are moved to `*.bak.<timestamp>`; generated Hyprland settings files are retained.
To restore a Quickshell backup, inspect the available names, move the installed directory
aside, and move the desired backup back. Substitute the actual suffix and make sure the
destination for the current directory does not already exist:

```bash
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
ls -ld "$cfg"/quickshell*
mv -- "$cfg/quickshell" "$cfg/quickshell.before-rollback"
mv -- "$cfg/quickshell.bak.TIMESTAMP" "$cfg/quickshell"
```

Use the same principle for individual Hyprland and portal files. Restoring a configuration
does not undo installed packages, service changes, group membership or the folder default.

[Home](https://github.com/luca-c-xcv/Halcyon/wiki/Home) · [Troubleshooting](https://github.com/luca-c-xcv/Halcyon/wiki/Troubleshooting)
