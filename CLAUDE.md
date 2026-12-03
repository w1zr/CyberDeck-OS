# CyberOS

**Name** (owner decision 2026-12-02): the OS is **CyberOS** everywhere people see it (was
"CyberDeck OS"); GitHub repo `w1zr/CyberOS`. Hidden internal names stay `cyberdeck`
(commands like `cyberdeck-settings`, `/usr/share/cyberdeck`, `~/.config/cyberdeck`, the
`cyberdeck-desktop` package, the `[cyberdeck]` update repo, the signing key's user id) so
installed systems keep updating; don't rename those without a migration plan.

A real, bootable, installable Linux distribution: dark-first, very customizable ("riced" look).
**Base: Arch Linux** (owner decision 2026-11-19: "Please just build it off of Arch"), built with
Arch's official `archiso`, Hyprland desktop (XFCE "Lite" session for machines without working 3D),
and the Calamares installer built from its official source. The earlier Ubuntu 24.04 build is tag
`ubuntu-0.2` (its files stay in `build/`, `packages/` etc. until the Arch build replaces them; the
Arch build lives in `arch/`).
Owner decisions (2026-11-17): VirtualBox for testing, WSL2 Ubuntu 24.04 as the build machine (Arch
builds run in an official Arch container there), code in `C:\CyberDeck OS`.

## Hard rules
- Real OS only: no mockups, fake launchers, placeholder buttons or invented numbers. Don't call anything working until it's been tested in the VM.
- Never copy Zorin's proprietary parts or its branding/trademarks. Use open-source equivalents and CyberOS's own artwork.
- Lightweight first: every package and service needs a reason. One app per job.
- Packages come only from Arch's official repositories (or a vendor's signed repo). Software Arch doesn't package is built from its official upstream source with a CyberOS PKGBUILD and pinned checksums. Never download unverified binaries or scripts. (Ubuntu build: Ubuntu's official archive only, never Kali repos.)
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
| `security/` | CyberOS Security menu category and tool installer |
| `build/` | `build-iso.sh` (runs in WSL as root) |
| `vm/` | VirtualBox VM creation script |
| `tests/` | QA checklist, ISO checks, resource measurement |
| `docs/` | how to build and update, package list, changes |
| `out/` | build output (git-ignored) |

## Icon sizes (owner spec 2026-11-17)
Dock/panel 40-48 px · launcher 48-64 px · settings categories 32-40 px · desktop 48-56 px · tray 20-24 px. Test at 1920x1080, 1366x768 and 1280x800.
