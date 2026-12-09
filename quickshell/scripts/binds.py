#!/usr/bin/env python3
"""Read and edit the Hyprland configuration keybinds (Settings > Shortcuts).

  binds.py list
      JSON array of {line, raw, flavor, mods, key, dispatcher, arg, comment, submap}
  binds.py set <line> <raw> <mods> <key>          change the key combo (mods: "SUPER SHIFT")
  binds.py setcmd <line> <raw> <dispatcher> <arg> change what the shortcut does
  binds.py edit <line> <raw> <mods> <key> <dispatcher> <arg>   change everything at once
  binds.py del <line> <raw>                       remove a shortcut
  binds.py add <mods> <key> <dispatcher> <arg>    append a new shortcut

<raw> is the exact original line; edits are refused if the file changed meanwhile.
The previous file is kept as hyprland.conf.binds.bak. Output on success: "ok".
"""
import json
import os
import re
import shutil
import sys
import tempfile

CONFIG_HOME = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
CONF = os.environ.get("QS_HYPR_CONF") or os.path.join(CONFIG_HOME, "hypr", "hyprland.conf")
BIND = re.compile(r"^(\s*)(bind[a-z]*)(\s*=\s*)(.*)$")
MOD_ORDER = ["SUPER", "CTRL", "ALT", "SHIFT"]


def read():
    with open(CONF, encoding="utf-8") as f:
        return f.read().split("\n")


def write(lines):
    target = os.path.realpath(CONF)
    shutil.copy2(target, target + ".binds.bak")
    fd, tmp = tempfile.mkstemp(prefix=".hyprland-binds-", dir=os.path.dirname(target))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write("\n".join(lines))
        shutil.copymode(target, tmp)
        os.replace(tmp, target)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


def variables(lines):
    out = {}
    for l in lines:
        m = re.match(r"^\s*(\$\w+)\s*=\s*([^#\n]*)", l)
        if m:
            out[m.group(1)] = m.group(2).strip()
    return out


def expand(text, vs):
    for k in sorted(vs, key=len, reverse=True):
        text = text.replace(k, vs[k])
    return text


def parse(rest):
    """'MODS, key, dispatcher, arg # comment' -> (mods, key, dispatcher, arg, comment)"""
    parts = rest.split(",", 3)
    while len(parts) < 4:
        parts.append("")
    arg, comment = parts[3], ""
    m = re.search(r"\s#\s?(.*)$", arg)
    if m:
        comment = m.group(1).strip()
        arg = arg[: m.start()]
    return parts[0].strip(), parts[1].strip(), parts[2].strip(), arg.strip(), comment


def mods_to_tokens(mods, vs):
    return [t for t in expand(mods, vs).replace("_", " ").upper().split() if t]


def tokens_to_mods(tokens, vs):
    """Write modifiers back using the config's own variables ($mainMod, $alt) when they exist."""
    names = {}
    for k, v in vs.items():
        if v.upper() in ("SUPER", "ALT") and v.upper() not in names:
            names[v.upper()] = k
    out = []
    for t in MOD_ORDER:
        if t in tokens:
            out.append(names.get(t, t))
    return " ".join(out)


def entries(lines):
    vs = variables(lines)
    submap = ""
    out = []
    for i, l in enumerate(lines):
        sm = re.match(r"^\s*submap\s*=\s*(\S+)", l)
        if sm:
            submap = "" if sm.group(1) == "reset" else sm.group(1)
            continue
        m = BIND.match(l)
        if not m or l.lstrip().startswith("#"):
            continue
        mods, key, disp, arg, comment = parse(m.group(4))
        out.append({
            "line": i,
            "raw": l,
            "flavor": m.group(2),
            "mods": mods_to_tokens(mods, vs),
            "key": expand(key, vs),
            "dispatcher": disp,
            "arg": arg,
            "comment": comment,
            "submap": submap,
        })
    return out


def locate(lines, line, raw):
    i = int(line)
    if i >= len(lines) or lines[i] != raw:
        sys.exit("the file changed, refresh and try again")
    m = BIND.match(raw)
    if not m:
        sys.exit("not a bind line")
    return i, m


def clean(s):
    return re.sub(r"[\n\r]", " ", s).strip()


def rebuild(m, mods, key, disp, arg, comment):
    tail = arg + (" # " + comment if comment else "")
    return "%s%s%s%s, %s, %s%s" % (m.group(1), m.group(2), m.group(3), mods, key, disp, ", " + tail if tail else "")


def main(argv):
    if len(argv) < 2:
        sys.exit(__doc__)
    cmd, a = argv[1], argv[2:]
    lines = read()
    vs = variables(lines)
    if cmd == "list":
        print(json.dumps(entries(lines)))
        return
    if cmd in ("set", "setcmd", "edit", "del"):
        i, m = locate(lines, a[0], a[1])
        mods, key, disp, arg, comment = parse(m.group(4))
        if cmd == "del":
            del lines[i]
        elif cmd == "set":
            tokens = [t for t in clean(a[2]).upper().split() if t in MOD_ORDER]
            lines[i] = rebuild(m, tokens_to_mods(tokens, vs), clean(a[3]), disp, arg, comment)
        elif cmd == "edit":
            tokens = [t for t in clean(a[2]).upper().split() if t in MOD_ORDER]
            lines[i] = rebuild(m, tokens_to_mods(tokens, vs), clean(a[3]), clean(a[4]), clean(a[5]), comment)
        else:
            lines[i] = rebuild(m, mods, key, clean(a[2]), clean(a[3]), comment)
    elif cmd == "add":
        tokens = [t for t in clean(a[0]).upper().split() if t in MOD_ORDER]
        new = "bind = %s, %s, %s, %s" % (tokens_to_mods(tokens, vs), clean(a[1]), clean(a[2]), clean(a[3]))
        # keep new binds out of any submap block at the end of the file
        marker = "# Added from Settings > Shortcuts"
        while lines and lines[-1] == "":
            lines.pop()
        if marker not in lines:
            lines += ["", marker]
        lines += [new, ""]
    else:
        sys.exit(__doc__)
    write(lines)
    print("ok")


main(sys.argv)
