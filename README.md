<div align="center">

# Halcyon

**A customizable Wayland desktop shell for Hyprland, powered by Quickshell.**

[![License: AGPL v3](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)
[![Checks](https://github.com/luca-c-xcv/Halcyon/actions/workflows/checks.yml/badge.svg)](https://github.com/luca-c-xcv/Halcyon/actions/workflows/checks.yml)
![Hyprland](https://img.shields.io/badge/Hyprland-0.53%2B-58e1ff)
![Quickshell](https://img.shields.io/badge/Quickshell-QML%20%2F%20Qt%206-41cd52)

![Halcyon desktop](docs/screenshot.png)

</div>

Halcyon brings the bar, launcher, notifications, lock screen and settings together in one
desktop-environment-neutral shell. It runs on Hyprland; bring your own applications.

## Highlights

- **A complete shell:** workspaces, launcher, dashboard, clipboard, notifications, media and quick settings.
- **Make it yours:** configure displays, input, shortcuts, wallpaper, themes, power and bar layouts.
- **Desktop integration:** Wi-Fi, Bluetooth, audio, screen sharing and secrets through standalone Linux services.
- **Laptop-ready:** brightness, battery, idle, lid and power-button controls.

## Get started

The installer supports Arch, Fedora and recent Ubuntu/Debian releases. Halcyon is developed
and used daily on Ubuntu 26.04; other distributions are less tested. The bundled Hyprland
configuration uses Hyprland 0.53 syntax.

```bash
git clone https://github.com/luca-c-xcv/Halcyon.git
cd Halcyon
./install.sh --dry-run --all  # review changes first
./install.sh --all
```

`--all` installs dependencies, Quickshell, a font, wallpaper, Strata file manager and the
bundled configuration, and disables conflicting user services. It may use `sudo`, download
upstream software and build Quickshell. Existing configurations are preserved by default;
if you already have Hyprland or Quickshell configuration, integrate it yourself or review
`./install.sh --help` before using `--replace-configs`. Then log out and select Hyprland.

## First steps

| Shortcut | Action |
|---|---|
| `Super + Space` | Open the launcher |
| `Super + C` | Open settings |
| `Super + S` | Open quick settings |
| `Super + D` | Open the dashboard |
| `Super + O` | Open the workspace overview |
| `Super + Alt + H` | Search loaded keybindings |

These are the bundled Hyprland bindings; existing configurations may differ. If the shell
doesn't start, run `qs` in a Hyprland terminal to see errors. Enable **Appearance → Developer
mode** in Settings for dependency checks and diagnostics.

## Contributing & license

Contributions are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md). Halcyon is licensed under
the [GNU AGPL v3](LICENSE).
