# Architecture and development

## Source layout

The repository is the source of truth; installed copies under the user's configuration
directory are runtime files, not a live link to the checkout.

```text
install.sh                   Installer and distribution package mappings
hypr/                        Hyprland and hypridle configuration
quickshell/shell.qml         Shell root, component wiring and IPC handlers
quickshell/*.qml             Panels, settings pages, services and reusable controls
quickshell/qmldir            QML component and singleton registration
quickshell/scripts/          Integration, diagnostics and configuration helpers
quickshell/pam/              Lock-screen PAM configuration
xdg-desktop-portal/          Portal backend selection
tests/                       Python unittest regression tests
.github/workflows/checks.yml CI checks
```

The installer copies Quickshell and portal configuration into `$XDG_CONFIG_HOME` (default
`~/.config`); `--with-hypr` selects the Hyprland files. Existing targets are preserved
unless `--replace-configs` is explicitly supplied. Editing this checkout alone does not
change the running installed shell.

## Shell composition

`shell.qml` is the composition root. It creates the lock screen, notification hub,
launcher, popups, dashboard, mixer and power manager; it lazily loads the settings
window. A `Variants` instance creates bars for Quickshell screens, using `Conf` to decide
which is primary and whether secondary bars are visible. A small background layer surface
hosts the idle inhibitor.

The root exposes IPC handlers such as `settings`, `launcher`, `overview`, `power` and
`notifications`. Hyprland keybindings call those handlers with `qs ipc call`; the
handlers then update component state or dispatch actions. `qs ipc show` reports the
available interface in a running session.

`qmldir` registers QML types and singletons. Shared singletons include `Conf` for stored
configuration, `Theme` for visual tokens, `Ui` for shared runtime state, and services for
weather, statistics and devices. The notification hub is shared between the bar,
notification center, popups and dashboard. UI components invoke helper scripts or system
commands for integrations rather than embedding all backend logic in QML.

Camera activity is sampled every three seconds by a persistent Python process that scans
accessible process file descriptors. It cannot identify processes whose descriptors the
user cannot read and is not a security guarantee. Microphone activity uses `pactl`
events, with a periodic refresh. NetworkManager and UDisks changes are monitored with
`gdbus`; the network status helper reads cached Wi-Fi results without requesting a scan.
Normal NetworkManager scanning and manual rescan controls remain available.

Network, removable-device and microphone monitors retry after failures; they poll every
five, four and three seconds respectively while the monitor is down, and every minute
while it is running to recover from missed events. The camera worker restarts after a
failure. These integrations require `gdbus`, Python 3, `pactl`, `jq` and their underlying
system services; failures are reported in the Quickshell log. Statistics sample every
two seconds only while a statistics widget or the dashboard is visible; CPU and network
rates need a second sample after sampling resumes. Weather refreshes periodically and
when its city or units change, not when unrelated settings are edited.

## Configuration lifecycle

`Conf.qml` loads `qs-settings.json` from the Hyprland configuration directory and merges
stored values with defaults. Mutations notify QML bindings and schedule writes; a short
timer batches JSON and generated Hyprland configuration writes. Generated
`qs-settings.conf` and `qs-windowrules.conf` are sourced by the supplied Hyprland config.
Idle timer changes use a separate delayed write to `hypridle.conf` and restart hypridle.
Default gaps are stored in the same settings files only after the user changes them.
Workspace gap shortcuts use `workspace-gaps.py` and Hyprland workspace rules; their
state is stored in the session runtime directory and replayed on configuration reload
by the shell. The runtime state is scoped to the Hyprland instance.

Some changes are also applied live using `hyprctl`; this is distinct from persistence.
The loader reports invalid JSON as a storage error and blocks saves to avoid destroying
the stored data. Treat generated files as output, not as the authoritative source for
settings edited by the UI.

## Working on Halcyon

Follow [CONTRIBUTING.md](https://github.com/luca-c-xcv/Halcyon/blob/main/CONTRIBUTING.md). In particular, register new QML types in
`quickshell/qmldir`, keep the desktop independent of GNOME and KDE, and test changes in a
real Hyprland session. When deploying changes locally, understand the installer's
preserve-by-default and backup behavior before selecting `--replace-configs`.

The CI workflow runs shell syntax checks, ShellCheck at error severity, an installer dry
run, Python unit tests, and QML syntax checks. Useful local commands include:

```bash
bash -n install.sh
for f in quickshell/scripts/*.sh; do bash -n "$f"; done
shellcheck -S error install.sh quickshell/scripts/*.sh
./install.sh --dry-run --yes --all --with-hypr
python3 -m unittest discover -s tests
```

The QML check uses the Qt 6 `qmllint` executable; the CI workflow filters for hard errors
because Quickshell-specific types may not be known to the standalone linter. Syntax and
unit checks do not replace testing behavior, display handling or authentication in a real
session. The repository hooks can be enabled with `git config core.hooksPath .githooks`;
see the contributor guide for hook requirements.

[Home](https://github.com/luca-c-xcv/Halcyon/wiki/Home)
