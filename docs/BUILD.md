# Building CyberDeck OS

CyberDeck OS is built from Arch Linux with Arch's own `archiso` tool, inside the official Arch
container image. Build machine: WSL2 Ubuntu 24.04 on Windows with `podman`.

Build the ISO (as root in WSL, about 15 minutes, or 35 the first time while Calamares compiles):

    wsl -u root -e bash "/mnt/c/CyberDeck OS/arch/build.sh"

The log goes to `/var/tmp/cyberdeck-arch-build.log` in WSL; work happens in
`/var/tmp/cyberdeck-arch`. The ISO and its `.sha256` land in `out/`. If a VM has the old ISO
open, the build writes a timestamped copy next to it instead of failing.

## How the image is made (`arch/`)
- `build.sh` starts `docker.io/library/archlinux` with podman and runs `build-in-container.sh`.
- `build-packages.sh` builds the software Arch doesn't package from its official upstream source
  (`arch/pkg/*/PKGBUILD`, pinned checksums) into a local repo. Today that's Calamares 3.4.3, whose
  source signature is checked with `sqv` against the maintainer's key.
- `build-in-container.sh` starts from Arch's `releng` profile and:
  - adds `packages.x86_64` (Arch's official repositories only) and drops releng's rescue-disk
    extras;
  - switches networking to NetworkManager and boots to SDDM and Hyprland;
  - turns off releng's SSH server, cloud-init and boot-time waits;
  - copies `airootfs/` (scripts, SDDM theme, installer launcher) and `skel/` (Hyprland, Waybar,
    foot, rofi, swaync, fastfetch settings) into the image, adds `themes/`, renders the artwork
    from `branding/`, sets up the live user, and runs `mkarchiso`.
- The installer (`arch/calamares/`) copies the live image to disk. Then
  `/usr/local/lib/cyberdeck/postinstall` removes the live user, auto-login, live-only services
  and the installer itself, restores the normal initramfs, sets up pacman's keys and keeps
  CyberDeck's os-release across updates.

## Testing in the VM
The VirtualBox VM "CyberDeck OS" (3D on, 8 GB RAM, 60 GB disk) boots `out/cyberdeck-os-<version>-x86_64.iso`.
Its test account for installs is in `out/vm-test-login.txt` (git-ignored, VM only).
