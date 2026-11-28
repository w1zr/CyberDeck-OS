#!/usr/bin/env bash
# Runs inside the official Arch container (started by arch/build.sh). Builds the CyberDeck ISO
# from Arch's "releng" profile plus CyberDeck's packages, files and branding.
#   /src  = repo (read-only)   /work = scratch   /out = ISO output
set -euo pipefail
log() { echo "[$(date +%T)] $*"; }
source /src/arch/cyberdeck.conf

log "Updating the build container and installing archiso"
pacman-key --init >/dev/null
pacman-key --populate archlinux >/dev/null
# Mirrors sometimes hand out a truncated package mid-sync; retry.
for i in 1 2 3; do pacman -Syu --noconfirm --needed archiso python python-cairo librsvg inter-font ffmpeg grub freetype2 && break; sleep 15; done

P=/work/profile
rm -rf "$P" /work/w
cp -a /usr/share/archiso/configs/releng "$P"
# a stalled mirror used to fail the whole build ("Operation too slow"): wait instead
grep -q '^DisableDownloadTimeout' "$P/pacman.conf" || sed -i '/^\[options\]/a DisableDownloadTimeout' "$P/pacman.conf"

log "Building CyberDeck's own packages from source (local repo)"
bash /src/arch/build-packages.sh
# Sign-in sessions that don't work here: Hyprland via uwsm (uwsm isn't installed) and Xfce's
# experimental Wayland session. postinstall adds the same line to installed systems.
sed -i '0,/^\[options\]/s//[options]\nNoExtract = usr\/share\/wayland-sessions\/hyprland-uwsm.desktop usr\/share\/wayland-sessions\/xfce-wayland.desktop/' "$P/pacman.conf"
cat >> "$P/pacman.conf" <<'EOF'

# CyberDeck packages built from official upstream sources in this build (arch/pkg/).
[cyberdeck]
SigLevel = Never
Server = file:///work/repo
EOF

log "Packages"
# Arch's live/rescue base, plus CyberDeck's list (comments and blank lines stripped).
sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' /src/arch/packages.x86_64 >> "$P/packages.x86_64"
sort -u -o "$P/packages.x86_64" "$P/packages.x86_64"
# Quickshell rebuilt against the Qt this image ships (arch/pkg/quickshell): [cyberdeck] is listed
# after Arch's repositories, so name it explicitly or Arch's older build would be picked
sed -i 's|^quickshell$|cyberdeck/quickshell|' "$P/packages.x86_64"
# CyberDeck uses NetworkManager instead of releng's systemd-networkd + iwd setup, and the desktop
# VirtualBox helper instead of releng's console-only one (they conflict).
sed -i -e '/^iwd$/d' -e '/^virtualbox-guest-utils-nox$/d' "$P/packages.x86_64"
# releng is a rescue disk; the installed system is a copy of this image, so drop what a desktop
# doesn't need: cloud provisioning, Arch's own text installer, rescue/imaging tools, old dial-up
# and VPN clients, text-mode web/IRC/file managers. (Accessibility, VM guest tools and the
# PXE boot helpers stay.)
for p in cloud-init archinstall clonezilla partclone partimage fsarchiver testdisk ddrescue \
         darkhttpd lftp irssi lynx mc grml-zsh-config refind b43-fwcutter bind ldns ndisc6 \
         wvdial pptpclient xl2tpd vpnc gpm rxvt-unicode-terminfo screen; do
    sed -i "/^${p}\$/d" "$P/packages.x86_64"
done

log "Files"
# Arch's live system auto-logs-in root on the console and starts networkd/iwd; CyberDeck boots
# to the desktop with NetworkManager instead.
rm -rf "$P/airootfs/etc/systemd/system/multi-user.target.wants/iwd.service" \
       "$P/airootfs/etc/systemd/system/multi-user.target.wants/systemd-networkd.service" \
       "$P/airootfs/etc/systemd/system/sockets.target.wants/systemd-networkd.socket" \
       "$P/airootfs/etc/systemd/system/systemd-networkd-wait-online.service.d" \
       "$P/airootfs/etc/systemd/network" \
       "$P/airootfs/etc/systemd/system/getty@tty1.service.d" \
       "$P/airootfs/root/.automated_script.sh" "$P/airootfs/root/.zlogin" \
       "$P/airootfs/etc/motd"
