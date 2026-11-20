#!/usr/bin/env bash
# Quick rebuild after small changes to CyberDeck's own files: copy them into the chroot left
# by the last build-iso.sh run, then redo squashfs + ISO (minutes instead of a full rebuild).
# Only for files in desktop/tools and security/; package changes need build-iso.sh.
#   sudo bash build/repack-iso.sh
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO/config/build.conf"
WORK="${WORK:-/var/tmp/cyberdeck-build}"
CHROOT="$WORK/chroot"; ISODIR="$WORK/iso"; OUT="$REPO/out"
ISO_NAME="cyberdeck-os-${VERSION}-${ARCH}.iso"
[[ $EUID -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
[[ -d "$CHROOT/usr" && -d "$ISODIR/casper" ]] || { echo "No previous build in $WORK; run build-iso.sh." >&2; exit 1; }
log() { echo "[$(date +%T)] $*"; }

T="$REPO/desktop/tools"
install -m 0644 "$T/cyberdeck_settings.py" "$T/cyberdeck_layout.py" "$CHROOT/usr/lib/cyberdeck/"
install -m 0755 "$T/cyberdeck-appearance" "$T/cyberdeck-livewall" "$T/cyberdeck-glass" "$T/cyberdeck-vscode" "$CHROOT/usr/bin/"
install -m 0755 "$T/install-vscode" "$T/system-helper" "$T/extras-helper" "$CHROOT/usr/libexec/cyberdeck/"
install -m 0755 "$T/cyberdeck-archbox" "$CHROOT/usr/bin/"
install -m 0644 "$T/org.cyberdeck.extras-helper.policy" "$T/org.cyberdeck.system-helper.policy" "$CHROOT/usr/share/polkit-1/actions/"
install -m 0644 "$T/cyberdeck-appearance.desktop" "$T/cyberdeck-vscode.desktop" "$CHROOT/usr/share/applications/"
install -m 0644 "$T/picom.conf" "$T/glass.css" "$CHROOT/usr/share/cyberdeck/"
install -m 0644 "$T/appearance.json" "$CHROOT/etc/cyberdeck/appearance.json"
cp -a "$REPO/desktop/skel/." "$CHROOT/etc/skel/"
install -d "$CHROOT/etc/skel/.config/gtk-3.0"
{ cat "$T/panel.css"; echo '/* CYBERDECK-GLASS-BEGIN */'; sed 's/@ALPHA@/0.72/g' "$T/glass.css"; echo '/* CYBERDECK-GLASS-END */'; } \
    > "$CHROOT/etc/skel/.config/gtk-3.0/gtk.css"
install -m 0644 "$REPO/branding/neofetch-logo.txt" "$CHROOT/usr/share/cyberdeck/neofetch-logo.txt"
install -m 0755 "$REPO/installer/live-installer-icon" "$REPO/installer/run-installer" "$CHROOT/usr/libexec/cyberdeck/"
install -m 0644 "$REPO/installer/cyberdeck-install.desktop" "$CHROOT/usr/share/applications/"
# installer look: branding text/style + freshly rendered welcome image and slideshow
python3 "$REPO/branding/installer/render.py" "$WORK/assets/installer"
install -m 0644 "$REPO"/installer/calamares/branding/cyberdeck/branding.desc \
    "$REPO"/installer/calamares/branding/cyberdeck/stylesheet.qss \
    "$WORK"/assets/installer/*.png "$CHROOT/etc/calamares/branding/cyberdeck/"
sed -i -E "s/^(\s*(version|shortVersion):\s+).*/\1$VERSION/; s/^(\s*versionedName:\s+).*/\1$DISTRO_NAME $VERSION/; s/^(\s*shortVersionedName:\s+).*/\1CyberDeck $VERSION/" \
    "$CHROOT/etc/calamares/branding/cyberdeck/branding.desc"
install -m 0755 "$REPO/security/cyberdeck-tool" "$REPO/security/cyberdeck-flatpak-tool" "$CHROOT/usr/bin/"

log "Repacking filesystem.squashfs"
mksquashfs "$CHROOT" "$ISODIR/casper/filesystem.squashfs" -noappend -comp xz -b 1M -processors "$(nproc)" -quiet
du -sx --block-size=1 "$CHROOT" | cut -f1 > "$ISODIR/casper/filesystem.size"
log "Building ISO"
grub-mkrescue -o "$WORK/$ISO_NAME" "$ISODIR" -- -volid "$ISO_VOLID" -compliance iso_9660_level=3
( cd "$WORK" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256" )
cp "$WORK/$ISO_NAME" "$WORK/$ISO_NAME.sha256" "$OUT/"
cp "$REPO/docs/INSTALL.md" "$OUT/INSTALL.md"
log "Done: $OUT/$ISO_NAME ($(du -h "$WORK/$ISO_NAME" | cut -f1))"
