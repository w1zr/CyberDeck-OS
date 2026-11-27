# CyberDeck OS 0.3

The first public CyberDeck OS: Arch Linux with the Hyprland desktop, set up and styled, with a
graphical installer.

**Download** `cyberdeck-os-0.3-x86_64.iso` and `cyberdeck-os-0.3-x86_64.iso.sha256` below, check
it and write it to a USB stick: the step-by-step guide is in
[docs/INSTALL.md](https://github.com/w1zr/CyberDeck-OS/blob/main/docs/INSTALL.md).
Secure Boot must be off.

## What's in it
- The island bar with a **dynamic island** (volume and music cards), the dock (tinted icons,
  hover to reveal), desktop widgets, the CyberDeck Menu (Super+Space), overview (Super+Tab),
  wallpaper picker (Super+W), lock and sign-in screens with animations.
- **CyberDeck Settings** (Super+I): look, motion (styles, bounce, easing, per-part speed, live
  preview), windows, bar and dock, wallpaper, terminal and shell, apps, updates, system.
- 10 colour themes plus colours from your wallpaper, your own themes, recolourable CyberDeck
  wallpapers and live wallpapers.
- Optional apps in the installer (everyday, chat, media, gaming, development, security tools),
  boot menu themes (CyberDeck, MineGrub, Catppuccin) shown only when you dual boot.
- **Updates from GitHub**: CyberDeck's desktop updates with the rest of the system from a signed
  package repository (Settings > Updates).

## Known issues
- NVIDIA graphics: NVIDIA's driver isn't included; see the install guide's NVIDIA section.
- Steam can quit on its first start (Valve bug
  [steam-for-linux#13893](https://github.com/ValveSoftware/steam-for-linux/issues/13893)); start
  it again.
- In virtual machines blur is off and animations are short by default (VM graphics are slow).
