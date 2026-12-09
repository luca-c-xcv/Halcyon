import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


class HyprConfigTests(unittest.TestCase):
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
