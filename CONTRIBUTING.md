# Contributing to Halcyon

Thanks for your interest. Halcyon is licensed under the [GNU AGPL v3](LICENSE).

## Workflow

1. For anything non-trivial, open an issue first describing what you want to change and why.
2. Fork, make your change on a branch, and open a pull request that references the issue.

## Making a change

- The repository is the source of truth: it mirrors `~/.config`. Edit files in `quickshell/` and
  `hypr/`, then run `./install.sh` (or copy them) to your `~/.config` to test.
- Register every new QML type in `quickshell/qmldir`.
- Test in a real Hyprland session; run `qs` in a terminal (or `qs log`) and check there are no errors.
- Keep the installer and README in sync: new tools go in `install.sh` and in the README requirements.
- Keep the setup desktop-neutral: no hard dependency on GNOME, KDE or any other desktop environment.
- Keep commits small, with one fix or feature each and a short, imperative message.

## License of contributions

By submitting a contribution you agree that it is licensed under the AGPL-3.0, the same as the project.
