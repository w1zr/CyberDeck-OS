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
mkdir -p "$WORK" "$REPO/out"
podman pull -q docker.io/library/archlinux:latest >/dev/null
# --privileged: mkarchiso needs to bind-mount and chroot while building the image.
podman run --rm --privileged \
    -v "$REPO":/src:ro -v "$WORK":/work -v "$REPO/out":/out \
    docker.io/library/archlinux:latest \
    bash /src/arch/build-in-container.sh 2>&1 | tee "$LOG"
rc=${PIPESTATUS[0]}
echo "BUILD_EXIT=$rc" | tee -a "$LOG"
exit "$rc"
