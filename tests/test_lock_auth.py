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
    def run_fingerprint_probe(self, pam_config, steps, check, extra="", password_config=None):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            runtime = root / "runtime"
            runtime.mkdir(mode=0o700)
            shell = root / "shell"
            shutil.copytree(ROOT / "quickshell", shell)
            (shell / "pam/fingerprint.conf").write_text(pam_config, encoding="utf-8")
            if password_config is not None:
                (shell / "pam/password.conf").write_text(password_config, encoding="utf-8")
            probe = shell / "lock_probe.qml"
            probe.write_text(
                'import QtQuick\nimport Quickshell\nShellRoot {\n'
                '  Lock { id: locker }\n'
                '  Component.onCompleted: {\n'
                '    Conf.setSection("ui", "lockFingerprint", true);\n'
                f'    {steps}\n'
                '  }\n'
                f'  {extra}\n'
                '  Timer { running: true; interval: 1000; onTriggered: {\n'
                f'    console.log("FP_PROBE", {check}); Qt.quit();\n'
                '  } }\n'
                '}\n',
                encoding="utf-8",
            )
            env = dict(os.environ, HOME=tmp, XDG_CONFIG_HOME=str(root / "config"),
                       XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
                       DBUS_SESSION_BUS_ADDRESS=f"unix:path={runtime}/missing-bus")
            env.pop("WAYLAND_DISPLAY", None)
            result = subprocess.run(
                [QS, "-p", str(probe), "--no-color"], env=env,
                capture_output=True, text=True, timeout=15, check=False,
            )
            output = result.stdout + result.stderr
            self.assertEqual(result.returncode, 0, output)
            self.assertNotIn("TypeError", output)
            return output

    def test_fingerprint_success_unlocks(self):
        output = self.run_fingerprint_probe(
            "auth required pam_permit.so\n",
            "locker.locked = true; locker.startFingerprint();",
            "locker.locked, locker.fingerprintArmed",
        )
        self.assertIn("FP_PROBE false false", output)

    def test_fingerprint_failure_keeps_password_available(self):
        output = self.run_fingerprint_probe(
            "auth required pam_deny.so\n",
            "locker.locked = true; locker.startFingerprint();",
            'locker.locked, locker.checking, locker.fingerprintArmed, locker.fingerprintStatus',
        )
        self.assertIn("FP_PROBE true false false Fingerprint not verified", output)

    def test_fingerprint_is_opt_in(self):
        output = self.run_fingerprint_probe(
            "auth required pam_permit.so\n",
            'Conf.setSection("ui", "lockFingerprint", false);'
            " locker.locked = true; locker.startFingerprint();",
            "locker.locked, locker.fingerprintArmed",
        )
        self.assertIn("FP_PROBE true false", output)

    def test_password_unlocks_during_fingerprint_attempt(self):
        output = self.run_fingerprint_probe(
            "auth required pam_exec.so /bin/sleep 0.3\n",
            'locker.locked = true; locker.startFingerprint(); locker.submit("test");',
            "locker.locked, locker.checking",
            password_config="auth required pam_permit.so\n",
        )
        self.assertIn("FP_PROBE false false", output)

    def test_aborted_fingerprint_cannot_unlock_a_later_lock(self):
        output = self.run_fingerprint_probe(
            "auth required pam_exec.so /bin/sleep 0.3\n",
            "locker.locked = true; locker.startFingerprint();",
            "locker.locked, locker.fingerprintArmed",
            extra='Timer { running: true; interval: 50; onTriggered: { '
                  'locker.locked = false; locker.locked = true; } }',
        )
        self.assertIn("FP_PROBE true false", output)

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
                       XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
                       DBUS_SESSION_BUS_ADDRESS=f"unix:path={runtime}/missing-bus")
            env.pop("WAYLAND_DISPLAY", None)
            result = subprocess.run(
                [QS, "-p", str(probe), "--no-color"], env=env,
                capture_output=True, text=True, timeout=15, check=False,
            )
            output = result.stdout + result.stderr
            self.assertEqual(result.returncode, 0, output)
            self.assertIn("AUTH_PROBE false true true Authentication unavailable", output)


if __name__ == "__main__":
    unittest.main()
