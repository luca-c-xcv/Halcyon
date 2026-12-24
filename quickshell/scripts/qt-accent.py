#!/usr/bin/env python3
"""Keep the qt6ct "halcyon" color scheme in line with the Halcyon accent and light/dark mode.

    qt-accent.py [--mode dark|light] [#rrggbb]          regenerate the scheme; does nothing unless
                                                        it was set up
    qt-accent.py --setup [--mode dark|light] [#rrggbb]  write the scheme and select it in qt6ct.conf

Without a color or mode they are read from qs-settings.json. Surfaces follow Theme.qml: a neutral
gray with a 6% tint of the accent.
"""

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time

TINT = 0.06
DEFAULT_ACCENT = "#8ab4f8"
COLOR = re.compile(r"#[0-9a-fA-F]{6}")


def config_home():
    return Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")


def scheme_path():
    return config_home() / "qt6ct/colors/halcyon.conf"


def qt6ct_conf():
    return config_home() / "qt6ct/qt6ct.conf"


def saved_settings():
    try:
        data = json.loads((config_home() / "hypr/qs-settings.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def saved_accent():
    accent = saved_settings().get("accent")
    return accent if isinstance(accent, str) and COLOR.fullmatch(accent) else DEFAULT_ACCENT


def saved_light():
    """Same rule as Theme.qml: "auto" is light from 07:00 to 19:00."""
    ui = saved_settings().get("ui")
    theme = ui.get("theme") if isinstance(ui, dict) else None
    return theme == "light" or (theme == "auto" and 7 <= time.localtime().tm_hour < 19)


def gray(value):
    return "#ff{0:02x}{0:02x}{0:02x}".format(value)


def tinted(base, accent):
    return "#ff" + "".join("{:02x}".format(round(base * (1 - TINT) + c * TINT)) for c in accent)


def mixed(accent, target, amount):
    return "#ff" + "".join("{:02x}".format(round(c + (target - c) * amount)) for c in accent)


def palette(accent_hex, disabled, light):
    accent = tuple(int(accent_hex[i:i + 2], 16) for i in (1, 3, 5))
    accent_color = "#ff" + accent_hex[1:].lower()
    if light:
        text = "#ff9aa0a6" if disabled else "#ff1f1f23"
        placeholder = "#ff9aa0a6" if disabled else "#ff5f6368"
        tooltip_text = "#ff5f6368" if disabled else "#ff1f1f23"
        window, button, base, alternate = tinted(250, accent), tinted(236, accent), tinted(255, accent), tinted(243, accent)
        shades = [tinted(255, accent), tinted(246, accent), tinted(170, accent), tinted(205, accent)]
        highlight = tinted(205, accent) if disabled else accent_color
        link = gray(0x9a) if disabled else mixed(accent, 0, 0.25)
        visited = gray(0x9a) if disabled else mixed(accent, 0, 0.5)
    else:
        text = gray(0x70 if disabled else 0xe0)
        placeholder = gray(0x70 if disabled else 0x9e)
        tooltip_text = gray(0x9e if disabled else 0xe0)
        window, button, base, alternate = tinted(12, accent), tinted(26, accent), tinted(8, accent), tinted(17, accent)
        shades = [tinted(53, accent), tinted(36, accent), tinted(4, accent), tinted(30, accent)]
        highlight = tinted(53, accent) if disabled else accent_color
        link = gray(0x70) if disabled else accent_color
        visited = gray(0x70) if disabled else mixed(accent, 255, 0.3)
    highlighted_text = gray(0x9e) if disabled else gray(0x10)
    # Qt palette role order: WindowText, Button, Light, Midlight, Dark, Mid, Text, BrightText,
    # ButtonText, Base, Window, Shadow, Highlight, HighlightedText, Link, LinkVisited,
    # AlternateBase, ToolTipBase, ToolTipText, PlaceholderText, Accent
    return ", ".join([
        text, button, *shades, text, gray(0xff), text, base, window, gray(0), highlight,
        highlighted_text, link, visited, alternate, button, tooltip_text, placeholder, highlight,
    ])


def scheme_text(accent, light):
    return ("[ColorScheme]\n"
            "active_colors={}\n"
            "disabled_colors={}\n"
            "inactive_colors={}\n").format(palette(accent, False, light), palette(accent, True, light),
                                          palette(accent, False, light))


def write_atomic(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(text, encoding="utf-8")
    os.replace(tmp, path)


def write_scheme(accent, light):
    text = scheme_text(accent, light)
    path = scheme_path()
    try:
        if path.read_text(encoding="utf-8") == text:
            return False
    except OSError:
        pass
    write_atomic(path, text)
    return True


def select_scheme(text, scheme):
    """Set custom_palette and color_scheme_path in [Appearance], leaving other lines untouched."""
    wanted = {"color_scheme_path": str(scheme), "custom_palette": "true"}
    lines = text.splitlines()
    start = next((i for i, line in enumerate(lines) if line.strip() == "[Appearance]"), None)
    if start is None:
        lines = ["[Appearance]"] + ["{}={}".format(k, v) for k, v in wanted.items()] + [""] + lines
        return "\n".join(lines) + "\n"
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("[")), len(lines))
    pending = dict(wanted)
    for i in range(start + 1, end):
        key = lines[i].split("=", 1)[0].strip()
        if key in pending:
            lines[i] = "{}={}".format(key, pending.pop(key))
    lines[end:end] = ["{}={}".format(k, v) for k, v in pending.items()]
    return "\n".join(lines) + "\n"


def setup(accent, light):
    write_scheme(accent, light)
    conf = qt6ct_conf()
    try:
        current = conf.read_text(encoding="utf-8")
    except FileNotFoundError:
        current = ""
    updated = select_scheme(current, scheme_path())
    if updated != current:
        if current:
            backup = conf.with_name("{}.bak.{}".format(conf.name, time.strftime("%Y%m%d-%H%M%S")))
            if backup.exists():
                print("Backup already exists: {}; not changing {}".format(backup, conf), file=sys.stderr)
                return 1
            conf.replace(backup)
            print("Backed up {} -> {}".format(conf, backup))
        write_atomic(conf, updated)
    print("qt6ct uses the Halcyon scheme ({}, accent {}).".format("light" if light else "dark", accent))
    if os.environ.get("QT_QPA_PLATFORMTHEME") not in ("qt6ct", "kde"):
        print("Set QT_QPA_PLATFORMTHEME=kde (or qt6ct) in your session so Qt apps load a theme.")
    return 0


def color_arg(value):
    if not COLOR.fullmatch(value):
        raise argparse.ArgumentTypeError("expected #rrggbb")
    return value


def main(argv):
    parser = argparse.ArgumentParser(description="Sync the qt6ct halcyon color scheme.")
    parser.add_argument("--setup", action="store_true", help="write the scheme and select it in qt6ct.conf")
    parser.add_argument("--mode", choices=("dark", "light"), help="default: from the Halcyon settings")
    parser.add_argument("accent", nargs="?", type=color_arg, help="#rrggbb, default: from the Halcyon settings")
    args = parser.parse_args(argv[1:])
    accent = args.accent or saved_accent()
    light = saved_light() if args.mode is None else args.mode == "light"
    if args.setup:
        return setup(accent, light)
    # Only follow Halcyon once the user opted in with --setup
    if scheme_path().exists() and write_scheme(accent, light):
        try:
            os.utime(qt6ct_conf(), None)  # qt6ct reloads running apps when its config changes
        except OSError:
            pass
        sync_kdeglobals()
    return 0


def sync_kdeglobals():
    """Refresh the Halcyon kdeglobals, but only in a session that installed it."""
    try:
        marked = "[Halcyon]" in (config_home() / "kdeglobals").read_text(encoding="utf-8").splitlines()
    except OSError:
        return
    if marked:
        subprocess.run([sys.executable, str(Path(__file__).with_name("kdeglobals-session.py")),
                        "halcyon", "--notify"], check=False, timeout=30)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