# Also off: SSH server (the installed system must not listen for logins by default), networkd's
# wait-online (networkd is gone, so it would only stall boot) and cloud-init (removed above).
rm -rf "$P/airootfs/etc/systemd/system/multi-user.target.wants/sshd.service" \
       "$P/airootfs/etc/systemd/system/network-online.target.wants/systemd-networkd-wait-online.service" \
       "$P/airootfs/etc/systemd/system/dbus-org.freedesktop.network1.service" \
       "$P/airootfs/etc/systemd/system/cloud-init.target.wants" \
       "$P/airootfs/etc/systemd/system/sysinit.target.wants/systemd-time-wait-sync.service"
# (time-wait-sync holds boot until the clock is synced: 35 s measured on the installed system.)
cp -a /src/arch/airootfs/. "$P/airootfs/"
# What the live USB boots into. Releases: the installer only (LIVE_MODE=installer, the default).
# Test builds can keep the full live desktop: LIVE_MODE=desktop in arch/local.conf (git-ignored).
LIVE_MODE="${LIVE_MODE:-installer}"
case "$LIVE_MODE" in
    installer) ;;
    desktop) sed -i 's/^Session=.*/Session=hyprland.desktop/' "$P/airootfs/etc/sddm.conf.d/cyberdeck.conf" ;;
    *) echo "LIVE_MODE must be installer or desktop, not '$LIVE_MODE'" >&2; exit 1 ;;
esac
log "Live USB boots into: $LIVE_MODE"
# files the cyberdeck-desktop package owns are installed by pacman (so updates can replace them),
# not copied in; their permission lines go too
while IFS= read -r rel; do rm -f "$P/airootfs/$rel"; done < /work/desktop-files.txt
find "$P/airootfs/usr/local" "$P/airootfs/usr/share" "$P/airootfs/etc/pam.d" -type d -empty -delete 2>/dev/null || true
# (the package's files and every folder above them: their permissions come from the package)
awk '{ p = $0; print p; while (sub(/\/[^\/]*$/, "", p) && p != "") print p }' /work/desktop-files.txt | sort -u     | sed 's|^|"/|; s|$|"|' > /work/desktop-paths.txt
grep -v -F -f /work/desktop-paths.txt /src/arch/file_permissions.txt > /work/file_permissions.txt || true
# Services (symlinks are made here: the repo is edited on Windows, which doesn't keep symlinks).
S="$P/airootfs/etc/systemd/system"
mkdir -p "$S/multi-user.target.wants" "$S/bluetooth.target.wants"
ln -sf /usr/lib/systemd/system/graphical.target "$S/default.target"
ln -sf /usr/lib/systemd/system/sddm.service "$S/display-manager.service"
ln -sf /usr/lib/systemd/system/NetworkManager.service "$S/multi-user.target.wants/NetworkManager.service"
ln -sf /usr/lib/systemd/system/bluetooth.service "$S/bluetooth.target.wants/bluetooth.service"
ln -sf /usr/lib/systemd/system/vboxservice.service "$S/multi-user.target.wants/vboxservice.service"
# Sets the time zone from the network while /etc/cyberdeck/auto-timezone exists (live: always;
# installed: only if turned on in Settings, since the installer asks for the time zone)
ln -sf /etc/systemd/system/cyberdeck-auto-timezone.service "$S/multi-user.target.wants/cyberdeck-auto-timezone.service"
# Identity: CyberDeck on an Arch base.
# (/usr/lib/os-release belongs to Arch's filesystem package, so the image can't ship it; on the
# installed system postinstall copies this file there and stops pacman from reverting either.)
cat > "$P/airootfs/etc/os-release" <<EOF
NAME="CyberDeck OS"
PRETTY_NAME="CyberDeck OS ${VERSION}"
ID=cyberdeck
ID_LIKE=arch
BUILD_ID=rolling
VERSION_ID=${VERSION}
ANSI_COLOR="38;2;110;168;255"
HOME_URL="https://archlinux.org/"
LOGO=cyberdeck-logo
EOF
# The live user "cyberdeck" (no password; sudo without a password in the live session only).
# Start from Arch's stock group files (same filesystem package as this container) so every
# standard group exists, then add the user. Packages installed later add their own groups.
echo "${LIVE_USER}:x:1000:1000:CyberDeck live user:/home/${LIVE_USER}:/bin/bash" >> "$P/airootfs/etc/passwd"
echo "${LIVE_USER}::14871::::::" >> "$P/airootfs/etc/shadow"
cp /etc/group /etc/gshadow "$P/airootfs/etc/"
# drop the container's package-building user (arch/build-packages.sh), it isn't part of the OS
sed -i '/^builder:/d' "$P/airootfs/etc/group" "$P/airootfs/etc/gshadow"
echo "${LIVE_USER}:x:1000:" >> "$P/airootfs/etc/group"
echo "${LIVE_USER}:!::" >> "$P/airootfs/etc/gshadow"
for g in wheel video audio input; do
    sed -i -E "s/^(${g}:[^:]*:[0-9]+:)(.*)$/\1\2,${LIVE_USER}/; s/^(${g}:[^:]*:[0-9]+:),/\1/" "$P/airootfs/etc/group"
