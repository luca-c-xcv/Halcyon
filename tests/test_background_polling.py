import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "quickshell/scripts"


class NetworkStatusScriptTests(unittest.TestCase):
    def test_wifi_status_uses_cached_scan_results(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            nmcli = root / "nmcli"
            nmcli.write_text("""#!/bin/sh
printf '%s\\n' "$*" >> "$NMCLI_LOG"
case "$*" in
    '-t -f DEVICE,TYPE,STATE device') echo 'wlan0:wifi:connected' ;;
    '-g IP4.ADDRESS device show wlan0') echo '192.0.2.1/24' ;;
    '-t -f ACTIVE,SSID,SIGNAL device wifi list ifname wlan0 --rescan no')
        echo 'yes:Example:75' ;;
    *) exit 1 ;;
esac
""")
            nmcli.chmod(0o755)
            env = dict(os.environ, PATH=f"{root}:{os.environ['PATH']}",
                       NMCLI_LOG=str(root / "calls"))
            result = subprocess.run(
                ["bash", str(SCRIPTS / "network-status.sh")], env=env,
                capture_output=True, text=True, check=True)
            self.assertEqual(result.stdout, "wifi\twlan0\tExample\t75\t192.0.2.1\n")
            self.assertIn("device wifi list ifname wlan0 --rescan no",
                          (root / "calls").read_text())

    def test_microphone_query_reports_audio_failure(self):
        if not shutil.which("jq"):
            self.skipTest("jq is required")
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            pactl = root / "pactl"
            pactl.write_text("#!/bin/sh\nexit 1\n")
            pactl.chmod(0o755)
            env = dict(os.environ, PATH=f"{root}:{os.environ['PATH']}")
            result = subprocess.run(
                ["bash", str(SCRIPTS / "privacy-microphone.sh")], env=env,
                capture_output=True, text=True, check=False)
            self.assertNotEqual(result.returncode, 0)


@unittest.skipUnless(shutil.which("qs"), "Quickshell is required")
class BackgroundPollingTests(unittest.TestCase):
    def run_shell(self, root, env, timeout=10):
        runtime = root / "runtime"
        runtime.mkdir(mode=0o700)
        env = dict(os.environ, PATH=f"{root}:{os.environ['PATH']}",
                   HOME=str(root), XDG_CONFIG_HOME=str(root), XDG_RUNTIME_DIR=str(runtime),
                   QT_QPA_PLATFORM="offscreen", **env)
        return subprocess.run(["qs", "--path", str(root / "shell.qml")],
                              env=env, capture_output=True, text=True,
                              timeout=timeout, check=False)

    def test_shared_network_poll_and_unchanged_device_list(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ("Network.qml", "NetworkStatus.qml", "Devices.qml", "EventMonitor.qml"):
                shutil.copyfile(ROOT / "quickshell" / name, root / name)
            (root / "qmldir").write_text(
                "singleton Theme 1.0 Theme.qml\n"
                "singleton NetworkStatus 1.0 NetworkStatus.qml\n"
                "singleton Devices 1.0 Devices.qml\n"
                "EventMonitor 1.0 EventMonitor.qml\n"
                "Network 1.0 Network.qml\n")
            (root / "Theme.qml").write_text("""
pragma Singleton
import QtQuick
import Quickshell
Singleton {
    property bool compact: false
    property string font: "Sans"
    property int barFontSize: 12
    property color critical: "red"
    property color text: "white"
}
""")
            (root / "shell.qml").write_text("""
import QtQuick
import Quickshell
ShellRoot {
    property Network first: Network {}
    property Network second: Network {}
    property var devices: Devices
    property int changes: 0
    Connections { target: Devices; function onListChanged() { changes++ } }
    Timer { interval: 600; running: true; onTriggered: Devices.refresh() }
    Timer { interval: 1200; running: true; onTriggered: Devices.refresh() }
    Timer {
        interval: 2200; running: true
        onTriggered: {
            if (first.kind !== "wifi" || second.ssid !== "Example"
                || first.ip !== "192.0.2.1" || changes !== 2
                || Devices.list.length !== 1 || Devices.list[0].label !== "Changed")
                Qt.exit(1);
            else Qt.quit();
        }
    }
}
""")
            scripts = root / "scripts"
            scripts.mkdir()
            status = scripts / "network-status.sh"
            status.write_text(
                '#!/bin/sh\nprintf "poll\\n" >> "$POLL_LOG"\n'
                'printf "wifi\\twlan0\\tExample\\t75\\t192.0.2.1\\n"\n')
            status.chmod(0o755)
            lsblk = root / "lsblk"
            lsblk.write_text("""#!/bin/sh
echo call >> "$LSBLK_LOG"
count=$(wc -l < "$LSBLK_LOG")
label=Original
if [ "$count" -ge 3 ]; then label=Changed; fi
printf '{"blockdevices":[{"type":"disk","hotplug":true,"path":"/dev/test","fstype":"vfat","label":"%s"}]}\\n' "$label"
""")
            lsblk.chmod(0o755)
            gdbus = root / "gdbus"
            gdbus.write_text("#!/bin/sh\nexec sleep 10\n")
            gdbus.chmod(0o755)
            result = self.run_shell(root, {"POLL_LOG": str(root / "polls"),
                                           "LSBLK_LOG": str(root / "devices")})
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertEqual((root / "polls").read_text().splitlines(), ["poll"])
            self.assertEqual(len((root / "devices").read_text().splitlines()), 3)

    def test_device_and_network_events_refresh_views(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ("NetworkStatus.qml", "Devices.qml", "EventMonitor.qml"):
                shutil.copyfile(ROOT / "quickshell" / name, root / name)
            (root / "qmldir").write_text(
                "singleton NetworkStatus 1.0 NetworkStatus.qml\n"
                "singleton Devices 1.0 Devices.qml\n"
                "EventMonitor 1.0 EventMonitor.qml\n")
            (root / "shell.qml").write_text("""
import QtQuick
import Quickshell
ShellRoot {
    property var net: NetworkStatus
    property var disks: Devices
    Timer {
        interval: 2200; running: true
        onTriggered: {
            if (NetworkStatus.ssid !== "Changed" || Devices.list.length !== 1
                || Devices.list[0].label !== "Changed") Qt.exit(1);
            else Qt.quit();
        }
    }
}
""")
            scripts = root / "scripts"
            scripts.mkdir()
            status = scripts / "network-status.sh"
            status.write_text("""#!/bin/sh
echo call >> "$POLL_LOG"
count=$(wc -l < "$POLL_LOG")
name=Original
if [ "$count" -eq 1 ]; then sleep 1; fi
if [ "$count" -ge 2 ]; then name=Changed; fi
printf 'wifi\\twlan0\\t%s\\t75\\t192.0.2.1\\n' "$name"
""")
            status.chmod(0o755)
            lsblk = root / "lsblk"
            lsblk.write_text("""#!/bin/sh
echo call >> "$LSBLK_LOG"
count=$(wc -l < "$LSBLK_LOG")
label=Original
if [ "$count" -eq 1 ]; then sleep 1; fi
if [ "$count" -ge 2 ]; then label=Changed; fi
printf '{"blockdevices":[{"type":"disk","hotplug":true,"path":"/dev/test","fstype":"vfat","label":"%s"}]}\\n' "$label"
""")
            lsblk.chmod(0o755)
            gdbus = root / "gdbus"
            gdbus.write_text("""#!/bin/sh
sleep 0.6
case "$*" in
    *NetworkManager*) echo '/org/freedesktop/NetworkManager/Devices/1: org.freedesktop.DBus.Properties.PropertiesChanged' ;;
    *UDisks2*) echo '/org/freedesktop/UDisks2/block_devices/test: org.freedesktop.DBus.Properties.PropertiesChanged' ;;
esac
exec sleep 10
""")
            gdbus.chmod(0o755)
            result = self.run_shell(root, {"POLL_LOG": str(root / "polls"),
                                           "LSBLK_LOG": str(root / "devices")})
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertEqual(len((root / "polls").read_text().splitlines()), 2)
            self.assertEqual(len((root / "devices").read_text().splitlines()), 2)

    def test_statistics_run_only_while_consumed(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ("Stats.qml", "StatsConsumer.qml", "StatsView.qml"):
                shutil.copyfile(ROOT / "quickshell" / name, root / name)
            (root / "qmldir").write_text(
                "singleton Stats 1.0 Stats.qml\nStatsConsumer 1.0 StatsConsumer.qml\n"
                "StatsView 1.0 StatsView.qml\nsingleton Theme 1.0 Theme.qml\n")
            (root / "Theme.qml").write_text("""
pragma Singleton
import QtQuick
import Quickshell
Singleton {
    property int md: 8
    property bool compact: false
    property string font: "Sans"
    property int barFontSize: 12
    property color critical: "red"
    property color warning: "yellow"
    property color text: "white"
}
""")
            (root / "shell.qml").write_text("""
import QtQuick
import Quickshell
ShellRoot {
    id: shell
    property bool showing: false
    property Window testWindow: Window {
        visible: true
        Item {
            visible: shell.showing
            StatsView {}
        }
    }
    Timer { interval: 300; running: true; onTriggered: showing = true }
    Timer { interval: 2600; running: true; onTriggered: showing = false }
    Timer {
        interval: 2900; running: true
        onTriggered: if (Stats.consumers !== 0 || Stats.prev !== null) Qt.exit(1)
    }
    Timer { interval: 3200; running: true; onTriggered: showing = true }
    Timer {
        interval: 3700; running: true
        onTriggered: {
            if (Stats.consumers !== 1 || Stats.prev === null) Qt.exit(1);
            else Qt.quit();
        }
    }
}
""")
            scripts = root / "scripts"
            scripts.mkdir()
            stats = scripts / "stats.sh"
            stats.write_text('#!/bin/sh\necho call >> "$STATS_LOG"\n'
                             'echo "100 50 500 1000 50000 100 200"\n')
            stats.chmod(0o755)
            result = self.run_shell(root, {"STATS_LOG": str(root / "polls")})
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertEqual(len((root / "polls").read_text().splitlines()), 3)

    def test_network_polling_recovers_when_monitor_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ("NetworkStatus.qml", "EventMonitor.qml"):
                shutil.copyfile(ROOT / "quickshell" / name, root / name)
            (root / "qmldir").write_text(
                "singleton NetworkStatus 1.0 NetworkStatus.qml\nEventMonitor 1.0 EventMonitor.qml\n")
            (root / "shell.qml").write_text("""
import QtQuick
import Quickshell
ShellRoot {
    property var net: NetworkStatus
    Timer {
        interval: 11000; running: true
        onTriggered: {
            if (NetworkStatus.ssid !== "Reconnected") Qt.exit(1);
            else Qt.quit();
        }
    }
}
""")
            scripts = root / "scripts"
            scripts.mkdir()
            status = scripts / "network-status.sh"
            status.write_text("""#!/bin/sh
echo call >> "$POLL_LOG"
count=$(wc -l < "$POLL_LOG")
name=Original
if [ "$count" -ge 2 ]; then name=Recovered; fi
if [ "$count" -ge 3 ]; then name=Reconnected; fi
printf 'wifi\\twlan0\\t%s\\t75\\t192.0.2.1\\n' "$name"
""")
            status.chmod(0o755)
            gdbus = root / "gdbus"
            gdbus.write_text("""#!/bin/sh
echo start >> "$MONITOR_LOG"
count=$(wc -l < "$MONITOR_LOG")
if [ "$count" -eq 1 ]; then exit 1; fi
exec sleep 10
""")
            gdbus.chmod(0o755)
            result = self.run_shell(root, {"POLL_LOG": str(root / "polls"),
                                           "MONITOR_LOG": str(root / "monitor")}, timeout=15)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertGreaterEqual(len((root / "polls").read_text().splitlines()), 3)
            self.assertEqual(len((root / "monitor").read_text().splitlines()), 2)

    def test_microphone_events_and_camera_stream_update_indicators(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ("Privacy.qml", "EventMonitor.qml"):
                shutil.copyfile(ROOT / "quickshell" / name, root / name)
            (root / "qmldir").write_text(
                "singleton Privacy 1.0 Privacy.qml\nEventMonitor 1.0 EventMonitor.qml\n")
            (root / "shell.qml").write_text("""
import QtQuick
import Quickshell
ShellRoot {
    property var privacy: Privacy
    Timer {
        interval: 2200; running: true
        onTriggered: {
            if (Privacy.micApps.join() !== "Meeting"
                || Privacy.camApps.join() !== "Camera") Qt.exit(1);
            else Qt.quit();
        }
    }
}
""")
            scripts = root / "scripts"
            scripts.mkdir()
            (scripts / "privacy-microphone.sh").write_text("""#!/bin/bash
echo call >> "$MIC_LOG"
count=$(wc -l < "$MIC_LOG")
if [ "$count" -ge 2 ]; then printf 'mic\\tMeeting\\n'; fi
""")
            (scripts / "privacy-cameras.py").write_text(
                'import time\nprint(\'["Camera"]\', flush=True)\ntime.sleep(10)\n')
            pactl = root / "pactl"
            pactl.write_text("""#!/bin/sh
sleep 0.6
echo "Event 'new' on source-output #1"
exec sleep 10
""")
            pactl.chmod(0o755)
            result = self.run_shell(root, {"MIC_LOG": str(root / "mic")})
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertEqual(len((root / "mic").read_text().splitlines()), 2)


if __name__ == "__main__":
    unittest.main()
