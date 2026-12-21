import os
from pathlib import Path
import shlex
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


class HyprConfigTests(unittest.TestCase):
    def test_arrow_keys_cycle_groups_or_move_focus(self):
        config = (ROOT / "hypr/hyprland.conf").read_text(encoding="utf-8")
        bindings = {}
        for line in config.splitlines():
            if line.startswith("bind = "):
                parts = [part.strip() for part in line.split("=", 1)[1].split(",", 3)]
                if len(parts) == 4:
                    mods, key, dispatcher, command = parts
                    bindings[(mods, key)] = (dispatcher, command)

        for key, cycle, direction in (
                ("left", "b", "l"), ("up", "b", "u"),
                ("right", "f", "r"), ("down", "f", "d")):
            dispatcher, command = bindings[("$mainMod", key)]
            self.assertEqual(dispatcher, "exec")
            self.assertIn("jq -e '(.grouped // [] | length) > 0'", command)
            self.assertIn(f"hyprctl dispatch changegroupactive {cycle}", command)
            self.assertIn(f"hyprctl dispatch movefocus {direction}", command)

    def test_application_shortcut_changes(self):
        config = (ROOT / "hypr/hyprland.conf").read_text(encoding="utf-8")
        keybinds = config.split("# Applications", 1)[1].split("# Screenshots", 1)[0]
        bindings = {}
        for line in keybinds.splitlines():
            if line.startswith("bind = "):
                mods, key, dispatcher, command = (
                    part.strip() for part in line.split("=", 1)[1].split(",", 3))
                bindings[(mods, key)] = (dispatcher, command.split(" #", 1)[0])

        self.assertEqual(bindings[("$mainMod CTRL", "space")],
                         ("exec", "$qs launcher toggleRun"))
        self.assertNotIn(("$mainMod SHIFT CTRL", "space"), bindings)
        for mods, key in (("$mainMod $alt", "W"), ("$mainMod SHIFT", "B"),
                          ("$mainMod $alt", "L"), ("$mainMod SHIFT", "L"),
                          ("$mainMod SHIFT", "G"), ("$mainMod SHIFT", "W")):
            self.assertNotIn((mods, key), bindings)

        dispatcher, command = bindings[("$mainMod SHIFT", "RETURN")]
        self.assertEqual(dispatcher, "exec")
        with tempfile.TemporaryDirectory() as tmp:
            terminal = Path(tmp) / "terminal"
            terminal.write_text('#!/bin/sh\nprintf "%s\\n" "$@"\n', encoding="utf-8")
            terminal.chmod(0o755)
            result = subprocess.run(
                ["/bin/sh", "-c", command.replace("$terminal", shlex.quote(str(terminal)))],
                capture_output=True, text=True, check=True)
            self.assertEqual(result.stdout.splitlines()[:3], ["-e", "sh", "-c"])
            runner = Path(tmp) / "run-terminal"
            runner.write_text('#!/bin/sh\nshift\nexec "$@"\n', encoding="utf-8")
            runner.chmod(0o755)
            for editor, expected in ((None, "vi"), ("my-editor", "my-editor")):
                editor_path = Path(tmp) / "bin"
                editor_path.mkdir(exist_ok=True)
                for name in ("vi", "my-editor"):
                    script = editor_path / name
                    script.write_text(f"#!/bin/sh\necho {name}\n", encoding="utf-8")
                    script.chmod(0o755)
                env = {"PATH": f"{editor_path}:/usr/bin:/bin"}
                if editor:
                    env["EDITOR"] = editor
                result = subprocess.run(
                    ["/bin/sh", "-c", command.replace("$terminal", shlex.quote(str(runner)))],
                    capture_output=True, text=True, check=True, env=env)
                self.assertEqual(result.stdout.strip(), expected)

    def test_i3_workspace_and_gap_shortcuts(self):
        config = (ROOT / "hypr/hyprland.conf").read_text(encoding="utf-8")
        binds = {}
        submap = ""
        for line in config.splitlines():
            if line.startswith("submap = "):
                submap = line.split("=", 1)[1].strip()
                continue
            if line.startswith(("bind = ", "binde = ")):
                parts = line.split("=", 1)[1].strip().split(",", 3)
                if len(parts) == 4:
                    mods, key, dispatcher, arg = (part.strip() for part in parts)
                    binds[(submap, mods, key)] = (dispatcher, arg)

        for number, key in enumerate(
                ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
                + [f"F{i}" for i in range(1, 13)], 1):
            self.assertEqual(binds[("reset", "$mainMod SHIFT", key)],
                             ("movetoworkspacesilent", str(number)))
            self.assertEqual(binds[("reset", "$mainMod $alt", key)],
                             ("movetoworkspace", str(number)))

        for submap, mods, key, direction, step in (
                ("resize", "", "minus", "decrease", "4"),
                ("resize", "", "equal", "increase", "4"),
                ("resize", "SHIFT", "minus", "decrease", "12"),
                ("resize", "SHIFT", "equal", "increase", "12"),
                ("reset", "$mainMod CTRL $alt", "minus", "decrease", "3"),
                ("reset", "$mainMod CTRL $alt", "equal", "increase", "3")):
            dispatcher, command = binds[(submap, mods, key)]
            self.assertEqual(dispatcher, "exec")
            self.assertTrue(command.endswith(f"workspace-gaps.py\" in {direction} {step}"))

    def test_lock_falls_back_when_quickshell_is_unavailable(self):
        config = (ROOT / "hypr/hypridle.conf").read_text(encoding="utf-8")
        command = next(line.split("=", 1)[1].strip() for line in config.splitlines()
                       if line.strip().startswith("lock_cmd"))
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name, body in (("qs", "exit 1"), ("hyprlock", 'echo fallback > "$LOG"')):
                path = root / name
                path.write_text("#!/bin/sh\n" + body + "\n", encoding="utf-8")
                path.chmod(0o755)
            env = dict(os.environ, PATH=tmp, LOG=str(root / "lock.log"))
            result = subprocess.run(["/bin/sh", "-c", command], env=env,
                                    capture_output=True, text=True, check=False)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual((root / "lock.log").read_text(), "fallback\n")
        self.assertIn("inhibit_sleep = 3", config)

    def test_lock_falls_back_when_quickshell_lock_is_not_secure(self):
        config = (ROOT / "hypr/hypridle.conf").read_text(encoding="utf-8")
        command = next(line.split("=", 1)[1].strip() for line in config.splitlines()
                       if line.strip().startswith("lock_cmd"))
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name, body in (("qs", 'case "$*" in *secure) echo false ;; esac'),
                               ("sleep", "exit 0"),
                               ("hyprlock", 'echo fallback > "$LOG"')):
                path = root / name
                path.write_text("#!/bin/sh\n" + body + "\n", encoding="utf-8")
                path.chmod(0o755)
            env = dict(os.environ, PATH=tmp, LOG=str(root / "lock.log"))
            result = subprocess.run(["/bin/sh", "-c", command], env=env,
                                    capture_output=True, text=True, check=False)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual((root / "lock.log").read_text(), "fallback\n")
            (root / "qs").write_text('#!/bin/sh\ncase "$*" in *secure) echo true ;; esac\n')
            (root / "lock.log").unlink()
            result = subprocess.run(["/bin/sh", "-c", command], env=env,
                                    capture_output=True, text=True, check=False)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertFalse((root / "lock.log").exists())
    def test_quickshell_startup_uses_xdg_config_home(self):
        config = (ROOT / "hypr/hyprland.conf").read_text(encoding="utf-8")
        command = next(line.split("=", 1)[1].strip() for line in config.splitlines()
                       if line.startswith("exec-once = sh -c 'p="))
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            scripts = root / "custom config" / "quickshell" / "scripts"
            scripts.mkdir(parents=True)
            for name in ("portal-start.sh", "wallpaper.sh", "qs-supervise.sh"):
                path = scripts / name
                path.write_text('#!/bin/sh\n: > "$LOG_DIR/' + name + '"\n', encoding="utf-8")
                path.chmod(0o755)
            hypridle = root / "hypridle"
            hypridle.write_text('#!/bin/sh\n: > "$LOG_DIR/hypridle"\n', encoding="utf-8")
            hypridle.chmod(0o755)
            (root / "sh").symlink_to("/bin/sh")
            env = dict(os.environ, HOME=str(root), XDG_CONFIG_HOME=str(root / "custom config"),
                       PATH=tmp, LOG_DIR=tmp)
            result = subprocess.run(["/bin/sh", "-c", command], env=env,
                                    capture_output=True, text=True, timeout=5, check=False)
            self.assertEqual(result.returncode, 0, result.stderr)
            for name in ("portal-start.sh", "wallpaper.sh", "qs-supervise.sh", "hypridle"):
                self.assertTrue((root / name).exists(), name)


if __name__ == "__main__":
    unittest.main()
