#!/usr/bin/env bash
# Halcyon installer. Run on the TARGET (Hyprland) machine, from inside this directory.
#
#   ./install.sh --all            everything below (recommended on a fresh setup): deps, Quickshell
#                                 (built from source if no package exists), font, wallpaper, Strata,
#                                 Hyprland config, and disabling conflicting notification daemons
#   ./install.sh                  install missing Quickshell and portal configs
#
# Options:
#   --deps               install dependencies with the system package manager (sudo)
#   --build-quickshell   build + install Quickshell from source if `qs` is still missing (part of --all)
#   --font               install the SauceCodePro Nerd Font into ~/.local/share/fonts
#   --strata             install the Strata file manager (SUPER+N) and make it the default for folders
#   --wallpaper          generate ~/.config/hypr/wallpapers/dark_minimal.png if missing
#   --with-hypr          install missing hyprland.conf and hypridle.conf
#                        (the lock screen is Quickshell's own Lock.qml, not hyprlock; hyprlock
#                        is installed only as a manual fallback, with no config shipped for it)
#   --disable-services   disable swaync/dunst/mako user services (they conflict with Quickshell)
#   --qt-theme           make qt6ct follow the Halcyon accent and light/dark theme (not part of --all;
#                        edits ~/.config/qt6ct/qt6ct.conf, keeping a timestamped backup)
#   --replace-configs    replace existing selected configs, keeping timestamped backups
#   --dry-run            print what would be done without changing anything
#   -y, --yes            do not ask for confirmation
#   -h, --help           show this help
#
# Existing files that get replaced are moved to *.bak.<timestamp>.
set -euo pipefail

do_deps=0 do_build=0 do_font=0 do_wall=0 do_hypr=0 do_disable=0 do_strata=0 do_qt=0 replace_configs=0
dry=0 assume_yes=0
# Optional steps are isolated by run_step: they report failures without stopping the config install.
fatal_status=70 skip_status=75 no_sudo=0 failed_steps="" skipped_steps=""
# Latest Quickshell release built by --build-quickshell; override with QUICKSHELL_REF.
quickshell_ref="${QUICKSHELL_REF:-v0.3.2}"
# Downloads are pinned and checked against SHA-256 sums; overriding a pin skips that check.
nerd_fonts_default=v3.5.1
nerd_fonts_version="${NERD_FONTS_VERSION:-$nerd_fonts_default}"
nerd_fonts_sha256=e0000bc77cd77279840d8613e98727548f81f291a571be0be8699c8e3be36fd3
strata_default=v1.5.0
strata_ref="${STRATA_REF:-$strata_default}"
strata_sha256=197389051400abf0acc4202c694961aeaaaafa42ebe002974029990f87ea36a2

usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; }

while [ $# -gt 0 ]; do
    case "$1" in
        --all) do_deps=1 do_build=1 do_font=1 do_wall=1 do_hypr=1 do_disable=1 do_strata=1 ;;
        --deps) do_deps=1 ;;
        --build-quickshell) do_build=1 ;;
        --font) do_font=1 ;;
        --strata) do_strata=1 ;;
        --wallpaper) do_wall=1 ;;
        --with-hypr) do_hypr=1 ;;
        --disable-services) do_disable=1 ;;
        --qt-theme) do_qt=1 ;;
        --replace-configs) replace_configs=1 ;;
        --dry-run) dry=1 ;;
        -y|--yes) assume_yes=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
    esac
    shift
done

src="$(cd "$(dirname "$0")" && pwd)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
stamp="$(date +%s)"
dest="$cfg/quickshell"

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
run()  { if [ "$dry" = 1 ]; then echo "+ $*"; else "$@"; fi; }
have() { command -v "$1" >/dev/null 2>&1; }
# verify_download FILE EXPECTED_SHA256 DEFAULT_REF USED_REF
verify_download() {
    [ "$dry" = 1 ] && return 0
    if [ "$3" != "$4" ]; then
        warn "Using $4 instead of the pinned $3; the download is not checksum-verified."
        return 0
    fi
    have sha256sum || { warn "sha256sum is missing; cannot verify the download."; return 1; }
    if [ "$(sha256sum "$1" | cut -d' ' -f1)" != "$2" ]; then
        warn "Checksum mismatch for $(basename "$1"); refusing to use it."
        return 1
    fi
}
temp_dir() {
    if [ "$dry" = 1 ]; then
        printf '%s/halcyon-dry-run\n' "${TMPDIR:-/tmp}"
    else
        mktemp -d
    fi
}

