# Troubleshooting

Start with the exact error and the component involved. In an active Hyprland session,
enable **Settings → Appearance → Developer mode**, then open **Settings → Developer** for
the dependency self-check, Quickshell log and portal/supervisor diagnostics. Review logs
for private information before sharing them.

## Shell or panels do not appear

1. Check that you are in a Hyprland session and that your configuration actually starts
   Halcyon. Existing configs are preserved by the installer and may not include autostart.
2. Check for an existing shell before starting another instance. If the shell is not
   running, launch `qs` in a terminal and read QML errors.
3. Check installed dependencies with `~/.config/quickshell/scripts/selfcheck.sh` (adjust
   the path if you use `XDG_CONFIG_HOME`).
4. If the bar is merely hidden, try `qs ipc call bar toggle` or the configured shortcut.

The supervisor stops after **more than five** crashes within 60 seconds. Its user-journal
messages and portal events can be inspected with:

```bash
journalctl --user --no-pager -n 100 -t halcyon-supervisor -t halcyon-portal
qs log
```

The diagnostics script also reports the portal service status:

```bash
"${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/scripts/diagnostics.sh"
```

## Screen sharing fails

Check that PipeWire and the XDG Desktop Portal packages, especially the Hyprland backend,
are installed. Inspect the service and its log:

```bash
systemctl --user --no-pager status xdg-desktop-portal-hyprland.service
journalctl --user --no-pager -u xdg-desktop-portal-hyprland.service -n 100
```

The bundled session starts `portal-start.sh` to import the environment and recover a
failed backend. Verify that your own Hyprland configuration does the equivalent if you
did not install the bundled one. Restart the affected application after recovery.

## Wi-Fi, sound or hardware controls fail

- **Wi-Fi password prompts:** check NetworkManager, `nm-applet`, the polkit agent and the
  Secret Service. A running panel alone does not ensure these agents are present.
- **Audio:** check PipeWire, WirePlumber and `pactl`; inspect the selected output and
  per-application stream in the mixer.
- **Bluetooth:** check BlueZ and `blueman-applet`, especially for pairing prompts.
- **Brightness permission denied:** check `brightnessctl` and device permissions. The
  installer may add the user to `video`; log out and back in for group changes to apply.
- **Lid events ignored:** check whether Quickshell handling is enabled and compare the
  hardware name reported by `hyprctl devices` with the generated `Lid Switch` bindings.

## Settings do not persist

Inspect the storage error shown by the UI and the Quickshell log. The source of truth is
`$XDG_CONFIG_HOME/hypr/qs-settings.json` (default `~/.config/hypr/qs-settings.json`).
Invalid JSON prevents writes so the file is not silently replaced. Save a copy before
repairing or resetting it. Ensure your `hyprland.conf` sources `qs-settings.conf` and
`qs-windowrules.conf` if using a custom configuration.

If a display change makes a screen unusable, wait for the 15-second confirmation timeout
to revert it. If replacing configuration caused the problem, restore a timestamped backup
as described in [Installation](https://github.com/luca-c-xcv/Halcyon/wiki/Installation).

## Other limitations

- The bundled config uses Hyprland 0.53 syntax; older releases may reject its rules.
- Some inherited shortcuts refer to scripts or applications not supplied by this repo.
- Night light requires `hyprsunset`; clipboard history requires `cliphist` and
  `wl-clipboard`; weather needs access to wttr.in.
- Flameshot on Wayland may need `useGrimAdapter=true` (and `disabledGrimWarning=true`) in
  `~/.config/flameshot/flameshot.ini` and the `grim` package. Quickshell writes a
  `flameshot-span` rule to `qs-settings.conf` that stretches the capture overlay over all
  screens; it is regenerated, and Hyprland reloaded, when the screen layout changes. If the
  overlay still covers one monitor, make sure `hyprland.conf` sources `qs-settings.conf`.
- Some AppImages need FUSE 2. Package names depend on the distribution.
- Cursor size is set through environment variables in the Hyprland config and requires
  a session restart. Vertical bar layout is not implemented.

[Home](https://github.com/luca-c-xcv/Halcyon/wiki/Home) · [Installation](https://github.com/luca-c-xcv/Halcyon/wiki/Installation)
