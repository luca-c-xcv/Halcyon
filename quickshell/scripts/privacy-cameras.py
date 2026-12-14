#!/usr/bin/env python3
"""List processes with an open video device."""

import os
import json
import sys
import time
from pathlib import Path


def camera_apps(proc_root=Path("/proc")):
    apps = set()
    for process in proc_root.iterdir():
        if not process.name.isdecimal():
            continue
        try:
            with os.scandir(process / "fd") as fds:
                for fd in fds:
                    try:
                        target = os.readlink(fd.path)
                    except (FileNotFoundError, PermissionError, ProcessLookupError):
                        continue
                    if "/dev/video" in target:
                        name = (process / "comm").read_text().strip()
                        if name and name not in ("pipewire", "wireplumber"):
                            apps.add(name)
                        break
        except (FileNotFoundError, PermissionError, ProcessLookupError, NotADirectoryError):
            continue
    return sorted(apps)


if __name__ == "__main__":
    if sys.argv[1:] == ["--watch"]:
        while True:
            print(json.dumps(camera_apps()), flush=True)
            time.sleep(3)
    elif not sys.argv[1:]:
        for app in camera_apps():
            print(f"cam\t{app}")
    else:
        raise SystemExit("Usage: privacy-cameras.py [--watch]")
