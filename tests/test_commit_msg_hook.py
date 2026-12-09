import subprocess
import tempfile
import unittest
from pathlib import Path


HOOK = Path(__file__).resolve().parents[1] / ".githooks" / "commit-msg"


class CommitMessageHookTests(unittest.TestCase):
    def run_hook(self, message):
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8") as file:
            file.write(message)
            file.flush()
            return subprocess.run(
                [HOOK, file.name], capture_output=True, text=True, check=False
            )

    def test_accepts_type_prefix_and_wrapped_body(self):
        result = self.run_hook("feat: add settings panel\n\nAdd settings actions.\n")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_rejects_subject_without_type_prefix(self):
        result = self.run_hook("Add settings panel\n")
        self.assertNotEqual(result.returncode, 0)

    def test_rejects_subject_over_50_characters(self):
        result = self.run_hook("feat: " + "x" * 45 + "\n")
        self.assertNotEqual(result.returncode, 0)

    def test_rejects_body_line_over_80_characters(self):
        result = self.run_hook("feat: add settings\n\n" + "x" * 81 + "\n")
        self.assertNotEqual(result.returncode, 0)


if __name__ == "__main__":
    unittest.main()
