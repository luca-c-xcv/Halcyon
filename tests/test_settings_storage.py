import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
QS = shutil.which("qs")


@unittest.skipUnless(QS, "Quickshell is required for settings storage tests")
class SettingsStorageTests(unittest.TestCase):
    def run_probe(self, initial, action='Conf.setSection("ui", "probe", true);'):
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
            hyprctl = root / "hyprctl"
            hyprctl.write_text(
                "#!" + sys.executable + "\n"
                "import json, os, sys\n"
                "with open(os.environ['HYPRCTL_LOG'], 'a') as log:\n"
                "    log.write(json.dumps(sys.argv[1:]) + '\\n')\n"
                "print(json.dumps({'custom': '6 6 6 6'}) if '-j' in sys.argv else 'ok')\n",
                encoding="utf-8",
            )
            hyprctl.chmod(0o755)
            probe = shell / "settings_probe.qml"
            probe.write_text(
                'import QtQuick\nimport Quickshell\nShellRoot {\n'
                '  Component.onCompleted: {\n'
                '    console.log("IDLE_PROBE", JSON.stringify(Conf.buildIdle()));\n'
                f'    {action}\n'
                '  }\n'
                '  Timer { running: true; interval: 800; onTriggered: Qt.quit() }\n'
                '}\n',
                encoding="utf-8",
            )
            env = dict(os.environ, HOME=tmp, XDG_CONFIG_HOME=str(root / "config"),
                       XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
                       PATH=tmp + os.pathsep + os.environ["PATH"], HYPRCTL_LOG=str(root / "hyprctl.log"))
            env.pop("WAYLAND_DISPLAY", None)
            env.pop("DBUS_SESSION_BUS_ADDRESS", None)
            env.pop("HYPRLAND_INSTANCE_SIGNATURE", None)
            result = subprocess.run(
                [QS, "-p", str(probe), "--no-color"], env=env,
                capture_output=True, text=True, timeout=15, check=False,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertNotIn("TypeError", result.stdout + result.stderr)
            self.assertNotIn("ReferenceError", result.stdout + result.stderr)
            generated = (config / "qs-settings.conf")
            return (settings.read_text(encoding="utf-8"), result.stdout + result.stderr,
                    generated.read_text(encoding="utf-8") if generated.exists() else "",
                    (root / "hyprctl.log").read_text() if (root / "hyprctl.log").exists() else "")

    def test_corrupted_file_is_not_overwritten(self):
        contents, output, _, _ = self.run_probe("{corrupt")
        self.assertEqual(contents, "{corrupt")
        self.assertIn("settings will not be saved", output)

    def test_missing_file_can_be_created(self):
        contents, output, generated, _ = self.run_probe(None)
        self.assertTrue(json.loads(contents)["ui"]["probe"])
        self.assertIn('lock_cmd = { qs ipc call lock lock && sleep 2 && '
                      '[ \\"$(qs ipc call lock secure)\\" = true ]; } || hyprlock', output)
        self.assertIn("inhibit_sleep = 3", output)
        self.assertNotIn("gaps_in", generated)
        self.assertNotIn("gaps_out", generated)

    def test_valid_file_can_be_updated(self):
        contents, _, _, _ = self.run_probe('{"ui":{"original":true}}')
        ui = json.loads(contents)["ui"]
        self.assertTrue(ui["original"])
        self.assertTrue(ui["probe"])

    def test_flameshot_overlay_spans_all_screens(self):
        _, output, _, _ = self.run_probe(
            '{"bar":{"primary":"DVI-2"}}',
            'console.log("SCREENS", Conf.buildScreens(['
            '{name: "DVI-1", x: 7680, y: 0, width: 1920, height: 1080},'
            '{name: "DVI-2", x: 5760, y: 40, width: 1920, height: 1080}]).replace(/\\n/g, "|"));')
        self.assertIn("$primary = DVI-2|", output)
        self.assertIn("monitor = DVI-2|    move = 0 -40|    size = 3840 1120", output)
        self.assertIn("name = flameshot-span", output)

    def test_workspace_filter_defaults_off_and_is_persisted(self):
        contents, output, _, _ = self.run_probe(
            '{"bar":{"wsStyle":"dots"}}',
            'console.log("WS_OWN_DEFAULT", Conf.bar.wsOwnOnly); '
            'Conf.setSection("bar", "wsOwnOnly", true);')
        self.assertIn("WS_OWN_DEFAULT false", output)
        bar = json.loads(contents)["bar"]
        self.assertTrue(bar["wsOwnOnly"])
        self.assertEqual(bar["wsStyle"], "dots")

    def test_gap_settings_are_persisted_and_generated(self):
        contents, _, generated, log = self.run_probe(
            '{"gaps":{"out":8}}', 'Conf.setGap("in", 12);')
        self.assertEqual(json.loads(contents)["gaps"], {"in": 12, "out": 8})
        self.assertIn("gaps_in = 12", generated)
        self.assertIn("gaps_out = 8", generated)
        self.assertIn(["keyword", "general:gaps_in", "12"], [json.loads(line) for line in log.splitlines()])

    def test_invalid_gap_settings_are_not_overwritten(self):
        initial = '{"gaps":{"in":"12\\ninvalid = 1"}}'
        contents, output, _, _ = self.run_probe(initial)
        self.assertEqual(contents, initial)
        self.assertIn("settings will not be saved", output)

    def test_injected_generated_config_values_are_rejected(self):
        payloads = [
            '{"monitors":{"eDP-1":"preferred,auto,1\\nexec = touch /tmp/x"}}',
            '{"input":{"kb_layout":"us\\nexec = touch /tmp/x"}}',
            '{"input":{"kb_layout\\nexec":"us"}}',
            '{"devices":{"mouse":{"sensitivity":"1\\nexec = touch /tmp/x"}}}',
            '{"ui":{"blur":"true\\nexec = touch /tmp/x"}}',
            '{"rules":[{"cls":"a\\nexec = touch /tmp/x","mode":"","ws":0,"opacity":1}]}',
            '{"rules":[{"cls":"a","mode":"float","ws":"1\\nexec = x","opacity":1}]}',
            '{"accent":"#fff\\nexec = touch /tmp/x"}',
        ]
        for initial in payloads:
            with self.subTest(initial=initial):
                contents, output, generated, _ = self.run_probe(initial)
                self.assertEqual(contents, initial)
                self.assertIn("settings will not be saved", output)
                self.assertNotIn("exec = touch", generated)

    def test_gap_controls_load(self):
        _, output, _, log = self.run_probe(
            None,
            'let component = Qt.createComponent("WidgetsPage.qml");'
            'if (component.status !== Component.Ready) console.error(component.errorString());'
            'else component.createObject(null);'
            'Conf.setSection("ui", "probe", true);')
        self.assertNotIn("Error", output)
        calls = [json.loads(line) for line in log.splitlines()]
        self.assertIn(["-j", "getoption", "general:gaps_in"], calls)
        self.assertIn(["-j", "getoption", "general:gaps_out"], calls)


if __name__ == "__main__":
    unittest.main()
