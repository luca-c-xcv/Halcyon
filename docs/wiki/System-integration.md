# System integration

Halcyon is the interface, not a replacement for the underlying system services. The
bundled Hyprland configuration starts the shell and several agents; if you keep a
different configuration, you must arrange the services you want to use.

## Session startup

The supplied `hyprland.conf` runs `portal-start.sh`, restores the wallpaper through
`wallpaper.sh`, launches Quickshell through `qs-supervise.sh`, and starts `hypridle`.
It also starts a Secret Service (see below), the first available configured polkit agent,
`nm-applet` and `blueman-applet`. These are standalone integrations; a GNOME or KDE
session is not required.

### Secret Service provider

`scripts/secret-service.sh start` runs at login and starts the provider chosen in
Settings > Keyring (`secrets.provider` in `qs-settings.json`): `auto`, `gnome-keyring`,
`kwallet` or `none`. `auto`, the default, uses the first installed of GNOME Keyring and
KDE Wallet; a provider that is chosen but not installed also falls back to that order;
`none` starts nothing, for use with a provider you run yourself. The same script writes
`org.freedesktop.impl.portal.Secret=<provider>` into
`~/.config/xdg-desktop-portal/hyprland-portals.conf` (removing it for `none`), so apps
that use the portal, such as Brave, talk to the same store as apps that use libsecret
directly. Without that line the portal may choose a different store than the one that
owns `org.freedesktop.secrets`.

Changes apply at the next login. Secrets already saved in another provider are not moved,
and the other provider is not disabled: a PAM module (`pam_kwallet5`, `pam_gnome_keyring`)
or D-Bus activation can still start it, so remove the PAM line yourself if you want only one.
Switching providers leaves apps such as browsers without their old stored keys until you
migrate them.

The supervisor restarts Quickshell after an abnormal exit. A clean exit ends supervision;
more than five crashes within 60 seconds causes it to stop and report the problem rather
than restart forever. If Quickshell crashed while the screen was locked, the compositor
keeps its crash screen (`allow_session_lock_restore` lets a new lock client take over), so
the supervisor asks the restarted Quickshell to lock again, retrying for about 20 seconds.
`Lock.qml` records the locked state in `$XDG_RUNTIME_DIR/halcyon-locked` through
`scripts/lock-state.sh`; the marker is removed on unlock and at logout. If the lock cannot
be restored, run `qs ipc call lock lock` or `hyprlock`. See [Troubleshooting](https://github.com/luca-c-xcv/Halcyon/wiki/Troubleshooting) for logs.

## Networking, Bluetooth and audio

NetworkManager manages network connections; `nm-applet` supplies a secret agent for Wi-Fi
password prompts. A polkit agent authorizes privileged operations, while a Secret Service
such as the standalone `gnome-keyring-daemon` stores credentials. These are separate
processes, so the shell can appear to work even when password prompts or secret storage
are unavailable.

BlueZ provides Bluetooth, and `blueman-applet` handles pairing prompts. The panel can show
the lowest reported battery of connected devices; support depends on the device and BlueZ.
Audio controls use PipeWire's PulseAudio compatibility through `pactl`, with WirePlumber
managing the session. `playerctl` and MPRIS provide media controls. The mixer can adjust
individual application streams.

## Screen sharing

Screen sharing uses PipeWire and XDG Desktop Portal, including the Hyprland backend and
the GTK backend for other portal functions. The installer copies
`xdg-desktop-portal/hyprland-portals.conf` only if no configuration exists, unless
replacement is explicitly requested. It sends the file chooser (Open and Save dialogs) to
Strata and falls back to GTK when Strata's portal is not installed; the Strata step
installs that portal.

At session startup, `portal-start.sh` imports the session environment into D-Bus/systemd.
If the Hyprland portal service is in a failed state, the script clears that state and
requests a restart. This is recovery, not a substitute for installing the portal packages.
Restart the browser or meeting application after fixing portal setup.

## Locking and idle

`Lock.qml` is the primary lock screen. Its password authentication uses the packaged PAM
configuration (`pam_unix`); optional fingerprint authentication requires `fprintd`, the
`pam_fprintd` module, an enrolled fingerprint and the option enabled in Appearance.
Password authentication remains available. The included `hypridle.conf` invokes
`qs ipc call lock lock`, waits for Quickshell to report the lock as secure, and falls back to
`hyprlock` if the IPC command fails or the lock is not confirmed within two seconds.

The bundled idle configuration requests a lock after five minutes, turns displays off
after six and suspends after 30. Settings can regenerate this file and restart hypridle
when the timers change. Before sleep it asks logind to lock the session; on wake it turns
displays back on.

## Lid, power button and battery

Settings → Power and idle can opt into Quickshell handling of lid and power-button
events. When enabled, generated Hyprland bindings call the shell's `power` IPC target,
and Quickshell uses a systemd inhibitor to prevent logind from handling the same events.
These controls are off by default; otherwise the system's normal configuration applies.

Separate lid actions are available for battery, AC and docked use. In docked mode the
internal screen can be disabled while an external monitor is present; it is restored on
lid open or external-monitor removal. A configured critical-battery action is delayed
30 seconds and canceled if power is connected. Hardware switch names vary: the generated
bindings assume `Lid Switch`, so inspect `hyprctl devices` if events do not arrive.

Brightness control requires `brightnessctl` and appropriate device permissions. The
installer attempts to add the user to the `video` group; re-login is needed. The Keep
awake control uses a Wayland idle inhibitor and does not change your permanent idle timers.

## Remote desktop and privacy

The bundled Hyprland config does **not** start a remote desktop service, and the installer
does not install `wayvnc`. `wayvnc` runs without authentication unless you configure it, so
anything that can reach its port can view and control your screen, including other local
users, even when it is bound to `127.0.0.1`. To use it, install `wayvnc`, set a password
or TLS in `~/.config/wayvnc/config`, and add `exec-once = wayvnc 127.0.0.1 5900` to your
Hyprland config (a commented line is included in `hypr/hyprland.conf`). To reach it from
a trusted remote machine, configure SSH on the desktop and use a tunnel:

```bash
ssh -L 5900:localhost:5900 user@desktop
```

Connect the VNC client on the remote machine to `localhost:5900`.

Weather requests use wttr.in and require network access. Notification history and clipboard
history can contain private information; consider this before sharing configuration,
archives or logs. Camera/microphone indicators are conveniences, not a security guarantee.

[Home](https://github.com/luca-c-xcv/Halcyon/wiki/Home) · [Troubleshooting](https://github.com/luca-c-xcv/Halcyon/wiki/Troubleshooting)
