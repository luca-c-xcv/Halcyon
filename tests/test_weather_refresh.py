import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


@unittest.skipUnless(shutil.which("qs"), "Quickshell is required")
class WeatherRefreshTests(unittest.TestCase):
    def test_only_weather_changes_refetch_including_while_busy(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "Weather.qml").write_text(
                (ROOT / "quickshell/Weather.qml").read_text())
            (root / "qmldir").write_text(
                "singleton Conf 1.0 Conf.qml\nsingleton Weather 1.0 Weather.qml\n")
            (root / "Conf.qml").write_text("""
pragma Singleton
import QtQuick
import Quickshell
Singleton {
    property var data: ({weather: {city: "", units: "C"}, other: 0})
    readonly property var weather: data.weather
}
""")
            (root / "shell.qml").write_text("""
import QtQuick
import Quickshell
ShellRoot {
    property var service: Weather
    Timer {
        interval: 200; running: true
        onTriggered: Conf.data = {weather: {city: "Paris", units: "C"}, other: 0}
    }
    Timer {
        interval: 6000; running: true
        onTriggered: Conf.data = {weather: {city: "Paris", units: "C"}, other: 1}
    }
    Timer { interval: 8000; running: true; onTriggered: Qt.quit() }
}
""")
            curl = root / "curl"
            curl.write_text('#!/bin/sh\nprintf "%s\\n" "$*" >> "$CURL_LOG"\nsleep 2\n')
            curl.chmod(0o755)
            runtime = root / "runtime"
            runtime.mkdir(mode=0o700)
            env = dict(os.environ, PATH=f"{root}:{os.environ['PATH']}",
                       HOME=tmp, XDG_CONFIG_HOME=tmp, XDG_RUNTIME_DIR=str(runtime),
                       QT_QPA_PLATFORM="offscreen", CURL_LOG=str(root / "requests"))
            result = subprocess.run(
                ["qs", "--path", str(root / "shell.qml")], env=env,
                capture_output=True, text=True, timeout=15, check=False)
            self.assertEqual(result.returncode, 0, result.stderr)
            requests = (root / "requests").read_text().splitlines()
            self.assertEqual(len(requests), 2, result.stderr)
            self.assertIn("https://wttr.in/?format=j1", requests[0])
            self.assertIn("https://wttr.in/Paris?format=j1", requests[1])


if __name__ == "__main__":
    unittest.main()