done
# Every user (and the live user) starts with CyberDeck's settings.
mkdir -p "$P/airootfs/etc/skel" "$P/airootfs/home/cyberdeck"
cp -a /src/arch/skel/. "$P/airootfs/etc/skel/"
cp -a /src/arch/skel/. "$P/airootfs/home/cyberdeck/"
# (themes, the Hyprland base config and the wallpaper renderer are in cyberdeck-desktop)

log "Artwork"
A="$P/airootfs/usr/share"
mkdir -p "$A/backgrounds/cyberdeck" "$A/pixmaps" "$A/icons/hicolor/scalable/apps"
rsvg-convert -w 2560 -h 1440 /src/branding/wallpaper.svg -o "$A/backgrounds/cyberdeck/wallpaper.png"
# stills + seamless 24 s live loops (MP4, 1080p) of each CyberDeck wallpaper. Live wallpapers are
# off by default; pick one in CyberDeck Settings > Wallpaper or with Super+W.
python3 /src/branding/wallpapers/render.py "$A/backgrounds/cyberdeck" --live
rsvg-convert -w 256 -h 256 /src/branding/logo.svg -o "$A/pixmaps/cyberdeck-logo.png"
cp /src/branding/logo.svg "$A/icons/hicolor/scalable/apps/cyberdeck-logo.svg"
cp /src/branding/logo-mark.svg "$A/icons/hicolor/scalable/apps/cyberdeck-mark.svg"
cp /src/branding/logo-mark-dark.svg "$A/icons/hicolor/scalable/apps/cyberdeck-mark-dark.svg"

# Boot splash (Plymouth): turned on for installed systems by postinstall
T="$A/plymouth/themes/cyberdeck"
mkdir -p "$T"
cp /src/branding/plymouth/cyberdeck.plymouth /src/branding/plymouth/cyberdeck.script "$T/"
rsvg-convert -w 150 -h 150 /src/branding/logo-mark.svg -o "$T/logo.png"
printf '<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12"><circle cx="6" cy="6" r="5" fill="#6ea8ff"/></svg>' > /tmp/dot.svg
rsvg-convert /tmp/dot.svg -o "$T/dot.png"

# Boot menu (GRUB theme): postinstall points installed systems at it
G="$A/grub/themes/cyberdeck"
mkdir -p "$G"
cp /src/branding/grub/theme.txt "$G/"
python3 /src/branding/grub/render.py "$G"
for size in 16 20; do
    grub-mkfont -n CyberDeck -s "$size" -o "$G/CyberDeck-$size.pf2" /usr/share/fonts/inter/InterVariable.ttf 2>/dev/null
done

log "Installer (Calamares) settings and look"
C="$P/airootfs/etc/calamares"
mkdir -p "$C"
cp -a /src/arch/calamares/. "$C/"
python3 /src/branding/installer/render.py "$C/branding/cyberdeck"
rsvg-convert -w 256 -h 256 /src/branding/logo.svg -o "$C/branding/cyberdeck/logo.png"
sed -i -E "s/^(\s*(version|shortVersion):\s+).*/\1${VERSION}/; s/^(\s*versionedName:\s+).*/\1${DISTRO_NAME} ${VERSION}/; s/^(\s*shortVersionedName:\s+).*/\1CyberDeck ${VERSION}/" \
    "$C/branding/cyberdeck/branding.desc"

