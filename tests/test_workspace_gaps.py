import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "quickshell/scripts/workspace-gaps.py"


class WorkspaceGapsTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.mock = self.root / "hyprctl"
        self.mock.write_text(
            "#!" + sys.executable + "\n"
            "import json, os, sys\n"
            "from pathlib import Path\n"
            "p = Path(os.environ['MOCK_STATE'])\n"
            "data = json.loads(p.read_text())\n"
            "args = sys.argv[1:]\n"
            "if args[:2] == ['-j', 'activeworkspace']:\n"
            "    print(json.dumps(data['workspace']))\n"
            "elif args[:2] == ['-j', 'workspacerules']:\n"
            "    print(json.dumps(data['rules']))\n"
            "elif args[:2] == ['-j', 'getoption']:\n"
            "    print(json.dumps({'custom': data['defaults'][args[2]]}))\n"
            "elif args[:2] == ['keyword', 'workspace']:\n"
            "    data['calls'].append(args[2])\n"
            "    p.write_text(json.dumps(data))\n"
            "    print('rejected' if data.get('fail') else 'ok')\n"
            "else:\n"
            "    sys.exit(2)\n",
            encoding="utf-8",
        )
        self.mock.chmod(0o755)
        notify = self.root / "notify-send"
        notify.write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
        notify.chmod(0o755)
        self.mock_state = self.root / "mock.json"
        self.data = {
            "workspace": {"id": 1, "name": "1"},
            "rules": [],
            "defaults": {"general:gaps_in": "6 6 6 6", "general:gaps_out": "8 8 8 8"},
            "calls": [],
        }
        self.save()
        self.env = dict(os.environ, PATH=str(self.root) + os.pathsep + os.environ["PATH"],
                        XDG_RUNTIME_DIR=str(self.root), HYPRLAND_INSTANCE_SIGNATURE="test-instance",
                        MOCK_STATE=str(self.mock_state))
        self.env.pop("DBUS_SESSION_BUS_ADDRESS", None)

    def save(self):
        self.mock_state.write_text(json.dumps(self.data), encoding="utf-8")

    def invoke(self, *args, success=True):
        result = subprocess.run([sys.executable, str(SCRIPT), *args], env=self.env,
                                capture_output=True, text=True, timeout=5)
        self.assertEqual(result.returncode == 0, success, result.stderr)
        self.data = json.loads(self.mock_state.read_text(encoding="utf-8"))
        return result

    def test_adjust_independently_per_workspace_and_restore(self):
        self.invoke("in", "increase")
        self.assertEqual(self.data["calls"][-1], "1, gapsin:11 11 11 11")
        self.invoke("out", "decrease")
        self.assertEqual(self.data["calls"][-1], "1, gapsin:11 11 11 11, gapsout:3 3 3 3")
        self.data["workspace"] = {"id": -1337, "name": "work"}
        self.save()
        self.invoke("in", "decrease")
        self.assertEqual(self.data["calls"][-1], "name:work, gapsin:1 1 1 1")
        self.invoke("restore")
        self.assertEqual(self.data["calls"][-2:], [
            "1, gapsin:11 11 11 11, gapsout:3 3 3 3",
            "name:work, gapsin:1 1 1 1",
        ])

    def test_existing_rule_and_zero_clamp(self):
        self.data["rules"] = [{"workspaceString": "1", "gapsOut": [0, 3, 10, 4]}]
        self.save()
        self.invoke("out", "decrease")
        self.assertEqual(self.data["calls"][-1], "1, gapsout:0 0 5 0")

    def test_explicit_adjustment_steps_and_invalid_steps(self):
        self.invoke("in", "increase", "4")
        self.assertEqual(self.data["calls"][-1], "1, gapsin:10 10 10 10")
        self.invoke("in", "decrease", "12")
        self.assertEqual(self.data["calls"][-1], "1, gapsin:0 0 0 0")
        self.invoke("in", "increase", "3")
        self.assertEqual(self.data["calls"][-1], "1, gapsin:3 3 3 3")
        for step in ("0", "-1", "invalid"):
            result = self.invoke("in", "increase", step, success=False)
            self.assertTrue(result.stderr)
        self.assertEqual(len(self.data["calls"]), 3)

    def test_overrides_are_scoped_to_the_hyprland_instance(self):
        self.invoke("in", "increase")
        self.env["HYPRLAND_INSTANCE_SIGNATURE"] = "another-instance"
        self.invoke("restore")
        self.assertEqual(len(self.data["calls"]), 1)
        self.invoke("in", "decrease")
        self.assertEqual(self.data["calls"][-1], "1, gapsin:1 1 1 1")

    def test_rejected_rule_is_not_saved(self):
        self.data["fail"] = True
        self.save()
        result = self.invoke("in", "increase", success=False)
        self.assertIn("rejected", result.stderr)
        self.data["fail"] = False
        self.save()
        self.invoke("restore")
        self.assertEqual(len(self.data["calls"]), 1)

    def test_rejects_unsafe_workspace_name(self):
        self.data["workspace"] = {"id": -1, "name": "work, gapsin:0"}
        self.save()
        self.invoke("in", "increase", success=False)
        self.assertEqual(self.data["calls"], [])


if __name__ == "__main__":
    unittest.main()
