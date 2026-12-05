#!/usr/bin/env bash
# Runs inside the Arch build container (called by build-packages.sh). Builds the
# cyberdeck-desktop package from this repository into the local repo /work/repo, and writes the
# list of files it owns to /work/desktop-files.txt (the ISO build leaves those out of airootfs,
# so pacman installs them instead and later updates can replace them).
#
# What the package holds (everything CyberOS's updates should be able to change):
#   /usr/local/bin/cyberdeck-*, kitty   tools, Settings    (not cyberdeck-install: live USB only)
#   /usr/local/lib/cyberdeck/*          helpers, cdstyle.py (the apps' shared look; not postinstall)
#   /usr/share/applications/cyberdeck-* menu entries       (not the installer's)
#   /usr/share/dbus-1/services/org.cyberdeck.*  CyberOS Files answers "show in folder" and the
#                                       Xfce desktop's file manager calls
#   /usr/share/xfce4/helpers/cyberdeck-files.desktop  Xfce's "preferred file manager" choice
#   /usr/local/share/applications/*     overrides: hide apps CyberOS's panels and apps replace, Steam's
#   /usr/share/cyberdeck/...            themes, fastfetch art, Hyprland base config, wallpaper
#                                       renderer, the package signing key
#   /usr/share/polkit-1/actions/org.cyberdeck.*, /usr/share/sddm/themes/cyberdeck, /etc/pam.d/cyberdeck-lock
#   /etc/xdg/quickshell/cyberdeck, cyberdeck-lock   the bar, dock, island and lock screen
#   /usr/lib/systemd/user/cyberdeck-update-check.*  the update check
set -euo pipefail
log() { echo "[$(date +%T)] $*"; }
source /src/arch/cyberdeck.conf
REPO=/work/repo
STAGE=/work/desktop-stage
A=/src/arch/airootfs

rm -rf "$STAGE"; mkdir -p "$STAGE"
put() {   # put SOURCE DEST MODE
    install -D -m "$3" "$1" "$STAGE/$2"
}
for f in "$A"/usr/local/bin/*; do
    n=$(basename "$f"); [ "$n" = cyberdeck-install ] && continue
    put "$f" "usr/local/bin/$n" 755
done
for f in "$A"/usr/local/lib/cyberdeck/*; do
    n=$(basename "$f"); [ "$n" = postinstall ] && continue
    put "$f" "usr/local/lib/cyberdeck/$n" 755
done
for f in "$A"/usr/share/applications/cyberdeck-*.desktop; do
    n=$(basename "$f"); [ "$n" = cyberdeck-install.desktop ] && continue
    put "$f" "usr/share/applications/$n" 644
done
for f in "$A"/usr/share/dbus-1/services/org.cyberdeck.*.service; do
    put "$f" "usr/share/dbus-1/services/$(basename "$f")" 644
done
put "$A/usr/share/xfce4/helpers/cyberdeck-files.desktop" usr/share/xfce4/helpers/cyberdeck-files.desktop 644
for f in "$A"/usr/local/share/applications/*.desktop; do         # Steam's; hides pavucontrol, blueman, nm-connection-editor, mpv, btop
    put "$f" "usr/local/share/applications/$(basename "$f")" 644
done
for f in "$A"/usr/share/cyberdeck/*; do
    [ -f "$f" ] && put "$f" "usr/share/cyberdeck/$(basename "$f")" 644
done
# Firefox: CyberOS's start page and dark look, through Firefox's own policy file
put "$A/usr/share/cyberdeck/firefox/policies.json" etc/firefox/policies/policies.json 644
for f in "$A"/usr/share/cyberdeck/start/*; do put "$f" "usr/share/cyberdeck/start/$(basename "$f")" 644; done
for f in /src/arch/themes/*.theme; do put "$f" "usr/share/cyberdeck/themes/$(basename "$f")" 644; done
put /src/branding/wallpapers/render.py usr/share/cyberdeck/render-wallpaper.py 644
put /src/arch/shell/hypr/cyberdeck.lua usr/share/cyberdeck/hypr/cyberdeck.lua 644
for f in "$A"/usr/share/polkit-1/actions/org.cyberdeck.*; do
    put "$f" "usr/share/polkit-1/actions/$(basename "$f")" 644
done
for f in "$A"/usr/share/sddm/themes/cyberdeck/*; do
    put "$f" "usr/share/sddm/themes/cyberdeck/$(basename "$f")" 644
done
put "$A/etc/pam.d/cyberdeck-lock" etc/pam.d/cyberdeck-lock 644
for d in cyberdeck cyberdeck-lock; do
    for f in /src/arch/shell/$d/*; do put "$f" "etc/xdg/quickshell/$d/$(basename "$f")" 644; done
done
for f in /src/arch/pkg-desktop/systemd/*; do
    put "$f" "usr/lib/systemd/user/$(basename "$f")" 644
done
if [ -f /src/arch/keys/cyberdeck-packages.asc ]; then
    put /src/arch/keys/cyberdeck-packages.asc usr/share/cyberdeck/keys/cyberdeck-packages.asc 644
fi
( cd "$STAGE" && find . -type f -o -type l | sed 's|^\./||' | sort ) > /work/desktop-files.txt

# version: the CyberOS version plus the build time, so every build is newer than the last
# (major.minor only: pacman compares the parts in order, so "0.6.1.2026…" would sort below the
# earlier "0.6.2026…" and installed systems would skip it; the date keeps point releases newer)
PKGVER="$(echo "$VERSION" | cut -d. -f1,2).$(date -u +%Y%m%d.%H%M)"
log "Building cyberdeck-desktop $PKGVER ($(wc -l < /work/desktop-files.txt) files)"
b=/home/builder/build/cyberdeck-desktop
rm -rf "$b"; mkdir -p "$b"
cp /src/arch/pkg-desktop/PKGBUILD /src/arch/pkg-desktop/cyberdeck-desktop.install "$b/"
chown -R builder: /home/builder/build "$STAGE"
su builder -c "cd '$b' && CD_STAGE='$STAGE' CD_PKGVER='$PKGVER' makepkg --noconfirm --nodeps --force"
rm -f "$REPO"/cyberdeck-desktop-*.pkg.tar.zst*          # only the newest one in the repo
cp "$b"/cyberdeck-desktop-*.pkg.tar.zst "$REPO/"