log "Branding the boot menus"
for f in "$P"/syslinux/*.cfg "$P"/grub/*.cfg "$P"/efiboot/loader/entries/*.conf; do
    sed -i -e 's/Arch Linux install medium/CyberDeck OS/g' -e 's/Arch Linux/CyberDeck OS/g' "$f"
    # live session's writable space: up to half the RAM (archiso's 256 MB default is too small to
    # add apps while trying CyberDeck); tmpfs only uses memory for what is actually written
    sed -i -E 's/(archisobasedir=[^ ]*)/\1 cow_spacesize=50%/' "$f"
done

# Live USB BIOS menu: CyberDeck picture and colours instead of Arch's
python3 /src/branding/grub/render.py --syslinux "$P/syslinux/splash.png"
sed -i -e 's/^MENU COLOR title .*/MENU COLOR title        1;36;44 #ff6ea8ff #00000000 std/' \
       -e 's/^MENU COLOR sel .*/MENU COLOR sel          7;37;40 #ff0e1014 #ff6ea8ff all/' \
       -e 's/^MENU COLOR border .*/MENU COLOR border       30;44   #00000000 #00000000 none/' \
       -e 's/^MENU COLOR unsel .*/MENU COLOR unsel        37;44   #ffc9d1d9 #00000000 std/' \
       "$P/syslinux/archiso_head.cfg"

log "profiledef"
sed -i \
    -e "s|^iso_name=.*|iso_name=\"cyberdeck-os\"|" \
    -e "s|^iso_label=.*|iso_label=\"CYBERDECK_${VERSION//./}\"|" \
    -e "s|^iso_publisher=.*|iso_publisher=\"CyberDeck OS\"|" \
    -e "s|^iso_application=.*|iso_application=\"CyberDeck OS live and installer\"|" \
    -e "s|^iso_version=.*|iso_version=\"${VERSION}\"|" \
    "$P/profiledef.sh"
# Ownership/permissions for the live user's home and CyberDeck's scripts.
sed -i '/^file_permissions=(/r /work/file_permissions.txt' "$P/profiledef.sh"

log "Building the ISO (mkarchiso)"
# Build into the work dir, then copy to out/ (a VM may hold the old ISO open; a failed copy
# must not throw the finished build away).
rm -rf /work/iso && mkdir -p /work/iso
mkarchiso -v -w /work/w -o /work/iso "$P"
ISO="cyberdeck-os-${VERSION}-x86_64.iso"
# the package repository too: arch/release.sh signs and publishes it for updates
rm -rf /out/repo && mkdir -p /out/repo
# only the packages the package list names (the newest of each), never debug packages
for d in $(tar -tzf /work/repo/cyberdeck.db.tar.gz | sed -n 's|/$||p'); do
    case "$d" in *-debug-*) continue ;; esac
    cp /work/repo/"$d"-*.pkg.tar.zst /out/repo/
done
cp /work/repo/cyberdeck.db.tar.gz /out/repo/
( cd /work/iso && sha256sum "$ISO" > "$ISO.sha256" )
echo "$LIVE_MODE" > "/work/iso/$ISO.livemode"       # arch/release.sh only publishes "installer"
if cp -f "/work/iso/$ISO" "/work/iso/$ISO.sha256" "/work/iso/$ISO.livemode" /out/ 2>/dev/null; then
    log "Done: $(ls -lh "/out/$ISO" | awk '{print $5, $9}')"
else
    stamp=$(date +%H%M)
    cp -f "/work/iso/$ISO" "/out/${ISO%.iso}-$stamp.iso"
    ( cd /out && sha256sum "${ISO%.iso}-$stamp.iso" > "${ISO%.iso}-$stamp.iso.sha256" )
    echo "$LIVE_MODE" > "/out/${ISO%.iso}-$stamp.iso.livemode"
    log "out/$ISO is in use (attached to a VM?); wrote out/${ISO%.iso}-$stamp.iso instead"
fi
