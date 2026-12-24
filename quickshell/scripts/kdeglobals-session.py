#!/usr/bin/env python3
"""Give KDE apps (Dolphin, Kate...) the Halcyon colors in a Halcyon session and the original
~/.config/kdeglobals in a Plasma session.

    kdeglobals-session.py halcyon [--notify]
                                    save the current kdeglobals as kdeglobals.plasma and install
                                    a copy whose colors follow the qt6ct "halcyon" scheme;
                                    --notify also tells running KDE apps to repaint with it
    kdeglobals-session.py plasma    put kdeglobals.plasma back if the Halcyon copy is installed

Run it at login, before any app starts. A kdeglobals without the [Halcyon] marker is never
overwritten without being saved first, so changes made in Plasma are kept.
"""

import os
from pathlib import Path
import re
import struct
import subprocess
import sys

MARKER = "[Halcyon]"
# Qt palette role order of the qt6ct scheme: WindowText, Button, Light, Midlight, Dark, Mid, Text,
# BrightText, ButtonText, Base, Window, Shadow, Highlight, HighlightedText, Link, LinkVisited,
# AlternateBase
ROLES = {"WindowText": 0, "Button": 1, "Text": 6, "ButtonText": 8, "Base": 9, "Window": 10,
         "Highlight": 12, "HighlightedText": 13, "Link": 14, "LinkVisited": 15, "AlternateBase": 16}
# group -> (background, alternate background, foreground)
SURFACES = {
    "Colors:View": ("Base", "AlternateBase", "Text"),
    "Colors:Window": ("Window", "AlternateBase", "WindowText"),
    "Colors:Button": ("Button", "Button", "ButtonText"),
    "Colors:Selection": ("Highlight", "Highlight", "HighlightedText"),
    "Colors:Tooltip": ("Window", "Button", "WindowText"),
    "Colors:Complementary": ("Window", "Button", "WindowText"),
    "Colors:Header": ("Window", "Button", "WindowText"),
    "Colors:Header][Inactive": ("Window", "Button", "WindowText"),
}


def config_home():
    return Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")


def scheme_colors():
    """Active colors of the qt6ct halcyon scheme as "r,g,b" strings, by role name."""
    text = (config_home() / "qt6ct/colors/halcyon.conf").read_text(encoding="utf-8")
    match = re.search(r"^active_colors=(.*)$", text, re.MULTILINE)
    if not match:
        raise ValueError("no active_colors in the halcyon scheme")
    values = [v.strip() for v in match.group(1).split(",")]
    rgb = lambda v: ",".join(str(int(v[3:][i:i + 2], 16)) for i in (0, 2, 4))
    return {role: rgb(values[index]) for role, index in ROLES.items()}


def qt6ct_setting(key):
    try:
        text = (config_home() / "qt6ct/qt6ct.conf").read_text(encoding="utf-8")
    except OSError:
        return None
    match = re.search(r"^{}=(.*)$".format(key), text, re.MULTILINE)
    return match.group(1).strip() if match else None


def qt6ct_font(key):
    """Family and point size of a QFont stored by qt6ct as @Variant(...), or None."""
    value = qt6ct_setting(key)
    if not value or not value.startswith("@Variant(") or not value.endswith(")"):
        return None
    raw = bytearray()
    body = value[len("@Variant("):-1]
    i = 0
    while i < len(body):
        if body[i] == "\\" and body[i + 1:i + 2] == "x":
            digits = re.match(r"[0-9a-fA-F]{1,2}", body[i + 2:])
            raw.append(int(digits.group(), 16))
            i += 2 + len(digits.group())
        elif body[i] == "\\" and body[i + 1:i + 2].isdigit():
            raw.append(int(body[i + 1]))
            i += 2
        else:
            raw.append(ord(body[i]))
            i += 1
    try:
        length, = struct.unpack_from(">I", raw, 4)
        family = bytes(raw[8:8 + length]).decode("utf-16-be")
        size, = struct.unpack_from(">d", raw, 8 + length)
    except (struct.error, UnicodeDecodeError):
        return None
    return (family, size) if family and 1 <= size <= 72 else None


def kde_font(font, fixed=False):
    family, size = font
    return "{},{:g},-1,5,400,0,0,0,{},0,0,0,0,0,0,1".format(family, size, 1 if fixed else 0)


