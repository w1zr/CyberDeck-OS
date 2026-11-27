#!/usr/bin/env bash
# Runs inside the Arch build container (called by build-packages.sh). Builds the optional `retweaks`
# package (ReTweaks for Linux, apps/retweaks-linux) into the local repo /work/repo. The files are
# staged with the app's own install.sh, so the package holds exactly what a manual install would:
#   /usr/bin/retweaks                         launcher
#   /usr/lib/retweaks/retweaks/               the Python app (byte-compiled)
#   /usr/libexec/retweaks/retweaks-helper     root helper, run only through pkexec
#   /usr/share/polkit-1/actions/org.cyberdeck.retweaks.policy
#   /usr/share/applications/retweaks.desktop, /usr/share/icons/hicolor/scalable/apps/retweaks.svg
#   /usr/share/retweaks/                      app list, crosshair gallery, icons, QA scripts
# It is not in packages.x86_64: the installer and CyberDeck Settings offer it as an optional app.
set -euo pipefail
log() { echo "[$(date +%T)] $*"; }
REPO=/work/repo
STAGE=/work/retweaks-stage
APP=/src/apps/retweaks-linux

APPVER=$(sed -n 's/^VERSION = "\([0-9.]*\)".*/\1/p' "$APP/retweaks/util.py")
[ -n "$APPVER" ] || { echo "Couldn't read VERSION from retweaks/util.py" >&2; exit 1; }
# the app version plus the build time, so every build is newer than the last
PKGVER="${APPVER}.$(date -u +%Y%m%d.%H%M)"

rm -rf "$STAGE"; mkdir -p "$STAGE"
sh "$APP/install.sh" "$STAGE"
log "Building retweaks $PKGVER ($(cd "$STAGE" && find . -type f | wc -l) files)"
b=/home/builder/build/retweaks
rm -rf "$b"; mkdir -p "$b"
cp /src/arch/pkg-retweaks/PKGBUILD "$b/"
chown -R builder: /home/builder/build "$STAGE"
su builder -c "cd '$b' && RT_STAGE='$STAGE' RT_PKGVER='$PKGVER' makepkg --noconfirm --nodeps --force"
rm -f "$REPO"/retweaks-*.pkg.tar.zst*          # only the newest one in the repo
cp "$b"/retweaks-*.pkg.tar.zst "$REPO/"
