# CyberOS 0.6.1

Arch Linux with the Hyprland desktop, set up and styled, with a graphical installer.

**Download** `cyberos-0.6.1-x86_64.iso` and `cyberos-0.6.1-x86_64.iso.sha256` below, check
it and write it to a USB stick: the step-by-step guide is in
[docs/INSTALL.md](https://github.com/w1zr/CyberOS/blob/main/docs/INSTALL.md).
Secure Boot must be off. Already installed? You get the desktop changes below with your next
update (Settings > Updates); no reinstall needed.

## New in 0.6.1
- **The installer always fits the screen.** On short screens (small laptops, small VM windows)
  its top was cut off; it now shrinks to fit above the CyberOS bar and stays centred, and on
  narrow screens (800x600, 1024x600) it is drawn a little smaller so all of it shows.

## New in 0.6
- **CyberDeck OS is now CyberOS.** The new name is everywhere you see it: the installer, the boot
  menu, the desktop, Settings and the apps. The GitHub repository moved to
  [w1zr/CyberOS](https://github.com/w1zr/CyberOS) (the old address forwards there). Already
  installed? Your system keeps updating as before; nothing to do.
- **Liquid glass is really see-through** now, with a lens-like edge, and the light that follows
  the pointer keeps to rounded shapes (no square corners at the ends of the bar). The **Black**
  glass tint is pure black.
- **Black and white app icons** (Settings > Bar and dock > App icons), in the dock and the menu:
  every icon in pure black and white.

## New in 0.5
- **Liquid glass** (Settings > Look > Glass): clear, bright glass with a sheen, a light along
  the edges and a soft glow that follows the pointer. One click with **Use liquid glass**, or
  pick each part: style (Frosted, Liquid, Solid), tint (Clear, Theme colour, Black), edge light,
  transparency and blur. The blur behind the glass is brighter and more colourful in Liquid.
- **Popups grow out of the button you click** and shrink back into it: the Wi-Fi, Bluetooth and
  sound panels from their bar icons, notifications from the bell, the Today card from the clock,
  the CyberOS Menu from the bar or dock. It follows your Motion settings.
- **ReTweaks 1.2.0**.

## New in 0.4
- **The USB stick opens the installer.** It looks as before, with a CyberOS bar underneath:
  **Command prompt** (Super+C), **Restart** and **Shut down**. When the install is done,
  **Done** restarts straight into CyberOS (a DVD, or the ISO in a VM, is ejected for you).
- **CyberOS's own apps** instead of the stock ones: **Files** (with archives: look inside,
  extract, compress), **Text**, **Photos**, **Player** and **Monitor**.
- **CyberOS's own panels**: Wi-Fi and Ethernet, Bluetooth (with pairing codes), Sound
  (devices and per-app volume), notifications, quick settings and the password dialog. No rofi,
  Thunar, pavucontrol, blueman or other stock panels in the menus.
- **Wobbly windows** (Settings > Motion: Subtle, Normal, Jelly) and an **infinite desktop**
  (Super+C on the desktop: an endless canvas you pan with Super+Ctrl+arrows).
- **ReTweaks** as an optional app in the installer and in Settings > Apps; it keeps itself up
  to date from GitHub (a daily check, or Settings > Updates in ReTweaks).
- **New wallpapers**: CyberOS (the new default), Black, Horizon, Hex Mesh and Contours.
- Smoother dock reveal (comes up within 26 px of the bottom and follows your Motion settings),
  icons centred in their circles and tiles everywhere.

## Fixed
- The installer could stop at the very end with "External command finished with errors".
- X11 apps (Steam, older games) sometimes couldn't open after login: XWayland is now checked and
  restarted when needed.
- Virtual machines: the screen now follows the VM window's size.
- Quickshell is rebuilt against Arch's current Qt (it warned about possible crashes).
- Missing icons in the wallpaper picker, the lock screen caret, Monitor's keyboard search.
- Known issues from the first release: NVIDIA's driver for supported cards, Steam's first start,
  lighter effects in virtual machines.

## Known issues
- NVIDIA cards older than the GTX 16xx use the open-source driver (NVIDIA's driver dropped
  them). Newer NVIDIA cards get NVIDIA's driver while installing (with internet) or from
  Settings > Apps.
- Steam can quit on its very first start (Valve bug
  [steam-for-linux#13893](https://github.com/ValveSoftware/steam-for-linux/issues/13893));
  CyberOS starts it again by itself.
- On older (BIOS) PCs started from a USB stick, take the stick out when the screen goes dark
  after **Done**, or the PC may start the installer again.
