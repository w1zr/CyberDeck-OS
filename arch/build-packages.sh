#!/usr/bin/env bash
# Runs inside the Arch build container (called by build-in-container.sh). Builds the packages
# CyberDeck makes itself from official upstream sources (arch/pkg/*/PKGBUILD) into a local repo
# at /work/repo, which the ISO build installs from. Already-built versions are reused.
set -euo pipefail
log() { echo "[$(date +%T)] $*"; }
REPO=/work/repo
mkdir -p "$REPO"

pacman -S --noconfirm --needed base-devel sudo >/dev/null
id builder >/dev/null 2>&1 || useradd -m builder
echo 'builder ALL=(ALL) NOPASSWD: /usr/bin/pacman' > /etc/sudoers.d/builder

for dir in /src/arch/pkg/*/; do
    name=$(basename "$dir")
    # shellcheck disable=SC1091
    ver=$(. "$dir/PKGBUILD"; echo "$pkgver-$pkgrel")
    # packages built on Qt's private API (marked in their PKGBUILD) are rebuilt when Qt changes
    stamp="$REPO/.$name.built-with"
    want="$ver"
    if grep -q '^# cyberdeck: rebuild when qt6-base changes' "$dir/PKGBUILD"; then
        want="$ver qt6-base $(pacman -Si qt6-base | awk '/^Version/ { print $3; exit }')"
        [ "$(cat "$stamp" 2>/dev/null)" = "$want" ] || rm -f "$REPO/$name-$ver-"*.pkg.tar.zst
    fi
    if ls "$REPO/$name-$ver-"*.pkg.tar.zst >/dev/null 2>&1; then
        log "$name $ver: already built"
        continue
    fi
    log "Building $name $ver from source"
    b=/home/builder/build/$name
    rm -rf "$b"; mkdir -p "$b"; cp -a "$dir/." "$b/"; chown -R builder: /home/builder/build
    su builder -c "cd '$b' && makepkg --syncdeps --noconfirm --cleanbuild --needed"
    cp "$b"/*.pkg.tar.zst "$REPO/"
    echo "$want" > "$stamp"
done
# CyberDeck's own desktop package, from this repository (every build is a new version)
bash /src/arch/build-desktop-pkg.sh
# ReTweaks for Linux (optional app, apps/retweaks-linux): offered by the installer and Settings
bash /src/arch/build-retweaks-pkg.sh
rm -f "$REPO"/cyberdeck.db* "$REPO"/cyberdeck.files*
repo-add -q "$REPO/cyberdeck.db.tar.gz" "$REPO"/*.pkg.tar.zst
log "Local repo: $(ls "$REPO"/*.pkg.tar.zst | xargs -n1 basename | tr '\n' ' ')"
