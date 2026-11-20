#!/usr/bin/env bash
# Runs INSIDE the image chroot (called by build-iso.sh). Installs and configures
# everything that ends up in the CyberDeck OS live system and installed system.
set -euo pipefail
SRC=/tmp/cyberdeck
# shellcheck source=../config/build.conf
source "$SRC/config/build.conf"
export DEBIAN_FRONTEND=noninteractive
log() { echo "[chroot $(date +%T)] $*"; }
# Install packages, retrying the whole step if a mirror hiccup still breaks it.
aptin() {
    local i
    for i in 1 2 3; do
        apt-get install -y --no-install-recommends "$@" && return 0
        log "apt-get install failed (attempt $i), retrying"
        sleep 20; apt-get update || true
    done
    return 1
}

# Don't start services inside the chroot.
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d
chmod +x /usr/sbin/policy-rc.d

# --- apt sources: Ubuntu official archive only ---
rm -f /etc/apt/sources.list
cat > /etc/apt/sources.list.d/ubuntu.sources <<EOF
Types: deb
URIs: $MIRROR
Suites: $RELEASE $RELEASE-updates
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: deb
URIs: $SECURITY_MIRROR
Suites: $RELEASE-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
cp "$SRC"/packages/apt/*.pref /etc/apt/preferences.d/

# Mirrors sometimes serve a truncated file mid-sync; retry downloads instead of failing the build.
echo 'Acquire::Retries "5";' > /etc/apt/apt.conf.d/80-cyberdeck-retries

# 32-bit libraries for Wine (32-bit .exe files) and Steam.
dpkg --add-architecture i386

log "apt update + upgrade"
apt-get update
apt-get -y full-upgrade
apt-get install -y --no-install-recommends ca-certificates wget gnupg

# --- vendor signed apt repos (packages/apt/repos.conf): verify each key's fingerprint ---
install -d -m 0755 /etc/apt/keyrings
trim() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; echo "${s%"${s##*[![:space:]]}"}"; }
while IFS='|' read -r name key_url fpr uri suite comps allowed; do
    name=$(trim "$name"); [[ -z "$name" || "$name" == \#* ]] && continue
    key_url=$(trim "$key_url"); fpr=$(trim "$fpr"); uri=$(trim "$uri")
    suite=$(trim "$suite"); comps=$(trim "$comps"); allowed=$(trim "$allowed")
    log "Adding vendor repo: $name"
    keyfile="/etc/apt/keyrings/$name.asc"
    wget -q "$key_url" -O "$keyfile"
    GNUPGHOME=$(mktemp -d); export GNUPGHOME
    got=$(gpg -n -q --import --import-options import-show "$keyfile" 2>/dev/null \
          | awk '/^pub/{getline; gsub(/[[:space:]]/,""); print; exit}' || true)
    rm -rf "$GNUPGHOME"; unset GNUPGHOME
    if [[ "$got" != "$fpr" ]]; then
        echo "$name key fingerprint mismatch: expected $fpr, got '$got'" >&2
        exit 1
    fi
    host=$(echo "$uri" | sed -E 's#^[a-z]+://([^/]+).*#\1#')
    cat > "/etc/apt/sources.list.d/$name.sources" <<EOF
Types: deb
URIs: $uri
Suites: $suite
Components: $comps
Architectures: amd64
Signed-By: $keyfile
EOF
    # Only the listed packages may come from this repo; everything else stays on Ubuntu's archive.
    cat > "/etc/apt/preferences.d/50-$name.pref" <<EOF
Package: *
Pin: origin $host
Pin-Priority: 1

Package: $allowed
Pin: origin $host
Pin-Priority: 1000
EOF
done < "$SRC/packages/apt/repos.conf"
apt-get update

# --- locale ---
apt-get install -y --no-install-recommends locales
sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen
update-locale LANG=en_US.UTF-8

# --- packages ---
log "Installing packages"
readlist() { sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^[[:space:]]*$/d' "$@"; }
mapfile -t PKGS < <(readlist "$SRC/packages/install.list")
aptin "${PKGS[@]}"

# Steam's installer asks to accept the Steam Install Agreement; the owner chose to ship Steam (2026-11-18).
for owner in steam steam-installer; do
    echo "$owner steam/question select I AGREE" | debconf-set-selections
    echo "$owner steam/license note ''" | debconf-set-selections
done
# Wireshark: let members of the wireshark group capture without root.
echo "wireshark-common wireshark-common/install-setuid boolean true" | debconf-set-selections

log "Installing apps"
mapfile -t APPS < <(readlist "$SRC/packages/apps.list")
aptin "${APPS[@]}"

log "Installing CyberDeck Security tools"
mapfile -t SEC < <(readlist "$SRC/packages/security.list" "$SRC/packages/security-vendor.list")
aptin "${SEC[@]}"

# No background security services (CLAUDE.md): these ship enabled, turn them off.
for svc in tor.service clamav-freshclam.service arpwatch.service rkhunter.timer \
           iodined.service stunnel4.service openvpn.service; do
    systemctl disable "$svc" 2>/dev/null || true
done
# rkhunter and chkrootkit also install daily cron jobs; keep them on-demand only.
rm -f /etc/cron.daily/rkhunter /etc/cron.weekly/rkhunter /etc/cron.daily/chkrootkit

# CyberDeck Security menu folder (security/tools.tsv) with one launcher per tool that exists.
install -D -m 0644 "$SRC/security/cyberdeck-security.menu" /etc/xdg/menus/applications-merged/cyberdeck-security.menu
install -D -m 0644 "$SRC/security/cyberdeck-security.directory" /usr/share/desktop-directories/cyberdeck-security.directory
install -m 0755 "$SRC/security/cyberdeck-tool" "$SRC/security/cyberdeck-flatpak-tool" /usr/bin/
while IFS=$'\t' read -r id name cmd icon term comment; do
    [[ -z "$id" || "$id" == \#* ]] && continue
    if [[ "$cmd" == flatpak:* ]]; then
        # Flathub tool, installed on first click
        exec_line="cyberdeck-flatpak-tool ${cmd#flatpak:} \"$name\""
        icon=security-high
    else
    bin=${cmd%% *}; [[ "$bin" == sudo || "$bin" == pkexec ]] && bin=$(echo "$cmd" | awk '{print $2}')
    if ! command -v "$bin" >/dev/null 2>&1; then
        echo "WARNING: security tool '$bin' not installed; no menu entry" >&2
        continue
    fi
    fi
    if [[ "$cmd" == flatpak:* ]]; then
        :
    elif [[ "$term" == true ]]; then
        exec_line="xfce4-terminal --title=\"$name\" -x cyberdeck-tool $cmd"
    else
        exec_line="$cmd"
    fi
    cat > "/usr/share/applications/cyberdeck-sec-$id.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$name
Comment=$comment
Exec=$exec_line
Icon=$icon
Terminal=false
Categories=X-CyberDeck-Security;
EOF
done < "$SRC/security/tools.tsv"

# Flathub (Zorin-style app store source). Its .flatpakrepo file carries Flathub's signing key.
flatpak remote-add --if-not-exists --system flathub https://dl.flathub.org/repo/flathub.flatpakrepo

# --- branding ---
log "Branding"
dpkg-divert --local --rename --add /usr/lib/os-release
install -m 0644 "$SRC/branding/os-release" /usr/lib/os-release
# Version fields come from config/build.conf (the file in branding/ is a template).
sed -i -E "s/^VERSION_ID=.*/VERSION_ID=\"$VERSION\"/; s/^VERSION=.*/VERSION=\"$VERSION (based on Ubuntu 24.04 LTS)\"/; s/^PRETTY_NAME=.*/PRETTY_NAME=\"$DISTRO_NAME $VERSION\"/" /usr/lib/os-release
ln -sf ../usr/lib/os-release /etc/os-release
dpkg-divert --local --rename --add /etc/lsb-release
cat > /etc/lsb-release <<EOF
DISTRIB_ID=CyberDeck
DISTRIB_RELEASE=$VERSION
DISTRIB_CODENAME=$CODENAME
DISTRIB_DESCRIPTION="$DISTRO_NAME $VERSION"
EOF

