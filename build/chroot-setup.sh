#!/usr/bin/env bash
# Runs INSIDE the image chroot (called by build-iso.sh). Installs and configures
# everything that ends up in the CyberDeck OS live system and installed system.
set -euo pipefail
SRC=/tmp/cyberdeck
# shellcheck source=../config/build.conf
source "$SRC/config/build.conf"
export DEBIAN_FRONTEND=noninteractive
log() { echo "[chroot $(date +%T)] $*"; }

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

log "apt update + upgrade"
apt-get update
apt-get -y full-upgrade
apt-get install -y --no-install-recommends ca-certificates wget gnupg

# --- Mozilla's signed apt repo for Firefox (verify the published key fingerprint) ---
log "Adding Mozilla apt repo"
MOZ_FPR="35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3"
install -d -m 0755 /etc/apt/keyrings
wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O /etc/apt/keyrings/packages.mozilla.org.asc
GNUPGHOME=$(mktemp -d); export GNUPGHOME
got=$(gpg -n -q --import --import-options import-show /etc/apt/keyrings/packages.mozilla.org.asc 2>/dev/null \
      | awk '/^pub/{getline; gsub(/[[:space:]]/,""); print; exit}' || true)
rm -rf "$GNUPGHOME"; unset GNUPGHOME
if [[ "$got" != "$MOZ_FPR" ]]; then
    echo "Mozilla key fingerprint mismatch: got '$got'" >&2
    exit 1
fi
cat > /etc/apt/sources.list.d/mozilla.sources <<EOF
Types: deb
URIs: https://packages.mozilla.org/apt
Suites: mozilla
Components: main
Signed-By: /etc/apt/keyrings/packages.mozilla.org.asc
EOF
apt-get update

# --- locale ---
apt-get install -y --no-install-recommends locales
sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen
update-locale LANG=en_US.UTF-8

# --- packages ---
log "Installing packages"
mapfile -t PKGS < <(sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^[[:space:]]*$/d' "$SRC/packages/install.list")
apt-get install -y --no-install-recommends "${PKGS[@]}"

# --- branding ---
log "Branding"
dpkg-divert --local --rename --add /usr/lib/os-release
install -m 0644 "$SRC/branding/os-release" /usr/lib/os-release
ln -sf ../usr/lib/os-release /etc/os-release
dpkg-divert --local --rename --add /etc/lsb-release
cat > /etc/lsb-release <<EOF
DISTRIB_ID=CyberDeck
DISTRIB_RELEASE=$VERSION
DISTRIB_CODENAME=$CODENAME
DISTRIB_DESCRIPTION="$DISTRO_NAME $VERSION"
EOF

install -d /usr/share/backgrounds/cyberdeck
install -m 0644 "$SRC/assets/wallpaper.png" /usr/share/backgrounds/cyberdeck/wallpaper.png
install -m 0644 "$SRC/branding/wallpaper.svg" /usr/share/backgrounds/cyberdeck/wallpaper.svg
install -m 0644 "$SRC/assets/logo.png" /usr/share/pixmaps/cyberdeck-logo.png
install -D -m 0644 "$SRC/branding/logo.svg" /usr/share/icons/hicolor/scalable/apps/cyberdeck-logo.svg
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true

# Make xfdesktop's built-in default backdrop our wallpaper (works on any monitor name).
for def in $(grep -aoE '/usr/share/backgrounds/xfce/[A-Za-z0-9._-]+' /usr/bin/xfdesktop | sort -u); do
    if [[ -e "$def" ]]; then
        dpkg-divert --local --rename --add "$def"
        ln -sf /usr/share/backgrounds/cyberdeck/wallpaper.png "$def"
        log "default backdrop $def -> CyberDeck wallpaper"
    fi
done

install -m 0644 "$SRC/branding/lightdm-gtk-greeter.conf" /etc/lightdm/lightdm-gtk-greeter.conf
# LightDM's Ubuntu default session is "ubuntu", which doesn't exist here; without
# this, casper's live auto-login fails and stops at the greeter.
install -D -m 0644 "$SRC/branding/lightdm-cyberdeck.conf" /etc/lightdm/lightdm.conf.d/50-cyberdeck.conf

# --- desktop defaults for every new user (and the live user) ---
cp -a "$SRC/desktop/skel/." /etc/skel/
install -m 0644 "$SRC"/desktop/autostart/*.desktop /etc/xdg/autostart/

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
apt-get install -y --no-install-recommends "${RT_PKGS[@]}"
sh "$SRC/apps/retweaks-linux/install.sh"
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true

# --- optimizations ---
install -m 0644 "$SRC/optimizations/zram-generator.conf" /etc/systemd/zram-generator.conf
install -m 0644 "$SRC/optimizations/99-cyberdeck.conf" /etc/sysctl.d/99-cyberdeck.conf

# --- live session + installer ---
install -m 0644 "$SRC/installer/casper.conf" /etc/casper.conf
install -d /etc/calamares
cp -a "$SRC/installer/calamares/." /etc/calamares/
install -m 0644 "$SRC/assets/logo.png" /etc/calamares/branding/cyberdeck/logo.png
install -m 0644 "$SRC/assets/welcome.png" /etc/calamares/branding/cyberdeck/welcome.png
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