def set_keys(lines, group, keys):
    """Set keys in [group], creating it if needed; other lines stay untouched."""
    header = "[{}]".format(group)
    start = next((i for i, line in enumerate(lines) if line.strip() == header), None)
    if start is None:
        lines.extend(["", header] + ["{}={}".format(k, v) for k, v in keys.items()])
        return
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("[")), len(lines))
    pending = dict(keys)
    for i in range(start + 1, end):
        key = lines[i].split("=", 1)[0].strip()
        if key in pending:
            lines[i] = "{}={}".format(key, pending.pop(key))
    lines[end:end] = ["{}={}".format(k, v) for k, v in pending.items()]


def drop_key(lines, group, key):
    header = "[{}]".format(group)
    start = next((i for i, line in enumerate(lines) if line.strip() == header), None)
    if start is None:
        return
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("[")), len(lines))
    lines[start + 1:end] = [line for line in lines[start + 1:end]
                            if line.split("=", 1)[0].strip() != key]


def halcyon_text(original):
    colors = scheme_colors()
    lines = original.splitlines()
    for group, (background, alternate, foreground) in SURFACES.items():
        set_keys(lines, group, {
            "BackgroundNormal": colors[background],
            "BackgroundAlternate": colors[alternate],
            "ForegroundNormal": colors[foreground],
            "DecorationFocus": colors["Highlight"],
            "DecorationHover": colors["Highlight"],
            "ForegroundActive": colors["Highlight"],
            "ForegroundLink": colors["Link"],
            "ForegroundVisited": colors["LinkVisited"],
        })
    set_keys(lines, "General", {"AccentColor": colors["Highlight"]})
    drop_key(lines, "General", "ColorSchemeHash")
    # a style name that no Qt6 style provides (qt5ct-style); Breeze is what qt6ct uses
    set_keys(lines, "KDE", {"widgetStyle": "Breeze"})
    # KDE apps read fonts and the icon theme here, not from qt6ct
    general, fixed = qt6ct_font("general"), qt6ct_font("fixed")
    if general:
        set_keys(lines, "General", {key: kde_font(general) for key in
                                    ("font", "menuFont", "toolBarFont", "smallestReadableFont")})
    if fixed:
        set_keys(lines, "General", {"fixed": kde_font(fixed, fixed=True)})
    icons = qt6ct_setting("icon_theme")
    if icons:
        set_keys(lines, "Icons", {"Theme": icons})
    set_keys(lines, MARKER[1:-1], {"Managed": "true"})
    return "\n".join(lines) + "\n"


def write_atomic(path, text):
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(text, encoding="utf-8")
    os.replace(tmp, path)


def notify_apps():
    """Tell running KDE apps that the palette changed so they reload kdeglobals (kwriteconfig6
    and the KConfig change signal do not make them repaint)."""
    try:
        subprocess.run(["gdbus", "emit", "--session", "--object-path", "/KGlobalSettings",
                        "--signal", "org.kde.KGlobalSettings.notifyChange", "0", "0"],
                       check=False, timeout=10, stdout=subprocess.DEVNULL,
                       stderr=subprocess.DEVNULL)
    except (OSError, subprocess.SubprocessError):
        pass


def main(argv):
    notify = "--notify" in argv
    argv = [a for a in argv if a != "--notify"]
    if len(argv) != 2 or argv[1] not in ("halcyon", "plasma"):
        print(__doc__.strip().splitlines()[0], file=sys.stderr)
        return 2
    live = config_home() / "kdeglobals"
    saved = config_home() / "kdeglobals.plasma"
    try:
        current = live.read_text(encoding="utf-8")
    except FileNotFoundError:
        current = ""
    ours = MARKER in current.splitlines()
    if argv[1] == "plasma":
        if ours and saved.exists():
            os.replace(saved, live)
        elif ours:
            live.unlink()  # nothing to restore: Plasma recreates it with its defaults
        return 0
    try:
        text = halcyon_text(saved.read_text(encoding="utf-8") if ours else current)
    except (OSError, ValueError):
        return 0  # the qt6ct halcyon scheme was not set up (qt-accent.py --setup): leave KDE alone
    if not ours:
        write_atomic(saved, current)
    write_atomic(live, text)
    if notify:
        notify_apps()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