install -d /usr/share/backgrounds/cyberdeck/live
install -m 0644 "$SRC/assets/wallpaper.png" /usr/share/backgrounds/cyberdeck/wallpaper.png
install -m 0644 "$SRC/branding/wallpaper.svg" /usr/share/backgrounds/cyberdeck/wallpaper.svg
install -m 0644 "$SRC"/assets/wallpapers/*.png "$SRC/assets/wallpapers/wallpapers.json" /usr/share/backgrounds/cyberdeck/
install -m 0644 "$SRC"/assets/wallpapers/*.mp4 /usr/share/backgrounds/cyberdeck/live/
install -m 0644 "$SRC/assets/logo.png" /usr/share/pixmaps/cyberdeck-logo.png
install -D -m 0644 "$SRC/branding/logo.svg" /usr/share/icons/hicolor/scalable/apps/cyberdeck-logo.svg
install -D -m 0644 "$SRC/branding/logo-mark.svg" /usr/share/icons/hicolor/scalable/apps/cyberdeck-mark.svg
install -D -m 0644 "$SRC/branding/logo-mark-dark.svg" /usr/share/icons/hicolor/scalable/apps/cyberdeck-mark-dark.svg
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true

# Make xfdesktop's built-in default backdrop our wallpaper (works on any monitor name).
for def in $(grep -aoE '/usr/share/backgrounds/xfce/[A-Za-z0-9._-]+' /usr/bin/xfdesktop | sort -u); do
    if [[ -e "$def" ]]; then
        dpkg-divert --local --rename --add "$def"
        ln -sf /usr/share/backgrounds/cyberdeck/wallpaper.png "$def"
        log "default backdrop $def -> CyberDeck wallpaper"
    fi
done
# Remove XFCE's stock wallpapers (owner request; the default-backdrop links above stay) and keep
# package upgrades from bringing them back.
echo "path-exclude=/usr/share/backgrounds/xfce/*" > /etc/dpkg/dpkg.cfg.d/cyberdeck-no-xfce-wallpapers
find /usr/share/backgrounds/xfce -mindepth 1 ! -type l -delete 2>/dev/null || true

install -m 0644 "$SRC/branding/lightdm-gtk-greeter.conf" /etc/lightdm/lightdm-gtk-greeter.conf
# LightDM's Ubuntu default session is "ubuntu", which doesn't exist here; without
# this, casper's live auto-login fails and stops at the greeter.
install -D -m 0644 "$SRC/branding/lightdm-cyberdeck.conf" /etc/lightdm/lightdm.conf.d/50-cyberdeck.conf

# --- desktop defaults for every new user (and the live user) ---
cp -a "$SRC/desktop/skel/." /etc/skel/
install -m 0644 "$SRC"/desktop/autostart/*.desktop /etc/xdg/autostart/

# --- CyberDeck Appearance: wallpapers, live wallpaper, glass levels, layouts, theme ---
T="$SRC/desktop/tools"
install -D -m 0644 "$T/cyberdeck_settings.py" /usr/lib/cyberdeck/cyberdeck_settings.py
install -D -m 0644 "$T/cyberdeck_layout.py" /usr/lib/cyberdeck/cyberdeck_layout.py
install -m 0755 "$T/cyberdeck-appearance" "$T/cyberdeck-livewall" "$T/cyberdeck-glass" "$T/cyberdeck-vscode" /usr/bin/
install -D -m 0755 "$T/install-vscode" /usr/libexec/cyberdeck/install-vscode
install -D -m 0755 "$T/system-helper" /usr/libexec/cyberdeck/system-helper
install -D -m 0755 "$T/extras-helper" /usr/libexec/cyberdeck/extras-helper
install -D -m 0644 "$T/org.cyberdeck.extras-helper.policy" /usr/share/polkit-1/actions/org.cyberdeck.extras-helper.policy
install -m 0755 "$T/cyberdeck-archbox" /usr/bin/cyberdeck-archbox
install -D -m 0644 "$T/org.cyberdeck.system-helper.policy" /usr/share/polkit-1/actions/org.cyberdeck.system-helper.policy
install -D -m 0644 "$SRC/branding/neofetch-logo.txt" /usr/share/cyberdeck/neofetch-logo.txt
install -D -m 0644 "$T/org.cyberdeck.install-vscode.policy" /usr/share/polkit-1/actions/org.cyberdeck.install-vscode.policy
install -D -m 0644 "$T/picom.conf" /usr/share/cyberdeck/picom.conf
install -D -m 0644 "$T/glass.css" /usr/share/cyberdeck/glass.css
# New users start with the glass styling already in place, so the desktop and panel load it at
# their first start (cyberdeck-glass rewrites this block when the setting changes).
install -d /etc/skel/.config/gtk-3.0
{ cat "$T/panel.css"; echo '/* CYBERDECK-GLASS-BEGIN */'; sed 's/@ALPHA@/0.72/g' "$T/glass.css"; echo '/* CYBERDECK-GLASS-END */'; } \
    > /etc/skel/.config/gtk-3.0/gtk.css