confirm() {
    [ "$assume_yes" = 1 ] || [ "$dry" = 1 ] && return 0
    read -r -p "$1 [y/N] " reply
    [[ "$reply" =~ ^[Yy]$ ]]
}

backup() {
    if [ -e "$1" ] || [ -L "$1" ]; then
        if [ -e "$1.bak.$stamp" ] || [ -L "$1.bak.$stamp" ]; then
            warn "Backup already exists: $1.bak.$stamp; refusing to replace $1."
            return 1
        fi
        run mv "$1" "$1.bak.$stamp"
        echo "Backed up $1 -> $1.bak.$stamp"
    fi
}

prepare_config() {
    if [ -e "$1" ] || [ -L "$1" ]; then
        if [ "$replace_configs" != 1 ]; then
            say "Preserving existing $1 (use --replace-configs to replace it)"
            return 1
        fi
        backup "$1" || exit 1
    fi
}

if [ "$EUID" -eq 0 ]; then
    echo "Do not run this as root; it uses sudo only where needed." >&2
    exit 1
fi

# ---------------------------------------------------------------- distro detection
pm=""
if have pacman; then pm=pacman
elif have dnf; then pm=dnf
elif have apt-get; then pm=apt
fi

install_pkgs() {
    case "$pm" in
        pacman) run sudo pacman -S --needed --noconfirm "$@" ;;
        dnf)    run sudo dnf install -y "$@" ;;
        apt)    run sudo apt-get install -y "$@" ;;
    esac
}

install_pkgs_safe() {
    install_pkgs "$@" && return 0
    warn "Bulk package installation failed; retrying packages individually."
    local package failed=0
    for package in "$@"; do
        if ! install_pkgs "$package"; then
            warn "Could not install package '$package'."
            failed=1
        fi
    done
    return "$failed"
}

# ---------------------------------------------------------------- dependencies
install_deps() {
    [ -n "$pm" ] || { warn "No supported package manager (pacman/dnf/apt); install deps manually."; return 1; }
    say "Installing dependencies with $pm"
    confirm "Run sudo $pm to install packages?" || { warn "Skipped dependencies."; return 75; }

    # The compositor is mandatory: abort here rather than finish with a desktop that cannot start.
    [ "$pm" = apt ] && run sudo apt-get update
    if ! have Hyprland; then
        install_pkgs hyprland || {
            warn "Hyprland could not be installed from your repositories (apt needs Ubuntu 25.10+/Debian testing); install it manually, then re-run."
            exit "$fatal_status"
        }
    fi

    case "$pm" in
        pacman)
            install_pkgs_safe hyprlock hypridle networkmanager network-manager-applet \
                pipewire pipewire-pulse wireplumber upower bluez blueman pavucontrol wofi swaybg flameshot \
                playerctl brightnessctl jq imagemagick unzip fontconfig git curl grim python polkit glib2 \
                wl-clipboard cliphist cups system-config-printer udisks2 xdg-utils xdg-desktop-portal \
                xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
                libnotify gnome-keyring polkit-gnome seahorse openssh sound-theme-freedesktop power-profiles-daemon || return 1
            have hyprsunset || install_pkgs hyprsunset || warn "hyprsunset not installed (night light)."
            if ! have qs; then
                if have yay; then run yay -S --needed --noconfirm quickshell || warn "Could not install quickshell with yay."
                elif have paru; then run paru -S --needed --noconfirm quickshell || warn "Could not install quickshell with paru."
                else install_pkgs quickshell || warn "quickshell not in repos; install it from the AUR or use --build-quickshell."
                fi
            fi
            ;;
        dnf)
            install_pkgs_safe hyprlock hypridle NetworkManager network-manager-applet \
                pipewire wireplumber upower bluez blueman pavucontrol wofi swaybg flameshot playerctl \
                brightnessctl jq ImageMagick unzip fontconfig git curl grim python3 polkit glib2 pulseaudio-utils \
                wl-clipboard cups system-config-printer udisks2 xdg-utils xdg-desktop-portal \
                xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
                libnotify gnome-keyring polkit-gnome seahorse openssh-server sound-theme-freedesktop power-profiles-daemon || return 1
            for p in cliphist hyprsunset; do
                have "$p" || install_pkgs "$p" || warn "$p could not be installed (install it manually)."
            done
            if ! have qs; then
                run sudo dnf copr enable -y errornointernet/quickshell \
                    && install_pkgs quickshell \
                    || warn "Could not install quickshell from COPR; try --build-quickshell."
            fi
            ;;
        apt)
            install_pkgs_safe network-manager network-manager-gnome pipewire wireplumber upower bluez blueman \
                pavucontrol wofi swaybg flameshot playerctl brightnessctl jq imagemagick \
                unzip fontconfig git curl grim python3 pkexec libglib2.0-bin pulseaudio-utils wl-clipboard cups system-config-printer udisks2 xdg-utils \
                xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
                libnotify-bin gnome-keyring libpam-gnome-keyring seahorse openssh-server hyprpolkitagent sound-theme-freedesktop power-profiles-daemon || return 1
            have hypridle || install_pkgs hypridle \
                || { warn "hypridle could not be installed; install it manually and re-run."; return 1; }
            have hyprlock || install_pkgs hyprlock \
                || warn "hyprlock is not in your apt repositories; install it manually for the fallback lock."
            for p in cliphist hyprsunset; do
                have "$p" || install_pkgs "$p" || warn "$p is not in your apt repositories (install it manually)."
            done
            # QtQuick.Effects (blurred lock screen) and plocate (launcher file search, optional)
            install_pkgs qml6-module-qtquick-effects || warn "qml6-module-qtquick-effects missing: the lock screen blur will not load."
            have plocate || install_pkgs plocate || warn "plocate not installed (launcher file search falls back to find)."
            if ! have qs && [ "$do_build" != 1 ]; then
                warn "quickshell is not packaged for apt; rerun with --build-quickshell."
            fi
            ;;
    esac

    # Brightness keys / slider use brightnessctl, which needs write access to the backlight (group "video")
    if ! id -nG "$USER" | tr ' ' '\n' | grep -qx video; then
        say "Adding $USER to the video group (brightness control); log out and in afterwards"
        run sudo usermod -aG video "$USER" || warn "Could not add $USER to the video group: brightness changes will fail."
    fi
}

