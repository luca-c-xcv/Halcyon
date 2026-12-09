import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
QS = shutil.which("qs")


@unittest.skipUnless(QS, "Quickshell is required for lock authentication tests")
class LockAuthenticationTests(unittest.TestCase):
    def test_missing_pam_configuration_reports_error_and_allows_retry(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            runtime = root / "runtime"
            runtime.mkdir(mode=0o700)
            shell = root / "shell"
            shutil.copytree(ROOT / "quickshell", shell, ignore=shutil.ignore_patterns("pam"))
            probe = shell / "lock_probe.qml"
            probe.write_text(
                'import QtQuick\nimport Quickshell\nShellRoot {\n'
                '  Lock { id: locker }\n'
                '  Component.onCompleted: {\n'
                '    locker.submit("test");\n'
                '    console.log("AUTH_PROBE", locker.checking, locker.failed, '
                'locker.pending === "", locker.authError);\n'
                '  }\n'
                '  Timer { running: true; interval: 300; onTriggered: Qt.quit() }\n'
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
            output = result.stdout + result.stderr
            self.assertEqual(result.returncode, 0, output)
            self.assertIn("AUTH_PROBE false true true Authentication unavailable", output)


if __name__ == "__main__":
    unittest.main()
