#!/usr/bin/env bash
# Build the CyberDeck OS live + installer ISO.
# Runs inside WSL Ubuntu 24.04 as root:  sudo bash build/build-iso.sh
# Work happens in WSL's own disk ($WORK); only the finished ISO is copied to out/.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../config/build.conf
source "$REPO/config/build.conf"

WORK="${WORK:-/var/tmp/cyberdeck-build}"
CHROOT="$WORK/chroot"
ISODIR="$WORK/iso"
ASSETS="$WORK/assets"
OUT="$REPO/out"
ISO_NAME="cyberdeck-os-${VERSION}-${ARCH}.iso"

[[ $EUID -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
log() { echo "[$(date +%T)] $*"; }

unmount_chroot() {
    for m in dev/pts dev proc sys; do
        if mountpoint -q "$CHROOT/$m" 2>/dev/null; then umount -lf "$CHROOT/$m"; fi
    done
}
trap unmount_chroot EXIT

# --- fresh work dir (WSL-internal only; never touches Windows disks) ---
if [[ -d "$WORK" ]]; then
    unmount_chroot
    rm -rf --one-file-system "$WORK"
fi
mkdir -p "$CHROOT" "$ISODIR/casper" "$ISODIR/.disk" "$ISODIR/boot/grub" "$ASSETS" "$OUT"

# --- render artwork ---
log "Rendering artwork"
rsvg-convert -w 256 -h 256 "$REPO/branding/logo.svg" -o "$ASSETS/logo.png"
rsvg-convert -w 2560 -h 1440 "$REPO/branding/wallpaper.svg" -o "$ASSETS/wallpaper.png"
rsvg-convert -w 800 -h 450 "$REPO/branding/wallpaper.svg" -o "$ASSETS/welcome.png"
log "Rendering wallpapers and live wallpaper loops"
python3 "$REPO/branding/wallpapers/render.py" "$ASSETS/wallpapers" --live
log "Rendering installer welcome image and slideshow"
python3 "$REPO/branding/installer/render.py" "$ASSETS/installer"

# --- base system ---
log "debootstrap $RELEASE"
# Retry: mirrors occasionally serve a corrupt/partial .deb.
for attempt in 1 2 3; do
    if debootstrap --arch="$ARCH" --components=main,restricted,universe,multiverse \
        "$RELEASE" "$CHROOT" "$MIRROR"; then
        break
    fi
    [[ $attempt -eq 3 ]] && { echo "debootstrap failed 3 times" >&2; exit 1; }
    log "debootstrap failed (attempt $attempt), retrying"
    rm -rf --one-file-system "$CHROOT"; mkdir -p "$CHROOT"
    sleep 10
done

# --- stage project files inside the chroot ---
mkdir -p "$CHROOT/tmp/cyberdeck"
rsync -a --exclude out --exclude .git --exclude .claude "$REPO/" "$CHROOT/tmp/cyberdeck/"
cp -a "$ASSETS" "$CHROOT/tmp/cyberdeck/assets"

mount --bind /dev "$CHROOT/dev"
mount --bind /dev/pts "$CHROOT/dev/pts"
mount -t proc proc "$CHROOT/proc"
mount -t sysfs sysfs "$CHROOT/sys"
rm -f "$CHROOT/etc/resolv.conf"
cp -L /etc/resolv.conf "$CHROOT/etc/resolv.conf"

log "Configuring the system inside the chroot"
chroot "$CHROOT" /usr/bin/env -i HOME=/root TERM="${TERM:-xterm}" \
    PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C DEBIAN_FRONTEND=noninteractive \
    bash /tmp/cyberdeck/build/chroot-setup.sh

# --- kernel + initrd for the live boot ---
log "Copying kernel and initrd"
cp -L "$CHROOT/boot/vmlinuz" "$ISODIR/casper/vmlinuz"
cp -L "$CHROOT/boot/initrd.img" "$ISODIR/casper/initrd"

chroot "$CHROOT" dpkg-query -W --showformat='${Package} ${Version}\n' > "$ISODIR/casper/filesystem.manifest"

unmount_chroot
rm -rf "$CHROOT/tmp/cyberdeck"
ln -sf ../run/systemd/resolve/stub-resolv.conf "$CHROOT/etc/resolv.conf"

# --- squashfs ---
log "Creating filesystem.squashfs"
mksquashfs "$CHROOT" "$ISODIR/casper/filesystem.squashfs" \
    -noappend -comp xz -b 1M -processors "$(nproc)" -quiet
du -sx --block-size=1 "$CHROOT" | cut -f1 > "$ISODIR/casper/filesystem.size"

echo "$DISTRO_NAME $VERSION \"$CODENAME\" - $ARCH ($(date +%Y%m%d))" > "$ISODIR/.disk/info"

cat > "$ISODIR/boot/grub/grub.cfg" <<'EOF'
set default=0
set timeout=5
insmod all_video
insmod gfxterm
set gfxpayload=keep

menuentry "Try or install CyberDeck OS" {
    linux /casper/vmlinuz boot=casper noeject quiet splash ---
    initrd /casper/initrd
}
menuentry "CyberDeck OS (safe graphics)" {
    linux /casper/vmlinuz boot=casper noeject nomodeset ---
    initrd /casper/initrd
}
EOF

# --- hybrid BIOS + UEFI ISO ---
log "Building ISO"
TMPISO="$WORK/$ISO_NAME"
# ISO level 3: filesystem.squashfs can be larger than 4 GiB with the full app and tool set.
# (grub-mkrescue passes these to xorriso in its native command syntax.)
grub-mkrescue -o "$TMPISO" "$ISODIR" -- -volid "$ISO_VOLID" -compliance iso_9660_level=3
( cd "$WORK" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256" )
cp "$TMPISO" "$WORK/$ISO_NAME.sha256" "$OUT/"
# What to share: the ISO, its checksum and the install guide.
cp "$REPO/docs/INSTALL.md" "$OUT/INSTALL.md"
log "Done: $OUT/$ISO_NAME ($(du -h "$TMPISO" | cut -f1))"
