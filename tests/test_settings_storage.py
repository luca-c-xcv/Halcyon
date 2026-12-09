import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
QS = shutil.which("qs")


@unittest.skipUnless(QS, "Quickshell is required for settings storage tests")
class SettingsStorageTests(unittest.TestCase):
    def run_probe(self, initial):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            config = root / "config" / "hypr"
            config.mkdir(parents=True)
            runtime = root / "runtime"
            runtime.mkdir(mode=0o700)
            settings = config / "qs-settings.json"
            if initial is not None:
                settings.write_text(initial, encoding="utf-8")
            shell = root / "shell"
            shutil.copytree(ROOT / "quickshell", shell)
            probe = shell / "settings_probe.qml"
            probe.write_text(
                'import QtQuick\nimport Quickshell\nShellRoot {\n'
                '  Component.onCompleted: {\n'
                '    console.log("IDLE_PROBE", JSON.stringify(Conf.buildIdle()));\n'
                '    Conf.setSection("ui", "probe", true);\n'
                '  }\n'
                '  Timer { running: true; interval: 800; onTriggered: Qt.quit() }\n'
                '}\n',
                encoding="utf-8",
            )
            env = dict(os.environ, HOME=tmp, XDG_CONFIG_HOME=str(root / "config"),
                       XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen")
            env.pop("WAYLAND_DISPLAY", None)
            env.pop("DBUS_SESSION_BUS_ADDRESS", None)
            result = subprocess.run(
                [QS, "-p", str(probe), "--no-color"], env=env,
                capture_output=True, text=True, timeout=15, check=False,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertNotIn("TypeError", result.stdout + result.stderr)
            return settings.read_text(encoding="utf-8"), result.stdout + result.stderr

    def test_corrupted_file_is_not_overwritten(self):
        contents, output = self.run_probe("{corrupt")
        self.assertEqual(contents, "{corrupt")
        self.assertIn("settings will not be saved", output)

    def test_missing_file_can_be_created(self):
        contents, output = self.run_probe(None)
        self.assertTrue(json.loads(contents)["ui"]["probe"])
        self.assertIn("lock_cmd = qs ipc call lock lock || hyprlock", output)
        self.assertIn("inhibit_sleep = 3", output)

    def test_valid_file_can_be_updated(self):
        contents, _ = self.run_probe('{"ui":{"original":true}}')
        ui = json.loads(contents)["ui"]
        self.assertTrue(ui["original"])
        self.assertTrue(ui["probe"])


if __name__ == "__main__":
    unittest.main()