# ---------------------------------------------------------------- build Quickshell
build_quickshell() {
    have qs && { say "Quickshell already installed ($(command -v qs))"; return; }
    say "Building Quickshell from source"
    case "$pm" in
        apt)
            install_pkgs_safe build-essential cmake ninja-build pkg-config git qt6-base-dev \
                qt6-base-private-dev qt6-declarative-dev qt6-declarative-private-dev \
                qt6-shadertools-dev qt6-wayland-dev qt6-wayland-private-dev \
                qml6-module-qtquick-controls libwayland-dev wayland-protocols libdrm-dev \
                libgbm-dev libegl-dev libgles-dev libpolkit-agent-1-dev libpolkit-gobject-1-dev \
                libglib2.0-dev qt6-svg-dev qt6-tools-dev libpipewire-0.3-dev libpam0g-dev libcli11-dev libjemalloc-dev \
                libxcb1-dev spirv-tools || return 1
            ;;
        dnf)
            install_pkgs_safe gcc-c++ cmake ninja-build pkgconf git qt6-qtbase-devel \
                qt6-qtbase-private-devel qt6-qtdeclarative-devel qt6-qtshadertools-devel \
                qt6-qtwayland-devel wayland-devel wayland-protocols-devel libdrm-devel \
                mesa-libgbm-devel pipewire-devel pam-devel cli11-devel jemalloc-devel spirv-tools || return 1
            ;;
        pacman)
            install_pkgs_safe base-devel cmake ninja git qt6-base qt6-declarative qt6-shadertools \
                qt6-wayland wayland wayland-protocols libdrm pipewire cli11 jemalloc || return 1
            ;;
        *) warn "Unknown distro: install the Quickshell build dependencies manually." ;;
    esac
    local tmp
    tmp="$(temp_dir)"
    run git clone --depth 1 --branch "$quickshell_ref" https://github.com/quickshell-mirror/quickshell.git "$tmp/quickshell"
    run cmake -GNinja -B "$tmp/quickshell/build" -S "$tmp/quickshell" \
        -DCMAKE_BUILD_TYPE=Release -DCRASH_REPORTER=OFF -DCRASH_HANDLER=OFF
    run cmake --build "$tmp/quickshell/build"
    run sudo cmake --install "$tmp/quickshell/build"
    run rm -rf "$tmp"
}

