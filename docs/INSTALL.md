# Installing CyberDeck OS

CyberDeck OS is a free Linux system built on **Arch Linux**, with the Hyprland desktop.
You can try it from a USB stick without changing your computer, then install it if you like it.

(The older Ubuntu-based CyberDeck 0.2 is kept in git as tag `ubuntu-0.2`.)

## What you need
- A 64-bit PC (Intel or AMD), 4 GB RAM or more, 20 GB free disk space.
- A USB stick of 4 GB or more. **Everything on the stick will be erased.**
- The files: `cyberdeck-os-<version>-x86_64.iso` and `cyberdeck-os-<version>-x86_64.iso.sha256`.

## 1. Check the download
A damaged download won't boot. Compare its checksum with the `.sha256` file.

Windows (PowerShell, in the download folder):

    Get-FileHash .\cyberdeck-os-*.iso -Algorithm SHA256
    Get-Content .\cyberdeck-os-*.iso.sha256

Linux or macOS:

    sha256sum -c cyberdeck-os-*.iso.sha256

The two long numbers must match exactly.

## 2. Make a bootable USB stick
Pick one tool:
- **balenaEtcher** (Windows, macOS, Linux): Flash from file → choose the ISO → choose the stick → Flash.
- **Rufus** (Windows): choose the stick and the ISO; if asked, pick **"Write in DD Image mode"**.
- **Ventoy** (Windows, Linux): install Ventoy on the stick once, then just copy the ISO onto it.

## 3. Start from the USB stick
1. Turn **Secure Boot off** in the PC's firmware settings (see below).
2. Plug in the stick and restart. Open the boot menu while it starts (often **F12**, **F11**,
   **F10**, **Esc** or **F8**) and choose the USB stick.
3. Choose **CyberDeck OS (x86_64, UEFI)** (or **BIOS** on older PCs).

The live desktop starts on its own and runs from the stick. Nothing is installed yet.

## 4. Install
1. Click **Install** in the top bar (or open **Install CyberDeck OS** from the app launcher, Super+Space).
2. Choose language, time zone and keyboard.
3. Choose where to install:
   - **Erase disk** removes everything on the chosen disk.
   - **Install alongside** keeps Windows (or another system) and lets you pick at start-up.
   - **Manual partitioning** is for people who know partitions.
   Back up anything important first. Nothing on a disk changes until you press **Install**
   on the summary page and confirm.
4. Enter your name, login name, computer name and password.
5. **Apps (optional):** tick anything you want installed with the system - everyday apps
   (office, mail, notes, passwords), chat (Discord, Telegram, Signal, Element), media and
   creative (VLC, OBS, Kdenlive, GIMP, Krita, Blender), gaming (Steam with Proton, Prism
   Launcher for Minecraft, Lutris/Wine, emulators), development, and security and pentesting
   tools (Nmap, Wireshark, Metasploit, Hashcat, Ghidra and more - only for systems you own or
   may test). All from Arch's official repositories; this needs an internet connection, and
   anything you skip can be added later in CyberDeck Settings > Apps.
6. **Boot menu:** pick its look - CyberDeck, MineGrub (Minecraft style) or Catppuccin. The menu
   only shows when you dual boot (another system such as Windows is found); otherwise CyberDeck
   starts straight away (hold Shift or Esc while starting to see it). Change it later in
   CyberDeck Settings > System > Boot menu.
7. When it finishes, restart and remove the USB stick.

The installed system asks for your password on the CyberDeck sign-in screen. The live session's
auto-login, the Install button and the installer itself are removed during installation.

## Secure Boot
This ISO is not Secure Boot signed (Arch's install media isn't either), so turn Secure Boot off
in the firmware settings before starting from the stick.

## In a virtual machine
VirtualBox: enable **3D acceleration** and give the VM 4 GB RAM or more. VMware and Hyper-V guest
tools are included too.

## Already running Arch Linux?
You don't need the ISO: `./install.sh` in this repository puts the CyberDeck desktop on your
existing Arch system (packages from Arch's official repos, your configs backed up first,
`./install.sh --restore` to undo). See the README.

