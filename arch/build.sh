#!/usr/bin/env bash
# Build the CyberDeck OS (Arch) ISO. Runs on the WSL Ubuntu build machine as root:
#   sudo bash arch/build.sh
# The real work happens inside Arch's official container image (docker.io/library/archlinux),
# using Arch's own ISO builder, mkarchiso. Output: out/cyberdeck-os-<version>-x86_64.iso
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${WORK:-/var/tmp/cyberdeck-arch}"
LOG=/var/tmp/cyberdeck-arch-build.log
[[ $EUID -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
mkdir -p "$WORK"
# Local build options (git-ignored, optional): e.g. LIVE_MODE=desktop for test builds whose live
# USB keeps the full desktop. Releases use the defaults (LIVE_MODE=installer).
# shellcheck disable=SC1091
# A LIVE_MODE or OUTDIR given on the command line wins over local.conf, e.g. a release build:
#   env LIVE_MODE=installer OUTDIR="/mnt/c/CyberDeck OS/out/release" bash arch/build.sh
cli_mode="${LIVE_MODE:-}"
[ -f "$REPO/arch/local.conf" ] && . "$REPO/arch/local.conf"
LIVE_MODE="${cli_mode:-${LIVE_MODE:-installer}}"
OUTDIR="${OUTDIR:-$REPO/out}"          # where the ISO and repo/ go
mkdir -p "$OUTDIR"
podman pull -q docker.io/library/archlinux:latest >/dev/null
# --privileged: mkarchiso needs to bind-mount and chroot while building the image.
podman run --rm --privileged -e LIVE_MODE="$LIVE_MODE" \
    -v "$REPO":/src:ro -v "$WORK":/work -v "$OUTDIR":/out \
    docker.io/library/archlinux:latest \
    bash /src/arch/build-in-container.sh 2>&1 | tee "$LOG"
rc=${PIPESTATUS[0]}
echo "BUILD_EXIT=$rc" | tee -a "$LOG"
exit "$rc"