# ---------------------------------------------------------------- font
install_font() {
    if have fc-list && fc-list | grep -qi "SauceCodePro Nerd Font Propo"; then
        say "Nerd Font already installed"
        return
    fi
    say "Installing SauceCodePro Nerd Font"
    local tmp
    tmp="$(temp_dir)"
    run curl -fL -o "$tmp/font.zip" \
        "https://github.com/ryanoasis/nerd-fonts/releases/download/$nerd_fonts_version/SourceCodePro.zip"
    verify_download "$tmp/font.zip" "$nerd_fonts_sha256" "$nerd_fonts_default" "$nerd_fonts_version" \
        || { run rm -rf "$tmp"; return 1; }
    run mkdir -p "$HOME/.local/share/fonts/SauceCodePro"
    run unzip -o -q "$tmp/font.zip" -d "$HOME/.local/share/fonts/SauceCodePro"
    run fc-cache -f
    run rm -rf "$tmp"
}

# ---------------------------------------------------------------- file manager
install_strata() {
    if [ -x "$HOME/.local/bin/strata" ]; then
        say "Strata already installed"
    else
        say "Installing Strata file manager (upstream installer, https://github.com/lgse/strata)"
        local tmp
        tmp="$(temp_dir)"
        run curl -fsSL -o "$tmp/strata-install.sh" \
            "https://raw.githubusercontent.com/lgse/strata/$strata_ref/install.sh"
        verify_download "$tmp/strata-install.sh" "$strata_sha256" "$strata_default" "$strata_ref" \
            || { run rm -rf "$tmp"; return 1; }
        # folders + menu entry + "Open file location"; leave the portal file chooser and udiskie alone
        if ! run bash "$tmp/strata-install.sh" --with-desktop-entry --with-folder-association --with-file-manager \
            --without-file-chooser --without-omarchy-keybinds --without-udiskie-unlock \
            ; then
            warn "Strata installation failed; the folder default was not changed by Halcyon."
            run rm -rf "$tmp"
            return 1
        fi
        run rm -rf "$tmp"
    fi
    if [ "$dry" != 1 ]; then
        local dir found=0
        local data_dirs="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
        local -a dirs
        IFS=: read -r -a dirs <<< "$data_dirs"
        for dir in "${dirs[@]}"; do
            [ -f "$dir/applications/io.github.lgse.Strata.desktop" ] && found=1 && break
        done
        if [ ! -x "$HOME/.local/bin/strata" ] || [ "$found" = 0 ]; then
            warn "Strata or its desktop entry is missing; the folder default was not changed by Halcyon."
            return 1
        fi
    fi
    if [ "$dry" != 1 ] && ! have xdg-mime; then
        warn "xdg-mime is missing; cannot set the Strata folder default."
        return 1
    fi
    run xdg-mime default io.github.lgse.Strata.desktop inode/directory \
        || { warn "Could not set Strata as the default folder handler."; return 1; }
}

# ---------------------------------------------------------------- wallpaper
make_wallpaper() {
    local wall="$cfg/hypr/wallpapers/dark_minimal.png"
    [ -e "$wall" ] && { say "Wallpaper already present"; return; }
    local im=""
    if have magick; then im=magick; elif have convert; then im=convert; fi
    if [ -z "$im" ]; then warn "ImageMagick missing; wallpaper not generated."; return; fi
    say "Generating wallpaper $wall"
    run mkdir -p "$(dirname "$wall")"
    run "$im" -size 1920x1080 'gradient:#0c0c0c-#1a1a1a' "$wall"
}

# ---------------------------------------------------------------- conflicting services
disable_services() {
    have systemctl || return 0
    for s in swaync dunst mako waybar; do
        if systemctl --user list-unit-files "$s.service" 2>/dev/null | grep -q "^$s.service"; then
            say "Disabling user service $s"
            run systemctl --user disable --now "$s.service" || true
        fi
    done
    for p in swaync dunst mako waybar; do
        if pgrep -x "$p" >/dev/null 2>&1; then
            warn "$p is currently running; stop it (log out/in) so Quickshell can own notifications."
        fi
    done
}

# ---------------------------------------------------------------- qt6ct theme
install_qt_theme() {
    have python3 || { warn "python3 is required for --qt-theme"; return 1; }
    have qt6ct || warn "qt6ct is not installed; install it for Qt apps to use the scheme"
    say "Configuring qt6ct to follow the Halcyon theme"
    run python3 "$src/quickshell/scripts/qt-accent.py" --setup
    # a Plasma session puts the original kdeglobals back (see kdeglobals-session.py)
    local hook="$cfg/plasma-workspace/env/halcyon-kdeglobals.sh"
    say "Installing the Plasma session hook $hook"
    run mkdir -p "$cfg/plasma-workspace/env"
    if [ "$dry" = 1 ]; then
        echo "+ write $hook"
    else
        printf '%s\n' '#!/bin/sh' \
            '# Plasma session: put the original kdeglobals back if a Halcyon session replaced it' \
            'python3 "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/scripts/kdeglobals-session.py" plasma' > "$hook"
    fi
}