## After installing
- **Apps** (CyberDeck Settings > Apps, Super+I): one click installs Office and PDF (LibreOffice,
  Papers), Video and music (VLC), Photos and drawing (GIMP, Inkscape), a Code editor (Code - OSS),
  Windows apps (Wine, so `.exe` files open with a double-click) or Gaming (Steam with Proton,
  Lutris, Wine, GameMode, MangoHud and the right 32-bit graphics drivers). Everything comes from
  Arch's official repositories; Gaming switches on Arch's own multilib repo.
- **Live wallpapers** (Settings > Wallpaper): eight animated CyberDeck loops, or your own MP4/WebM
  videos. They play behind your windows without sound and pause during full-screen apps and on
  battery. Off by default.
- **Software**: `sudo pacman -Syu` updates everything; `sudo pacman -S <name>` installs an app
  from Arch's official repositories.
- **Sign-in screen**: pick **Hyprland** (the normal desktop) or **Xfce Session** (lighter, for PCs
  whose graphics struggle) in the bottom-left menu.
- **Known issue, Steam:** Valve's current Steam client (build 1794536281) can quit on its first
  start with "Steam is already running" in its log; it is an open Valve bug
  (https://github.com/ValveSoftware/steam-for-linux/issues/13893), seen on many distributions.
  Close every Steam process and start Steam again; on laptops with NVIDIA graphics, starting it
  on the built-in graphics has helped others.
- **Bar, dock and widgets** (Quickshell): the island bar in the middle (logo, music, workspace dots,
  date, time, status, weather); other styles: Islands, Pills, Flat, Notch. Click the time for the
  Today card. The **dock** along the bottom: pinned and open apps, icons grow under the pointer,
  dots show open windows; click switches to an app, middle-click opens another window,
  right-click closes it; icons Original or **Tinted** in the theme colour (Settings > Bar and dock).
  **Desktop widgets**: a big two-tone clock, weather, usage, music, a calendar and a to-do list;
  they step aside while windows are open (Settings > Look). Waybar is still there as the classic bar.
- **Motion** (Settings > Motion): Smooth, Snappy, Bouncy, Calm or Off, how long animations take,
  and what moves (windows, workspaces, menus and notifications, the shell).
- **Terminal and shell** (Settings > Apps): Kitty (foot in virtual machines, whose graphics Kitty
  can't use) or Alacritty; Bash, Zsh or Fish. Zsh and Fish install when picked.
- **Lock screen** (Super+L): the date over a big clock, your picture and a greeting; type your
  password and press Enter. **Sign-in screen**: press any key to sign in.
- **Smooth in virtual machines**: Settings > Look > Effects is Automatic, which turns off blur and
  shadows and shortens animations in a VM (their 3D is slow); choose Full for the glass look.
- **Weather**: click the weather pill for a 3-day forecast (from wttr.in; turn it off in Settings > Bar).
- **SSH server**: off by default. Turn it on with `sudo systemctl enable --now sshd`.

### Keyboard shortcuts (Super is the Windows key)
| Keys | Does |
|---|---|
| Super+Space | app launcher |
| Super+Enter | terminal (Kitty, foot or Alacritty: Settings > Apps) |
| Super+E / Super+B | files / Firefox |
| Super+Q | close window |
| Super+F / Super+V | fullscreen / float window |
| Super+I | **CyberDeck Settings**: Home (quick switches), Look (layout, theme, glass, widgets), Motion, Bar and dock, Wallpaper, Apps (terminal, shell, app bundles), System |
| Super+T | colour theme (Dusk, Cyber, Ember, Forest, Mono, Ocean, Rose, Sand, Violet, From wallpaper) |
| Super+W | wallpaper picker: arrows to browse, Enter to set (add your own in Settings > Wallpaper, or to `~/Pictures/Wallpapers`) |
| Super+Tab | overview: every workspace and its windows; type to find a window |
| Super+Shift+Enter | showcase layout (btop, fastfetch, matrix, cava) |
| Super+N | dashboard: Wi-Fi and Bluetooth toggles, theme, wallpaper, screenshot, Settings, lock, power, volume, media, notifications |
| Super+/ | list of all shortcuts |
| Super+L | lock screen |
| Super+X | power menu |
| Super+Shift+S / Print | screenshot of an area (to clipboard) / whole screen (to Pictures) |
| Super+Ctrl+V | clipboard history |
| Super+1…9 | switch workspace (Super+Shift+number moves the window) |