install -D -m 0644 "$T/appearance.json" /etc/cyberdeck/appearance.json
install -m 0644 "$T/cyberdeck-appearance.desktop" "$T/cyberdeck-vscode.desktop" /usr/share/applications/
install -m 0644 "$T/cyberdeck-glass-autostart.desktop" /etc/xdg/autostart/cyberdeck-glass.desktop
install -m 0644 "$T/cyberdeck-livewall-autostart.desktop" /etc/xdg/autostart/cyberdeck-livewall.desktop
# Qt apps (installer, VLC, Wireshark, KDE Connect) use Kvantum's Arc-Dark style to match GTK.
echo "QT_STYLE_OVERRIDE=kvantum" >> /etc/environment
install -D -m 0644 "$SRC/desktop/skel/.config/Kvantum/kvantum.kvconfig" /root/.config/Kvantum/kvantum.kvconfig
# nm-applet registers both a legacy tray icon and a status-notifier icon, and XFCE's tray shows
# both (two network icons). --indicator keeps only the status-notifier one.
sed -i 's/^Exec=nm-applet$/Exec=nm-applet --indicator/' /etc/xdg/autostart/nm-applet.desktop
grep -q -- '--indicator' /etc/xdg/autostart/nm-applet.desktop || echo "WARNING: nm-applet autostart not patched" >&2
# picom ships its own autostart entry; CyberDeck starts it only through cyberdeck-glass.
rm -f /etc/xdg/autostart/picom.desktop
python3 -m py_compile /usr/lib/cyberdeck/cyberdeck_settings.py /usr/lib/cyberdeck/cyberdeck_layout.py

