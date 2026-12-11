#!/usr/bin/env python3
"""Adjust Hyprland workspace gaps without changing the saved defaults."""

import fcntl
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile


def hyprctl(*args):
    result = subprocess.run(["hyprctl", *args], capture_output=True, text=True, check=True)
    return result.stdout.strip()


def query(*args):
    return json.loads(hyprctl("-j", *args))


def set_rule(selector, values):
    parts = [selector]
    for kind in ("in", "out"):
        if kind in values:
            parts.append("gaps" + kind + ":" + " ".join(map(str, values[kind])))
    result = hyprctl("keyword", "workspace", ", ".join(parts))
    if result != "ok":
        raise RuntimeError("Hyprland rejected workspace gap update: " + result)


def selector_for(workspace):
    if workspace["id"] > 0:
        return str(workspace["id"])
    name = workspace["name"]
    if not name or any(c in name for c in ",\n\r"):
        raise ValueError("Unsupported workspace name")
    return name if name.startswith("special:") else "name:" + name


def initial_gap(selector, kind):
    field = "gapsIn" if kind == "in" else "gapsOut"
    for rule in reversed(query("workspacerules")):
        if rule.get("workspaceString") == selector and field in rule:
            return rule[field]
    return [int(value) for value in query("getoption", "general:gaps_" + kind)["custom"].split()]


def store(path, state):
    fd, temp = tempfile.mkstemp(prefix=".workspace-gaps-", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as file:
            json.dump(state, file)
        os.replace(temp, path)
    finally:
        if os.path.exists(temp):
            os.unlink(temp)


def main(args):
    if args != ["restore"]:
        if (len(args) not in (2, 3) or args[0] not in ("in", "out")
                or args[1] not in ("increase", "decrease")):
            raise ValueError("Usage: workspace-gaps.py restore | in|out increase|decrease [pixels]")
        step = int(args[2]) if len(args) == 3 else 5
        if step <= 0:
            raise ValueError("Gap adjustment must be a positive number of pixels")
    runtime = os.environ.get("XDG_RUNTIME_DIR")
    signature = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    if not runtime or not signature:
        raise RuntimeError("Hyprland session runtime is unavailable")
    suffix = hashlib.sha256(signature.encode()).hexdigest()[:24]
    path = Path(runtime) / ("halcyon-workspace-gaps-" + suffix + ".json")
    with open(str(path) + ".lock", "a", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        state = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
        if args == ["restore"]:
            for selector, values in state.items():
                set_rule(selector, values)
            return
        kind, direction = args[:2]
        selector = selector_for(query("activeworkspace"))
        values = state.get(selector, {})
        current = values[kind] if kind in values else initial_gap(selector, kind)
        if len(current) != 4 or any(not isinstance(v, int) or v < 0 for v in current):
            raise ValueError("Invalid Hyprland gap values")
        delta = step if direction == "increase" else -step
        values[kind] = [max(0, v + delta) for v in current]
        set_rule(selector, values)
        state[selector] = values
        store(path, state)


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except (OSError, ValueError, KeyError, TypeError, RuntimeError, subprocess.SubprocessError) as error:
        message = "Workspace gaps: " + str(error)
        print(message, file=sys.stderr)
        try:
            subprocess.run(["notify-send", "-a", "Halcyon", "Workspace gaps", message],
                           check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except OSError:
            pass
        sys.exit(1)
