# Building CyberDeck OS

CyberDeck OS is built from Arch Linux with Arch's own `archiso` tool, inside the official Arch
container image. Build machine: WSL2 Ubuntu 24.04 on Windows with `podman`.

Build the ISO (as root in WSL, about 15 minutes, or 35 the first time while Calamares compiles):

    wsl -u root -e bash "/mnt/c/CyberDeck OS/arch/build.sh"

The log goes to `/var/tmp/cyberdeck-arch-build.log` in WSL; work happens in
`/var/tmp/cyberdeck-arch`. The ISO and its `.sha256` land in `out/`. If a VM has the old ISO
open, the build writes a timestamped copy next to it instead of failing.

What the live USB boots into: release ISOs open the installer only (with a command prompt,
Super+C, plus Restart and Shut down). For testing, a build can keep the full live desktop with
its Install button: copy `arch/local.conf.example` to `arch/local.conf` (git-ignored) and set
`LIVE_MODE=desktop`. The build writes the mode to `out/<iso>.livemode`, and `arch/release.sh iso`
refuses to publish a `desktop` build.

## How the image is made (`arch/`)
- `build.sh` starts `docker.io/library/archlinux` with podman and runs `build-in-container.sh`.
- `build-packages.sh` builds the software Arch doesn't package from its official upstream source
  (`arch/pkg/*/PKGBUILD`, pinned checksums) into a local repo: Calamares 3.4.3 (its source
  signature is checked with `sqv` against the maintainer's key) and the MineGrub and Catppuccin
  boot menu themes. It then runs `build-desktop-pkg.sh`, which packages CyberDeck itself as
  `cyberdeck-desktop` (tools and Settings from `airootfs/usr/local`, the shell from
  `arch/shell/` into `/etc/xdg/quickshell`, the Hyprland base config, themes, polkit rules, the
  SDDM theme, the update check). Its version is `VERSION.date.time`, so every build is newer.
- `build-in-container.sh` starts from Arch's `releng` profile and:
  - adds `packages.x86_64` (Arch's official repositories only) and drops releng's rescue-disk
    extras;
  - switches networking to NetworkManager and boots to SDDM and Hyprland;
  - turns off releng's SSH server, cloud-init and boot-time waits;
  - installs `cyberdeck-desktop` with pacman (so installed systems can update it), copies the
    rest of `airootfs/` (live-USB and system settings) and `skel/` (per-user settings: the
    Hyprland loader, Waybar, foot, rofi, fastfetch) into the image, renders the artwork
    from `branding/`, sets up the live user, and runs `mkarchiso`;
  - copies the local package repository to `out/repo/` for `arch/release.sh repo`.
- The installer (`arch/calamares/`) copies the live image to disk. Then
  `/usr/local/lib/cyberdeck/postinstall` removes the live user, auto-login, live-only services
  and the installer itself, restores the normal initramfs, sets up pacman's keys and keeps
  CyberDeck's os-release across updates.

## Testing in the VM
The VirtualBox VM "CyberDeck OS" (3D on, 8 GB RAM, 60 GB disk) boots `out/cyberdeck-os-<version>-x86_64.iso`.
Its test account for installs is in `out/vm-test-login.txt` (git-ignored, VM only).

## Publishing
See [RELEASING.md](RELEASING.md): sign and upload the package repository and the ISO to GitHub
with `arch/release.sh`.