# Live session clock: the owner's timezone (the installer asks for the real one).
ln -sf /usr/share/zoneinfo/America/Chicago /etc/localtime
echo "America/Chicago" > /etc/timezone
for pair in "10 firefox" "11 thunar" "12 xfce4-terminal"; do
    set -- $pair
    if [[ -f "/usr/share/applications/$2.desktop" ]]; then
        install -D -m 0644 "/usr/share/applications/$2.desktop" "/etc/skel/.config/xfce4/panel/launcher-$1/$2.desktop"
    else
        echo "WARNING: /usr/share/applications/$2.desktop missing" >&2
    fi
done

# --- ReTweaks (PC optimizer, apps/retweaks-linux) ---
log "Installing ReTweaks"
mapfile -t RT_PKGS < <(sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^[[:space:]]*$/d' "$SRC/apps/retweaks-linux/packages.list")
aptin "${RT_PKGS[@]}"
sh "$SRC/apps/retweaks-linux/install.sh"
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true

# --- optimizations ---
install -m 0644 "$SRC/optimizations/zram-generator.conf" /etc/systemd/zram-generator.conf
install -m 0644 "$SRC/optimizations/99-cyberdeck.conf" /etc/sysctl.d/99-cyberdeck.conf

# --- live session + installer ---
install -m 0644 "$SRC/installer/casper.conf" /etc/casper.conf
install -d /etc/calamares
cp -a "$SRC/installer/calamares/." /etc/calamares/
# Installer shows the version from config/build.conf.
sed -i -E "s/^(\s*(version|shortVersion):\s+).*/\1$VERSION/; s/^(\s*versionedName:\s+).*/\1$DISTRO_NAME $VERSION/; s/^(\s*shortVersionedName:\s+).*/\1CyberDeck $VERSION/" \
    /etc/calamares/branding/cyberdeck/branding.desc
install -m 0644 "$SRC/assets/logo.png" /etc/calamares/branding/cyberdeck/logo.png
install -m 0644 "$SRC"/assets/installer/*.png /etc/calamares/branding/cyberdeck/
install -D -m 0755 "$SRC/installer/run-installer" /usr/libexec/cyberdeck/run-installer
install -D -m 0755 "$SRC/installer/postinstall" /usr/libexec/cyberdeck/postinstall
install -D -m 0755 "$SRC/installer/live-installer-icon" /usr/libexec/cyberdeck/live-installer-icon
install -m 0644 "$SRC/installer/cyberdeck-install.desktop" /usr/share/applications/cyberdeck-install.desktop
install -m 0644 "$SRC/installer/cyberdeck-live-installer-icon.desktop" /etc/xdg/autostart/cyberdeck-live-installer-icon.desktop

# grub-pc and grub-efi-amd64 conflict; carry both so the installer picks one offline.
install -d /var/cache/cyberdeck/grub
( cd /var/cache/cyberdeck/grub && apt-get download grub-pc grub-efi-amd64 )

echo "$HOSTNAME" > /etc/hostname
cat > /etc/hosts <<EOF
127.0.0.1 localhost
127.0.1.1 $HOSTNAME
::1 localhost ip6-localhost ip6-loopback
EOF

# NetworkManager manages all interfaces.
install -d /etc/NetworkManager/conf.d
printf '[keyfile]\nunmanaged-devices=none\n' > /etc/NetworkManager/conf.d/10-globally-managed-devices.conf

log "Rebuilding initramfs"
update-initramfs -u -k all

# --- clean up ---
log "Cleaning"
apt-get -y autoremove --purge
apt-get clean
rm -rf /var/lib/apt/lists/* /var/cache/debconf/*-old /var/log/*.log /root/.bash_history
rm -f /usr/sbin/policy-rc.d
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id
log "chroot setup finished"
