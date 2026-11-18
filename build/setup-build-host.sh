#!/usr/bin/env bash
# One-time setup of the WSL Ubuntu 24.04 build machine. Run as root.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
    debootstrap squashfs-tools xorriso mtools dosfstools rsync \
    grub-common grub-pc-bin grub-efi-amd64-bin \
    librsvg2-bin ca-certificates \
    python3-cairo ffmpeg fonts-dejavu-core
echo "Build host ready."
