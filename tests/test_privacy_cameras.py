import importlib.util
import json
from pathlib import Path
import select
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "quickshell/scripts/privacy-cameras.py"
spec = importlib.util.spec_from_file_location("privacy_cameras", SCRIPT)
privacy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(privacy)


class PrivacyCameraTests(unittest.TestCase):
    def test_scans_and_deduplicates_camera_processes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for pid, name, targets in (
                ("1", "browser", ["/dev/video0", "/dev/video1"]),
                ("2", "browser", ["/dev/video0"]),
                ("3", "pipewire", ["/dev/video0"]),
                ("4", "wireplumber", ["/dev/video1"]),
                ("5", "editor", ["/tmp/file"]),
                ("6", "meeting", ["/dev/video2"]),
            ):
                process = root / pid
                (process / "fd").mkdir(parents=True)
                (process / "comm").write_text(name + "\n")
                for index, target in enumerate(targets):
                    (process / "fd" / str(index)).symlink_to(target)
            (root / "7").mkdir()  # A process can exit during the scan.
            (root / "not-a-pid").mkdir()

            self.assertEqual(privacy.camera_apps(root), ["browser", "meeting"])

    def test_no_cameras(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(privacy.camera_apps(Path(tmp)), [])

    def test_watch_emits_multiple_snapshots(self):
        proc = subprocess.Popen([sys.executable, "-u", str(SCRIPT), "--watch"],
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        try:
            for _ in range(2):
                self.assertTrue(select.select([proc.stdout], [], [], 5)[0])
                self.assertIsInstance(json.loads(proc.stdout.readline()), list)
            self.assertIsNone(proc.poll())
        finally:
            proc.terminate()
            proc.communicate(timeout=5)


if __name__ == "__main__":
    unittest.main()
