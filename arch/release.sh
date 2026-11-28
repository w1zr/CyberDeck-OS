#!/usr/bin/env bash
# Publish CyberDeck OS on GitHub (https://github.com/w1zr/CyberDeck-OS). Run it on the build PC
# in Git Bash, after a build (sudo bash arch/build.sh, which fills out/ and out/repo/):
#
#   arch/release.sh repo     sign the packages in out/repo and publish them as the [cyberdeck]
#                            update repository (the "repo" release, which installed systems
#                            update from). Asks for the signing key's passphrase.
#   arch/release.sh iso      publish out/cyberdeck-os-<version>-x86_64.iso (+ .sha256) as a new
#                            release vVERSION, with docs/RELEASE-NOTES.md as its notes
#   arch/release.sh check    show what would be published, publish nothing
#
# Needs: gh (signed in as the owner), gpg with CyberDeck's signing key (see docs/RELEASING.md).
# The private key never leaves this PC; only signatures (.sig) are uploaded.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
GH_REPO=w1zr/CyberDeck-OS
KEYFILE=arch/keys/cyberdeck-packages.asc
OUT="${OUT:-out}"          # e.g. OUT=out/release for a build made with OUTDIR
source <(tr -d '\r' < arch/cyberdeck.conf)

die() { echo "release: $*" >&2; exit 1; }
[ -f "$KEYFILE" ] || die "no public key in $KEYFILE (see docs/RELEASING.md: make the signing key first)"
FPR=$(gpg --show-keys --with-colons "$KEYFILE" | awk -F: '/^fpr/ { print $10; exit }')
[ -n "$FPR" ] || die "can't read the key in $KEYFILE"
gpg --list-secret-keys "$FPR" >/dev/null 2>&1 || die "this PC doesn't have the private key $FPR"
command -v gh >/dev/null || die "gh (GitHub CLI) is missing"

sign() {   # detached signature next to the file, made fresh
    rm -f "$1.sig"
    gpg --batch --yes --local-user "$FPR" --detach-sign --output "$1.sig" "$1"
    gpg --batch --verify "$1.sig" "$1" 2>/dev/null || die "signature check failed for $1"
}

case "${1:-}" in
check)
    echo "signing key : $FPR"
    echo "packages    : $(ls "$OUT"/repo/*.pkg.tar.zst 2>/dev/null | xargs -n1 basename | tr '\n' ' ')"
    echo "ISO         : $(ls "$OUT"/cyberdeck-os-"$VERSION"-x86_64.iso 2>/dev/null || echo none)"
    gh release view repo -R "$GH_REPO" >/dev/null 2>&1 && echo "repo release: exists" || echo "repo release: not yet"
    ;;
sign|repo)
    shopt -s nullglob
    pkgs=("$OUT"/repo/*.pkg.tar.zst)
    [ ${#pkgs[@]} -gt 0 ] || die "no packages in $OUT/repo (build first)"
    [ -f "$OUT/repo/cyberdeck.db.tar.gz" ] || die "no $OUT/repo/cyberdeck.db.tar.gz (build first)"
    echo "Signing ${#pkgs[@]} packages and the package list with $FPR"
    for p in "${pkgs[@]}"; do sign "$p"; done
    # pacman downloads "cyberdeck.db" (+ .sig); GitHub releases can't hold symlinks, so a copy
    cp -f "$OUT/repo/cyberdeck.db.tar.gz" "$OUT/repo/cyberdeck.db"
    sign "$OUT/repo/cyberdeck.db"
    if [ "$1" = sign ]; then echo "Signed (not published): $OUT/repo"; exit 0; fi
    files=("${pkgs[@]}" "${pkgs[@]/%/.sig}" "$OUT/repo/cyberdeck.db" "$OUT/repo/cyberdeck.db.sig")
    if ! gh release view repo -R "$GH_REPO" >/dev/null 2>&1; then
        gh release create repo -R "$GH_REPO" --latest=false --title "Package repository (updates)" \
            --notes "CyberDeck OS's signed package repository. Installed systems update from here automatically (pacman -Syu, or CyberDeck Settings > Updates). Nothing to download by hand: get the ISO from the newest vX release."
    fi
    gh release upload repo -R "$GH_REPO" --clobber "${files[@]}"
    # old package versions that the new list no longer names
    keep=$(for f in "${files[@]}"; do basename "$f"; done)
    gh release view repo -R "$GH_REPO" --json assets --jq '.assets[].name' | while read -r a; do
        grep -qxF "$a" <<<"$keep" || { echo "removing old $a"; gh release delete-asset repo "$a" -R "$GH_REPO" -y; }
    done
    echo "Published. Installed systems get it with their next update."
    ;;
iso)
    iso="$OUT/cyberdeck-os-$VERSION-x86_64.iso"
    [ -f "$iso" ] && [ -f "$iso.sha256" ] || die "no $iso (+ .sha256): build first"
    ( cd "$OUT" && sha256sum -c "$(basename "$iso").sha256" ) || die "the ISO doesn't match its checksum"
    # only release builds: a live USB that boots straight into the installer (not a test build
    # made with LIVE_MODE=desktop in arch/local.conf)
    [ "$(cat "$iso.livemode" 2>/dev/null)" = installer ] \
        || die "this ISO is a test build (live mode: $(cat "$iso.livemode" 2>/dev/null || echo unknown)); rebuild without LIVE_MODE=desktop"
    size=$(stat -c %s "$iso")
    [ "$size" -lt 2147483648 ] || die "the ISO is over GitHub's 2 GB limit per file"
    tag="v$VERSION"                      # one release per version, no dates in names
    gh release view "$tag" -R "$GH_REPO" >/dev/null 2>&1 \
        && die "release $tag already exists: raise VERSION in arch/cyberdeck.conf for a new ISO"
    [ -f docs/RELEASE-NOTES.md ] || die "write docs/RELEASE-NOTES.md first"
    gh release create "$tag" -R "$GH_REPO" --latest --title "CyberDeck OS $VERSION" \
        --notes-file docs/RELEASE-NOTES.md "$iso" "$iso.sha256"
    echo "Published $tag"
    ;;
*)
    sed -n '2,17p' "$0"; exit 2 ;;
esac
