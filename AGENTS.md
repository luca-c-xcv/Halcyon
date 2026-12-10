# Agent instructions

## Commit messages

- Follow `CONTRIBUTING.md` and the `.githooks/commit-msg` hook.
- Use a `<type>: <summary>` subject of at most 50 characters. The type starts
  with a lowercase letter and contains only lowercase letters, digits or
  hyphens; write the summary as a short imperative, for example
  `fix: handle missing portal`.
- Keep body and trailer lines at most 80 characters. Keep commits focused on
  one logical change.
- When a relevant issue exists, reference it in both the commit message and
  pull request description, for example `Refs #123`.
- Sign commits with a GitHub-supported signing key, for example with
  `git commit -S`.

## Documentation

- Keep `README.md` short and welcoming: describe the project, main features,
  essential requirements, installation and first steps. Update it when changes
  affect those essentials, including dependencies and installer behavior.
- When changing user-visible behavior, configuration, commands or
  architecture, update the relevant detailed documentation as part of the
  change. Verify instructions against the implementation; include important
  prerequisites, side effects and limitations.
- If the local `wiki/` directory exists, update its relevant pages as well.
  It is a locally excluded working copy, not a published GitHub Wiki; do not
  force-add it, assume it exists in other clones, or link to it from the
  public README.
- Keep tracked documentation and `install.sh` consistent. Do not remove
  essential public instructions merely because a local wiki page covers them.