# ---------------------------------------------------------------- install config
install_config() {
    prepare_config "$dest" || return 0
    say "Installing Quickshell config to $dest"
    run mkdir -p "$dest"
    run cp -r "$src"/quickshell/. "$dest"/
    run chmod +x "$dest"/scripts/*.sh
}

install_portal_config() {
    local portal="$cfg/xdg-desktop-portal/hyprland-portals.conf"
    prepare_config "$portal" || return 0
    say "Installing XDG Desktop Portal config to $portal"
    run mkdir -p "$cfg/xdg-desktop-portal"
    run cp "$src/xdg-desktop-portal/hyprland-portals.conf" "$portal"
}

install_hypr() {
    say "Installing Hyprland config to $cfg/hypr"
    run mkdir -p "$cfg/hypr"
    if prepare_config "$cfg/hypr/hyprland.conf"; then
        run cp "$src/hypr/hyprland.conf" "$cfg/hypr/hyprland.conf"
    fi
    # sourced by hyprland.conf; the Settings window fills it in
    [ -e "$cfg/hypr/qs-settings.conf" ] || { [ "$dry" = 1 ] && echo "+ touch $cfg/hypr/qs-settings.conf" || echo "# generated by Quickshell Settings" > "$cfg/hypr/qs-settings.conf"; }
    [ -e "$cfg/hypr/qs-windowrules.conf" ] || { [ "$dry" = 1 ] && echo "+ touch $cfg/hypr/qs-windowrules.conf" || echo "# generated by Quickshell Settings" > "$cfg/hypr/qs-windowrules.conf"; }
    for f in hypridle.conf; do
        if prepare_config "$cfg/hypr/$f"; then
            run cp "$src/hypr/$f" "$cfg/hypr/$f"
        fi
    done
}

# ---------------------------------------------------------------- main
# Runs an optional step in a subshell with errexit on, so its failure is recorded
# and the remaining steps still run. Status 70 aborts the whole installer; 75 means
# the user declined.
run_step() {
    local name="$1" status=0
    shift
    set +e
    ( set -e; "$@" )
    status=$?
    set -e
    case "$status" in
        0) ;;
        "$fatal_status") exit 1 ;;
        "$skip_status")
            skipped_steps="$skipped_steps $name"
            [ "$name" != dependencies ] || no_sudo=1
            ;;
        *)
            warn "Step '$name' did not complete."
            failed_steps="$failed_steps $name"
            ;;
    esac
}

[ "$do_deps" != 1 ]    || run_step dependencies install_deps
if [ "$do_build" = 1 ]; then
    if [ "$no_sudo" = 1 ]; then
        warn "Skipping the Quickshell build: it needs sudo, which was declined."
        skipped_steps="$skipped_steps quickshell-build"
    else
        run_step quickshell-build build_quickshell
    fi
fi
[ "$do_font" != 1 ]    || run_step font install_font
[ "$do_wall" != 1 ]    || run_step wallpaper make_wallpaper
[ "$do_strata" != 1 ]  || run_step strata install_strata
[ "$do_disable" != 1 ] || run_step services disable_services
install_config
install_portal_config
[ "$do_qt" != 1 ]      || run_step qt-theme install_qt_theme
if [ "$do_hypr" = 1 ]; then
    install_hypr
else
    say "Merge the 'qs' lines and the final 'source' line from hypr/hyprland.conf into your own config (or rerun with --with-hypr)."
fi

say "Checking tools"
for cmd in qs hyprctl hypridle nmcli pavucontrol wofi swaybg flameshot pactl playerctl \
        brightnessctl nm-connection-editor localectl notify-send paplay blueman-manager \
        powerprofilesctl cliphist wl-copy; do
    have "$cmd" || warn "'$cmd' not found"
done

echo
if [ -n "$skipped_steps" ]; then
    warn "Skipped steps:$skipped_steps"
fi
if [ -n "$failed_steps" ]; then
    warn "Incomplete steps:$failed_steps. Fix the reported errors and re-run the installer."
    exit 1
fi
say "Done. Test with: qs   (QML errors print in the terminal)"
echo "Then reload Hyprland (SUPER+SHIFT+R) or log out and back in."
