#!/usr/bin/env python3
import json
import os
from pathlib import Path
import signal
import shutil
import subprocess
import tempfile
import time
import unittest


ROOT = Path(__file__).resolve().parents[1]


class IsolatedTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.home = self.base / "home"
        self.home.mkdir()
        self.temp = self.base / "temp"
        self.temp.mkdir()
        for name in ("date", "dirname", "grep", "sed", "tr", "mkdir", "cp", "mv", "chmod"):
            (self.bin / name).symlink_to(shutil.which(name))
        self.env = {
            "PATH": str(self.bin),
            "HOME": str(self.home),
            "USER": "installer-test",
            "TMPDIR": str(self.temp),
            "LC_ALL": "C",
        }
        self.stub("id", 'echo "installer-test video"')

    def stub(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body + "\n")
        path.chmod(0o755)

    def run_script(self, path, *args):
        return subprocess.run(
            ["/bin/bash", str(path), *args],
            env=self.env,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=15,
        )

    def test_fresh_all_dry_run_has_no_filesystem_effects(self):
        self.stub("apt-get", "exit 0")
        result = self.run_script(ROOT / "install.sh", "--all", "--dry-run", "--yes")
        self.assertEqual(result.returncode, 0, result.stdout)
        for expected in (
            "sudo apt-get install -y hyprland",
            "Building Quickshell from source",
            "Installing SauceCodePro Nerd Font",
            "Installing Strata file manager",
            "strata-install.sh",
        ):
            self.assertIn(expected, result.stdout)
        self.assertEqual(list(self.temp.iterdir()), [])
        self.assertEqual(list(self.home.iterdir()), [])

    def test_bulk_failure_retries_packages_and_reports_failure(self):
        self.stub("apt-get", "exit 0")
        self.stub("Hyprland", "exit 0")
        self.env["PACKAGE_LOG"] = str(self.base / "packages")
        self.stub(
            "sudo",
            'echo "$*" >> "$PACKAGE_LOG"\n'
            'case "$*" in *"install -y network-manager "*) exit 1 ;; '
            '*"install -y seahorse") exit 1 ;; esac\nexit 0',
        )
        result = self.run_script(ROOT / "install.sh", "--deps", "--yes")
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn("Could not install package 'seahorse'", result.stdout)
        self.assertIn("install -y network-manager\n", Path(self.env["PACKAGE_LOG"]).read_text())
        self.assertIn("Incomplete steps: dependencies", result.stdout)
        self.assertIn("Installing Quickshell config", result.stdout)

    def test_declined_sudo_prompt_still_installs_config(self):
        self.stub("apt-get", "exit 0")
        self.stub("sudo", "exit 99")
        result = subprocess.run(
            ["/bin/bash", str(ROOT / "install.sh"), "--deps", "--build-quickshell"],
            env=self.env, input="n\n", text=True, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, timeout=15,
        )
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("Skipped steps: dependencies quickshell-build", result.stdout)
        self.assertNotIn("Building Quickshell", result.stdout)
        self.assertTrue((self.home / ".config/quickshell/shell.qml").exists())

    def test_failed_font_download_does_not_skip_config_install(self):
        self.stub("curl", "exit 22")
        result = self.run_script(ROOT / "install.sh", "--font")
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn("Incomplete steps: font", result.stdout)
        self.assertTrue((self.home / ".config/quickshell/shell.qml").exists())

    def test_strata_without_desktop_entry_preserves_folder_default(self):
        strata = self.home / ".local/bin"
        strata.mkdir(parents=True)
        (strata / "strata").write_text("#!/bin/sh\n")
        (strata / "strata").chmod(0o755)
        self.env["MIME_LOG"] = str(self.base / "mime")
        self.stub("xdg-mime", ': > "$MIME_LOG"')
        result = self.run_script(ROOT / "install.sh", "--strata", "--yes")
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn("desktop entry is missing", result.stdout)
        self.assertFalse(Path(self.env["MIME_LOG"]).exists())

    def test_qt_theme_is_opt_in_and_dry_run_changes_nothing(self):
        self.stub("python3", "exit 1")
        plain = self.run_script(ROOT / "install.sh", "--all", "--dry-run", "--yes")
        self.assertNotIn("qt-accent.py", plain.stdout)
        result = self.run_script(ROOT / "install.sh", "--qt-theme", "--dry-run", "--yes")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("+ python3 " + str(ROOT / "quickshell/scripts/qt-accent.py") + " --setup", result.stdout)
        self.assertFalse((self.home / ".config/qt6ct").exists())

    def test_dry_run_uses_pinned_download_urls(self):
        result = self.run_script(ROOT / "install.sh", "--font", "--strata", "--dry-run", "--yes")
        self.assertIn("nerd-fonts/releases/download/v3.5.1/SourceCodePro.zip", result.stdout)
        self.assertIn("lgse/strata/v1.5.0/install.sh", result.stdout)
        self.assertNotIn("/latest/", result.stdout)
        self.assertNotIn("/strata/main/", result.stdout)

    def test_download_with_wrong_checksum_is_rejected(self):
        for name in ("sha256sum", "cut", "basename", "rm", "mktemp"):
            (self.bin / name).symlink_to(shutil.which(name))
        self.stub("curl", 'echo tampered > "$3"')
        self.stub("unzip", "exit 0")
        self.stub("bash", "echo STRATA-RAN")
        for option in ("--font", "--strata"):
            result = self.run_script(ROOT / "install.sh", option, "--yes")
            self.assertNotEqual(result.returncode, 0, result.stdout)
            self.assertIn("Checksum mismatch", result.stdout)
            self.assertNotIn("STRATA-RAN", result.stdout)
            self.assertFalse((self.home / ".local/share/fonts").exists())

    def test_missing_hyprland_package_stops_install(self):
        self.stub("apt-get", "exit 0")
        self.stub(
            "sudo",
            'case "$*" in *"install -y hyprland"*) exit 42 ;; esac\nexit 0',
        )
        result = self.run_script(ROOT / "install.sh", "--deps", "--yes")
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn("Hyprland could not be installed", result.stdout)
        self.assertNotIn("Installing Quickshell config", result.stdout)
        self.assertEqual(list(self.home.iterdir()), [])

    def test_backup_archive_is_private(self):
        config = self.base / "config" / "hypr"
        config.mkdir(parents=True)
        (config / "qs-settings.json").write_text("{}")
        env = dict(os.environ, HOME=str(self.home), XDG_CONFIG_HOME=str(self.base / "config"))
        result = subprocess.run(
            ["/bin/sh", str(ROOT / "quickshell/scripts/backup.sh"), "export", str(self.home)],
            env=env, text=True, capture_output=True, timeout=15, check=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(Path(result.stdout.strip()).stat().st_mode & 0o777, 0o600)

    def test_existing_configs_are_preserved_unless_replacement_requested(self):
        config = self.home / ".config"
        shell = config / "quickshell"
        shell.mkdir(parents=True)
        (shell / "custom").write_text("shell")
        hypr = config / "hypr"
        hypr.mkdir()
        (hypr / "hyprland.conf").write_text("hypr")
        (hypr / "hypridle.conf").write_text("idle")
        (hypr / "qs-settings.json").write_text("settings")
        portal = config / "xdg-desktop-portal"
        portal.mkdir()
        (portal / "hyprland-portals.conf").write_text("portal")

        result = self.run_script(ROOT / "install.sh", "--with-hypr")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual((shell / "custom").read_text(), "shell")
        self.assertEqual((hypr / "hyprland.conf").read_text(), "hypr")
        self.assertEqual((hypr / "hypridle.conf").read_text(), "idle")
        self.assertEqual((portal / "hyprland-portals.conf").read_text(), "portal")

        result = self.run_script(ROOT / "install.sh", "--with-hypr", "--replace-configs")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertTrue((shell / "shell.qml").exists())
        self.assertEqual(next(config.glob("quickshell.bak.*")).joinpath("custom").read_text(), "shell")
        for directory, name, original in (
            (hypr, "hyprland.conf", "hypr"),
            (hypr, "hypridle.conf", "idle"),
            (portal, "hyprland-portals.conf", "portal"),
        ):
            self.assertEqual(next(directory.glob(name + ".bak.*")).read_text(), original)
            self.assertNotEqual((directory / name).read_text(), original)
        self.assertEqual((hypr / "qs-settings.json").read_text(), "settings")

    def test_replacement_dry_run_does_not_change_configs(self):
        shell = self.home / ".config" / "quickshell"
        shell.mkdir(parents=True)
        (shell / "custom").write_text("shell")
        result = self.run_script(ROOT / "install.sh", "--dry-run", "--replace-configs")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("+ mv ", result.stdout)
        self.assertEqual((shell / "custom").read_text(), "shell")
        self.assertEqual(list(shell.parent.glob("quickshell.bak.*")), [])

    def test_existing_backup_is_never_overwritten(self):
        (self.bin / "date").unlink()
        self.stub("date", 'echo "fixed"')
        config = self.home / ".config"
        shell = config / "quickshell"
        shell.mkdir(parents=True)
        (shell / "custom").write_text("current")
        backup = config / "quickshell.bak.fixed"
        backup.mkdir()
        (backup / "custom").write_text("previous")
        result = self.run_script(ROOT / "install.sh", "--replace-configs")
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn("Backup already exists", result.stdout)
        self.assertEqual((shell / "custom").read_text(), "current")
        self.assertEqual((backup / "custom").read_text(), "previous")

    def test_slideshow_only_uses_pictures_wallpapers_folder(self):
        for name in ("find", "sort", "wc", "awk", "head", "cat"):
            (self.bin / name).symlink_to(shutil.which(name))
        self.stub("xdg-user-dir", 'echo "$HOME/Pictures"')
        pictures = self.home / "Pictures"
        for relative in ("Wallpapers/a.png", "Screenshots/shot.png", "Other/b.jpg", "c.png"):
            path = pictures / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("")
        (pictures / "Wallpapers/d.jpg").write_text("")
        seen = set()
        current = ""
        for _ in range(3):
            (self.home / ".config/hypr").mkdir(parents=True, exist_ok=True)
            (self.home / ".config/hypr/wallpaper").write_text(current)
            result = self.run_script(ROOT / "quickshell/scripts/slideshow.sh", "order")
            self.assertEqual(result.returncode, 0, result.stdout)
            current = result.stdout.strip()
            seen.add(current)
        self.assertEqual(
            seen,
            {str(pictures / "Wallpapers/a.png"), str(pictures / "Wallpapers/d.jpg")},
        )

    def test_supervisor_restarts_and_stops_after_clean_exit(self):
        self.env["COUNT_FILE"] = str(self.base / "count")
        self.stub("sleep", "exit 0")
        self.stub(
            "qs",
            'if [ -e "$COUNT_FILE" ]; then exit 0; fi\n'
            ': > "$COUNT_FILE"\nexit 1',
        )
        result = self.run_script(ROOT / "quickshell/scripts/qs-supervise.sh")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertTrue(Path(self.env["COUNT_FILE"]).exists())

    def test_supervisor_locks_again_after_crash_while_locked(self):
        runtime = self.base / "runtime"
        runtime.mkdir()
        self.env["XDG_RUNTIME_DIR"] = str(runtime)
        self.env["COUNT_FILE"] = str(self.base / "count")
        self.env["LOCK_LOG"] = str(self.base / "lock")
        self.stub("sleep", "exit 0")
        self.stub(
            "qs",
            'if [ "$1" = ipc ]; then echo "$*" >> "$LOCK_LOG"; exit 0; fi\n'
            'if [ -e "$COUNT_FILE" ]; then\n'
            '  i=0; while [ ! -e "$LOCK_LOG" ] && [ "$i" -lt 200000 ]; do i=$((i + 1)); done\n'
            '  exit 0\nfi\n'
            ': > "$COUNT_FILE"\nexit 1',
        )
        state = ROOT / "quickshell/scripts/lock-state.sh"
        subprocess.run([str(state), "set"], env=self.env, check=True)
        result = self.run_script(ROOT / "quickshell/scripts/qs-supervise.sh")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("ipc call lock lock", Path(self.env["LOCK_LOG"]).read_text())

    def test_supervisor_does_not_lock_after_crash_while_unlocked(self):
        runtime = self.base / "runtime"
        runtime.mkdir()
        self.env["XDG_RUNTIME_DIR"] = str(runtime)
        self.env["COUNT_FILE"] = str(self.base / "count")
        self.env["LOCK_LOG"] = str(self.base / "lock")
        self.stub("sleep", "exit 0")
        self.stub(
            "qs",
            'if [ "$1" = ipc ]; then echo "$*" >> "$LOCK_LOG"; exit 0; fi\n'
            'if [ -e "$COUNT_FILE" ]; then exit 0; fi\n'
            ': > "$COUNT_FILE"\nexit 1',
        )
        result = self.run_script(ROOT / "quickshell/scripts/qs-supervise.sh")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertFalse(Path(self.env["LOCK_LOG"]).exists())

    def test_supervisor_limits_crash_loop(self):
        self.env["NOTICE_FILE"] = str(self.base / "notice")
        self.env["EVENT_LOG"] = str(self.base / "events")
        self.stub("sleep", "exit 0")
        self.stub("qs", "exit 23")
        self.stub("notify-send", ': > "$NOTICE_FILE"')
        self.stub("logger", 'echo "$*" >> "$EVENT_LOG"')
        result = self.run_script(ROOT / "quickshell/scripts/qs-supervise.sh")
        self.assertEqual(result.returncode, 23, result.stdout)
        self.assertTrue(Path(self.env["NOTICE_FILE"]).exists())
        self.assertIn("exited unexpectedly with status 23", result.stdout)
        self.assertIn("gave up restarting", result.stdout)
        self.assertIn("halcyon-supervisor", Path(self.env["EVENT_LOG"]).read_text())

    def test_supervisor_terminates_its_child(self):
        self.env["CHILD_FILE"] = str(self.base / "child")
        self.stub("qs", 'echo "$$" > "$CHILD_FILE"\nexec /bin/sleep 30')
        process = subprocess.Popen(
            ["/bin/sh", str(ROOT / "quickshell/scripts/qs-supervise.sh")],
            env=self.env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        self.addCleanup(lambda: process.poll() is None and process.kill())
        child_file = Path(self.env["CHILD_FILE"])
        for _ in range(100):
            if child_file.exists() and child_file.stat().st_size:
                break
            time.sleep(0.01)
        self.assertTrue(child_file.exists())
        child = int(child_file.read_text())
        process.send_signal(signal.SIGTERM)
        self.assertEqual(process.wait(timeout=5), 0)
        with self.assertRaises(ProcessLookupError):
            os.kill(child, 0)

    def test_portal_recovers_failed_backend_after_import(self):
        self.env["PORTAL_LOG"] = str(self.base / "portal-log")
        self.stub("dbus-update-activation-environment", 'echo import >> "$PORTAL_LOG"')
        self.stub("systemctl", 'echo "$*" >> "$PORTAL_LOG"\nexit 0')
        result = self.run_script(ROOT / "quickshell/scripts/portal-start.sh")
        self.assertEqual(result.returncode, 0, result.stdout)
        lines = Path(self.env["PORTAL_LOG"]).read_text().splitlines()
        self.assertEqual(lines[0], "import")
        self.assertIn("--user reset-failed xdg-desktop-portal-hyprland.service", lines)
        self.assertIn("--user start --no-block xdg-desktop-portal-hyprland.service", lines)

    def test_portal_does_not_restart_healthy_backend(self):
        self.env["PORTAL_LOG"] = str(self.base / "portal-log")
        self.stub("dbus-update-activation-environment", "exit 0")
        self.stub("systemctl", 'echo "$*" >> "$PORTAL_LOG"\nexit 1')
        result = self.run_script(ROOT / "quickshell/scripts/portal-start.sh")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(len(Path(self.env["PORTAL_LOG"]).read_text().splitlines()), 1)

    def test_portal_failure_is_reported_to_journal(self):
        self.env["EVENT_LOG"] = str(self.base / "events")
        self.stub("dbus-update-activation-environment", "exit 1")
        self.stub("logger", 'echo "$*" >> "$EVENT_LOG"')
        result = self.run_script(ROOT / "quickshell/scripts/portal-start.sh")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Could not import", result.stdout)
        self.assertIn("halcyon-portal", Path(self.env["EVENT_LOG"]).read_text())
    def secret_setup(self, provider, installed):
        for name in ("awk", "mktemp", "cat", "rm", "jq"):
            (self.bin / name).symlink_to(shutil.which(name))
        for name in installed:
            self.stub(name, 'echo "${0##*/} $*" >> "$SECRET_LOG"')
        self.env["SECRET_LOG"] = str(self.base / "secret-log")
        self.env["XDG_CONFIG_HOME"] = str(self.base / "config")
        self.env["HALCYON_PORTALS_DIR"] = str(self.base / "portals")
        hypr = self.base / "config" / "hypr"
        hypr.mkdir(parents=True)
        (hypr / "qs-settings.json").write_text(json.dumps({"secrets": {"provider": provider}}))
        portals = self.base / "portals"
        portals.mkdir()
        for name in ("gnome-keyring", "kwallet"):
            (portals / (name + ".portal")).write_text("[portal]\n")
        portal_dir = self.base / "config" / "xdg-desktop-portal"
        portal_dir.mkdir()
        portal_conf = portal_dir / "hyprland-portals.conf"
        portal_conf.write_text(
            "[preferred]\ndefault=gtk\norg.freedesktop.impl.portal.Secret=old\n"
            "org.freedesktop.impl.portal.Screenshot=hyprland\n")
        return portal_conf

    def test_secret_service_starts_chosen_provider_and_routes_portal(self):
        portal_conf = self.secret_setup("kwallet", ["gnome-keyring-daemon", "ksecretd", "gdbus"])
        self.stub("gdbus", "exit 1")
        result = self.run_script(ROOT / "quickshell/scripts/secret-service.sh", "start")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(
            portal_conf.read_text(),
            "[preferred]\norg.freedesktop.impl.portal.Secret=kwallet\ndefault=gtk\n"
            "org.freedesktop.impl.portal.Screenshot=hyprland\n")
        for _ in range(100):
            log = Path(self.env["SECRET_LOG"])
            if log.exists() and log.read_text():
                break
            time.sleep(0.01)
        self.assertEqual(Path(self.env["SECRET_LOG"]).read_text().strip(), "ksecretd")

    def test_secret_service_auto_picks_first_installed(self):
        portal_conf = self.secret_setup("auto", ["ksecretd"])
        result = self.run_script(ROOT / "quickshell/scripts/secret-service.sh", "resolve")
        self.assertEqual(result.stdout.strip(), "kwallet")
        listed = self.run_script(ROOT / "quickshell/scripts/secret-service.sh", "list")
        self.assertEqual(listed.stdout, "kwallet\tKDE Wallet\n")
        self.assertIn("Secret=old", portal_conf.read_text())

    def test_secret_service_none_starts_nothing_and_clears_portal_choice(self):
        portal_conf = self.secret_setup("none", ["gnome-keyring-daemon"])
        result = self.run_script(ROOT / "quickshell/scripts/secret-service.sh", "start")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertFalse(Path(self.env["SECRET_LOG"]).exists())
        self.assertNotIn("Secret", portal_conf.read_text())

    def test_secret_service_falls_back_when_chosen_provider_is_missing(self):
        self.secret_setup("kwallet", ["gnome-keyring-daemon"])
        result = self.run_script(ROOT / "quickshell/scripts/secret-service.sh", "resolve")
        self.assertEqual(result.stdout.strip(), "gnome-keyring")


if __name__ == "__main__":
    unittest.main()
