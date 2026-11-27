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
- CyberDeck's own **notifications** (popups with actions, Do not disturb, history grouped by
  app), **quick settings** (Super+N or the bell: Wi-Fi, Bluetooth, Night light, volume,
  brightness, now playing) and **password dialog** for admin actions.
- **CyberDeck Settings** (Super+I): look, motion (styles, bounce, easing, per-part speed, live
  preview), windows, bar and dock, wallpaper, terminal and shell, apps, updates, system.
- 10 colour themes plus colours from your wallpaper, your own themes, recolourable CyberDeck
  wallpapers and live wallpapers.
- Optional apps in the installer (everyday, chat, media, gaming, development, security tools),
  boot menu themes (CyberDeck, MineGrub, Catppuccin) shown only when you dual boot.
- **Updates from GitHub**: CyberDeck's desktop updates with the rest of the system from a signed
  package repository (Settings > Updates).

## Known issues
- NVIDIA cards older than the GTX 16xx use the open-source driver (NVIDIA's driver dropped
  them). Newer NVIDIA cards get NVIDIA's driver while installing (with internet) or from
  Settings > Apps.
- Steam can quit on its very first start (Valve bug
  [steam-for-linux#13893](https://github.com/ValveSoftware/steam-for-linux/issues/13893));
  CyberDeck starts it again by itself.
