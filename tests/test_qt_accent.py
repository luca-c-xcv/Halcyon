#!/usr/bin/env python3
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "quickshell/scripts/qt-accent.py"
QS = shutil.which("qs")
ACCENT_ROLE = 20
WINDOW_ROLE = 10


class QtAccentTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.cfg = Path(self.tmp.name)
        self.scheme = self.cfg / "qt6ct/colors/halcyon.conf"
        self.conf = self.cfg / "qt6ct/qt6ct.conf"

    def run_script(self, *args, **env):
        environ = {**os.environ, "XDG_CONFIG_HOME": str(self.cfg), "HOME": str(self.cfg), **env}
        return subprocess.run([sys.executable, str(SCRIPT), *args], env=environ, text=True,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=15)

    def active_role(self, index):
        line = next(l for l in self.scheme.read_text().splitlines() if l.startswith("active_colors="))
        return line.split("=", 1)[1].split(", ")[index]

    def test_update_does_nothing_before_setup(self):
        result = self.run_script("#f28b82")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertFalse(self.scheme.exists())
        self.assertFalse(self.conf.exists())

    def test_setup_writes_scheme_and_selects_it_in_existing_config(self):
        self.conf.parent.mkdir(parents=True)
        self.conf.write_text("[Appearance]\ncustom_palette=false\nstyle=Breeze\n\n"
                             "[Fonts]\nfixed=@Variant(\\0\\0)\n")
        result = self.run_script("--setup", "#f28b82")
        self.assertEqual(result.returncode, 0, result.stdout)
        text = self.conf.read_text()
        self.assertIn("custom_palette=true", text)
        self.assertIn("color_scheme_path={}".format(self.scheme), text)
        self.assertIn("style=Breeze", text)
        self.assertIn("[Fonts]\nfixed=@Variant(\\0\\0)", text)
        self.assertEqual(self.active_role(ACCENT_ROLE), "#fff28b82")
        backups = list(self.conf.parent.glob("qt6ct.conf.bak.*"))
        self.assertEqual(len(backups), 1)
        self.assertIn("custom_palette=false", backups[0].read_text())

    def test_setup_creates_missing_config(self):
        result = self.run_script("--setup", "#8ab4f8")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(self.conf.read_text(),
                         "[Appearance]\ncolor_scheme_path={}\ncustom_palette=true\n\n".format(self.scheme))
        self.assertEqual(list(self.conf.parent.glob("*.bak.*")), [])

    def test_update_after_setup_follows_accent(self):
        self.run_script("--setup", "#8ab4f8")
        before = self.conf.read_text()
        result = self.run_script("#34a853")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(self.active_role(ACCENT_ROLE), "#ff34a853")
        self.assertEqual(self.conf.read_text(), before)

    def test_accent_is_read_from_settings_when_omitted(self):
        settings = self.cfg / "hypr/qs-settings.json"
        settings.parent.mkdir(parents=True)
        settings.write_text('{"accent": "#d93025"}')
        self.run_script("--setup")
        self.assertEqual(self.active_role(ACCENT_ROLE), "#ffd93025")
        settings.write_text('{"accent": "not-a-color"}')
        self.run_script()
        self.assertEqual(self.active_role(ACCENT_ROLE), "#ff8ab4f8")

    def test_light_mode_uses_light_surfaces(self):
        self.run_script("--setup", "--mode", "dark", "#8ab4f8")
        dark_window = self.active_role(WINDOW_ROLE)
        self.run_script("--mode", "light", "#8ab4f8")
        self.assertNotEqual(self.active_role(WINDOW_ROLE), dark_window)
        self.assertGreater(int(self.active_role(WINDOW_ROLE)[3:5], 16), 0xe0)
        self.assertEqual(self.active_role(ACCENT_ROLE), "#ff8ab4f8")

    def test_mode_is_read_from_settings_when_omitted(self):
        settings = self.cfg / "hypr/qs-settings.json"
        settings.parent.mkdir(parents=True)
        settings.write_text('{"accent": "#8ab4f8", "ui": {"theme": "light"}}')
        self.run_script("--setup")
        self.assertGreater(int(self.active_role(WINDOW_ROLE)[3:5], 16), 0xe0)
        settings.write_text('{"accent": "#8ab4f8", "ui": {"theme": "dark"}}')
        self.run_script()
        self.assertLess(int(self.active_role(WINDOW_ROLE)[3:5], 16), 0x40)

    def test_invalid_color_is_rejected(self):
        result = self.run_script("--setup", "red")
        self.assertEqual(result.returncode, 2)
        self.assertFalse(self.scheme.exists())


@unittest.skipUnless(QS, "Quickshell is required for the QtThemeSync test")
class QtThemeSyncTests(unittest.TestCase):
    def test_accent_and_mode_changes_update_the_scheme(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            config = root / "config"
            (config / "hypr").mkdir(parents=True)
            runtime = root / "runtime"
            runtime.mkdir(mode=0o700)
            shell = root / "shell"
            shutil.copytree(ROOT / "quickshell", shell)
            hyprctl = root / "hyprctl"
            hyprctl.write_text("#!/bin/sh\necho ok\n", encoding="utf-8")
            hyprctl.chmod(0o755)
            probe = shell / "qt_theme_probe.qml"
            probe.write_text(
                'import QtQuick\nimport Quickshell\nShellRoot {\n'
                '  QtThemeSync {}\n'
                '  Timer { running: true; interval: 1500; onTriggered: {\n'
                '    Conf.applyAccent("#f28b82"); Conf.setSection("ui", "theme", "light"); } }\n'
                '  Timer { running: true; interval: 3500; onTriggered: Qt.quit() }\n'
                '}\n',
                encoding="utf-8",
            )
            env = dict(os.environ, HOME=tmp, XDG_CONFIG_HOME=str(config), XDG_RUNTIME_DIR=str(runtime),
                       QT_QPA_PLATFORM="offscreen", PATH=tmp + os.pathsep + os.environ["PATH"])
            for name in ("WAYLAND_DISPLAY", "DBUS_SESSION_BUS_ADDRESS", "HYPRLAND_INSTANCE_SIGNATURE"):
                env.pop(name, None)
            subprocess.run([sys.executable, str(SCRIPT), "--setup", "--mode", "dark", "#8ab4f8"],
                           env=env, check=True, capture_output=True, timeout=15)
            scheme = config / "qt6ct/colors/halcyon.conf"
            before = scheme.read_text()
            result = subprocess.run([QS, "-p", str(probe), "--no-color"], env=env, capture_output=True,
                                    text=True, timeout=20, check=False)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            active = next(l for l in scheme.read_text().splitlines() if l.startswith("active_colors="))
            roles = active.split("=", 1)[1].split(", ")
            self.assertNotEqual(scheme.read_text(), before)
            self.assertEqual(roles[ACCENT_ROLE], "#fff28b82")
            self.assertGreater(int(roles[WINDOW_ROLE][3:5], 16), 0xe0)


if __name__ == "__main__":
    unittest.main()
