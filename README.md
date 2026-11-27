# CyberDeck OS

A dark, very customisable Linux system you can install from a USB stick. It's **Arch Linux** with
the **Hyprland** desktop, set up and styled for you: a floating island bar that grows to show your
music and volume, a dock, desktop widgets, smooth adjustable motion, and one Settings app for all
of it. Free and open source (GPL-3.0).

![The CyberDeck desktop](docs/screenshots/desktop.png)

| | |
|---|---|
| ![CyberDeck Menu](docs/screenshots/menu.png) | ![CyberDeck Settings, Motion page](docs/screenshots/settings.png) |
| **CyberDeck Menu** (Super+Space): apps, categories, search with sums and Settings | **CyberDeck Settings** (Super+I): every option, with a live motion preview |

![The dynamic island showing the volume](docs/screenshots/island.png)

## Get it

1. **Download** the newest `cyberdeck-os-<version>-x86_64.iso` and its `.sha256` from
   [Releases](https://github.com/w1zr/CyberDeck-OS/releases/latest).
2. **Check** the download, **write it to a USB stick**, **start** your PC from the stick and click
   **Install**. Nothing on your disk changes until you confirm on the installer's last page.

The full, step-by-step guide (with Windows commands, boot-menu keys for each PC brand, dual
booting next to Windows, and what to do when something goes wrong) is in
**[docs/INSTALL.md](docs/INSTALL.md)**.

**You need:** a 64-bit Intel or AMD PC, 4 GB of RAM (8 GB is nicer), 20 GB of disk, and a USB
stick of 4 GB or more (it will be erased). Secure Boot must be off.

## Updates

CyberDeck updates itself like the rest of Arch: **CyberDeck Settings > Updates** (or
`sudo pacman -Syu`) brings Arch's updates and CyberDeck's own (the desktop, Settings, themes and
tools) in one go. CyberDeck's updates come from a package repository on this GitHub page, signed
with CyberDeck's key; your computer refuses anything that isn't signed by it. CyberDeck looks for
updates a few minutes after you sign in and twice a day and tells you when there are new ones;
nothing installs without you. Details: [docs/UPDATING.md](docs/UPDATING.md).

## What you get

- **The island bar**: one floating pill with the menu, music, workspaces, date and time, status
  and weather. It's a **dynamic island**: it grows into a card when you change the volume or a new
  song starts (title, cover and controls). Other styles: Islands, Pills, Flat, Notch.
- **The dock**: pinned and open apps, icons that grow under the pointer, original or tinted
  icons in any colour, now playing, and hover-to-reveal.
- **Desktop widgets**: a big two-tone clock, weather, usage bars or rings, music, a calendar and
  a to-do list, on frosted cards that step aside when windows open.
- **Motion you control**: Smooth, Snappy, Lively, Bouncy, Calm or Minimal, plus how bouncy,
  which easing curve, the overall length and a speed for windows, workspaces and the desktop,
  with a live preview of the curve.
- **Your look**: 10 colour themes or colours taken from your wallpaper, your own themes, the
  font, corner rounding and outline of the bar, dock and cards, glass transparency and blur,
  CyberDeck wallpapers (recolour them in any colour) and live video wallpapers.
- **The CyberDeck Menu, lock screen, sign-in screen**: all in the same style, with animations
  when you sign in and unlock.
- **Window layouts**: tiles or a main window and a stack; gaps, borders, dimming, focus.
- **Terminal and shell**: Kitty, foot or Alacritty; Bash (default), Zsh or Fish; fastfetch when a
  terminal opens if you want it, with CyberDeck's logo in letters.
- **Apps when you install**: tick everyday apps, chat, media and creative apps, gaming (Steam,
  Prism Launcher, Lutris), development tools and security/pentesting tools in the installer, all
  from Arch's official repositories. Add more later in Settings > Apps.
- **Boot menu** (only shown when you dual boot): CyberDeck, MineGrub or Catppuccin style.
- **Save your setup** to one file and load it on another computer.
- **Automatic time zone**, from your network location.

## Already running Arch Linux?

You don't need the ISO. `./install.sh` in this repository puts the CyberDeck desktop on your Arch
system (packages from Arch's official repositories, your configs backed up first):

```sh
git clone https://github.com/w1zr/CyberDeck-OS.git && cd CyberDeck-OS
./install.sh --dry-run    # see what it will do
./install.sh              # install (your configs are backed up first)
./install.sh --restore    # undo
```

Then sign out and pick **Hyprland** on the sign-in screen.

## Building it yourself

The ISO is built with Arch's own `archiso` in the official Arch container. See
[docs/BUILD.md](docs/BUILD.md); publishing a release is in [docs/RELEASING.md](docs/RELEASING.md).

## Help and contributing

- Something broke? Check [Troubleshooting](docs/INSTALL.md#troubleshooting), then open an
  [issue](https://github.com/w1zr/CyberDeck-OS/issues) with what you did and what happened.
- Want to help? See [CONTRIBUTING.md](CONTRIBUTING.md). Security problems: [SECURITY.md](SECURITY.md).

## Credits

CyberDeck OS stands on [Arch Linux](https://archlinux.org), [Hyprland](https://hyprland.org),
[Quickshell](https://quickshell.org), [Calamares](https://calamares.io) and many other free
projects; their software keeps its own licences. The boot menu themes are
[MineGrub](https://github.com/Lxtharia/minegrub-theme) and
[Catppuccin](https://github.com/catppuccin/grub) (MIT). The desktop's layout was inspired by
[DarkShadowShell](https://github.com/shadowww-dev/DarkShadowShell); CyberDeck's code, artwork and
wallpapers are its own. CyberDeck OS is not affiliated with Arch Linux.

CyberDeck OS is free software under the [GNU General Public License v3.0](LICENSE).
