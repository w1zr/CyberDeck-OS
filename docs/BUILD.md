# Building CyberDeck OS

Build machine: WSL2 Ubuntu 24.04 on Windows (`wsl -d Ubuntu-24.04`).

1. One-time setup (as root in WSL):
   `bash "/mnt/c/CyberDeck OS/build/setup-build-host.sh"`
2. Build the ISO (as root in WSL, ~20-40 min):
   `bash "/mnt/c/CyberDeck OS/build/build-iso.sh"`
   Work happens in `/var/tmp/cyberdeck-build` inside WSL. The ISO and its
   `.sha256` land in `out/`.
3. Create the test VM (PowerShell on Windows):
   `powershell -ExecutionPolicy Bypass -File vm\create-vm.ps1` (add `-Efi` for UEFI).
   It refuses to run if a VM or disk with that name already exists.

## How the image is made
- `debootstrap` installs a base Ubuntu noble system from archive.ubuntu.com.
- `build/chroot-setup.sh` runs inside it: apt sources (Ubuntu archive + Mozilla's
  signed repo for Firefox, key fingerprint checked), `packages/install.list`,
  branding, XFCE defaults into `/etc/skel`, zram, Calamares config.
- The system is packed into `casper/filesystem.squashfs` and `grub-mkrescue`
  makes a hybrid BIOS + UEFI ISO.
- The installer (Calamares) copies the squashfs to disk, installs the matching
  grub package (BIOS or UEFI) from `/var/cache/cyberdeck/grub`, removes the
  live-only packages and installs the bootloader. It never formats a disk until
  the user picks a layout and confirms.

## Known limits (v0.1)
- The ISO's own boot loader is not Secure Boot signed (installed systems use
  Ubuntu's signed shim + grub).
- Security toolkit and Plymouth theme are not in this build yet.
