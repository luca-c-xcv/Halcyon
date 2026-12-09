import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "quickshell/scripts/binds.py"


class BindsTests(unittest.TestCase):
    def test_edit_preserves_symlink_and_updates_target(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            target = root / "dotfiles" / "hyprland.conf"
            target.parent.mkdir()
            target.write_text("bind = SUPER, V, exec, old\n", encoding="utf-8")
            target.chmod(0o640)
            config = root / "config" / "hypr" / "hyprland.conf"
            config.parent.mkdir(parents=True)
            config.symlink_to(target)
            env = dict(os.environ, XDG_CONFIG_HOME=str(root / "config"))
            env.pop("QS_HYPR_CONF", None)
            result = subprocess.run(
                ["python3", str(SCRIPT), "set", "0", "bind = SUPER, V, exec, old",
                 "SUPER SHIFT", "V"],
                env=env, capture_output=True, text=True, check=False,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(config.is_symlink())
            self.assertEqual(target.read_text(), "bind = SUPER SHIFT, V, exec, old\n")
            self.assertEqual(target.stat().st_mode & 0o777, 0o640)
            self.assertEqual(
                Path(str(target) + ".binds.bak").read_text(),
                "bind = SUPER, V, exec, old\n",
            )

    def test_explicit_config_overrides_xdg(self):
        with tempfile.TemporaryDirectory() as tmp:
            config = Path(tmp) / "custom.conf"
            config.write_text("bind = SUPER, V, exec, old\n", encoding="utf-8")
            env = dict(os.environ, QS_HYPR_CONF=str(config), XDG_CONFIG_HOME="/nonexistent")
            result = subprocess.run(
                ["python3", str(SCRIPT), "list"],
                env=env, capture_output=True, text=True, check=False,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn('"key": "V"', result.stdout)


if __name__ == "__main__":
    unittest.main()
