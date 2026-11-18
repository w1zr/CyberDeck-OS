# CyberDeck OS

A real, bootable, installable Linux distribution: lightweight, dark-first, inspired by Zorin OS Lite.
Built on **Ubuntu 24.04 LTS (noble)**, the same base as Zorin OS 18, with **XFCE** and the **Calamares** installer.
Owner decisions (2026-11-17): XFCE desktop, VirtualBox for testing, WSL2 Ubuntu 24.04 as the build machine, code in `C:\CyberDeck OS`.

## Hard rules
- Real OS only: no mockups, fake launchers, placeholder buttons or invented numbers. Don't call anything working until it's been tested in the VM.
- Never copy Zorin's proprietary parts or its branding/trademarks. Use open-source equivalents and CyberDeck's own artwork.
- Lightweight first: every package and service needs a reason. One app per job.
- Packages come only from Ubuntu's official archive (or a vendor's signed apt repo). Never download unverified binaries or scripts, and never add Kali repos (they break Ubuntu).
- Never run destructive disk commands on the host. The installer never auto-formats a disk.
- Never overwrite existing VMs or disks. Ask before anything that needs admin rights.
- Use Opus 5.5 for subagents. Ask the owner before using a lower model for implementation.
- Security tools are for systems the owner owns or has written permission to test. Don't add background security services.

## Layout
| Folder | What |
|---|---|
| `config/` | build settings (release, mirror, version) |
| `packages/` | package lists: install, remove, security core/optional |
| `desktop/` | XFCE defaults (panel, launcher, icon sizes) copied into `/etc/skel` |
| `branding/` | logo, wallpaper, Plymouth, LightDM greeter, os-release |
| `installer/` | Calamares settings and branding |
| `optimizations/` | disabled services, sysctl, zram |
| `security/` | CyberDeck Security menu category and tool installer |
| `build/` | `build-iso.sh` (runs in WSL as root) |
| `vm/` | VirtualBox VM creation script |
| `tests/` | QA checklist, ISO checks, resource measurement |
| `docs/` | how to build and update, package list, changes |
| `out/` | build output (git-ignored) |

## Icon sizes (owner spec 2026-11-17)
Dock/panel 40-48 px · launcher 48-64 px · settings categories 32-40 px · desktop 48-56 px · tray 20-24 px. Test at 1920x1080, 1366x768 and 1280x800.
