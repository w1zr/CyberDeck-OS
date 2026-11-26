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
5. When it finishes, restart and remove the USB stick.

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
- **CyberDeck Shell** (the bar, Quickshell): Settings > Bar > Style: Island (one pill in the
  middle), Islands, Pills, Flat or Notch; top or bottom; hide until the mouse touches the edge.
  Click the clock for the Today card (calendar, weather, CPU/memory/disk). Settings > Look >
  Desktop widgets adds a big clock, weather, gauges and now playing to the desktop. Waybar is
  still there as the classic bar (Settings > Bar > Bar).
- **Smooth in virtual machines**: Settings > Look > Effects is Automatic, which turns off blur and
  shadows and shortens animations in a VM (their 3D is slow); choose Full for the glass look.
- **Weather**: click the weather pill for a 3-day forecast (from wttr.in; turn it off in Settings > Bar).
- **SSH server**: off by default. Turn it on with `sudo systemctl enable --now sshd`.

### Keyboard shortcuts (Super is the Windows key)
| Keys | Does |
|---|---|
| Super+Space | app launcher |
| Super+Enter | terminal |
| Super+E / Super+B | files / Firefox |
| Super+Q | close window |
| Super+F / Super+V | fullscreen / float window |
| Super+I | **CyberDeck Settings**: layout (CyberDeck, Mac-style, Windows-style), theme, transparency and blur, bar position/style/items, dock, clock, wallpaper, device name, lock timer, display scale |
| Super+T | colour theme (Mono, Forest, Ember, Cyber) |
| Super+W | wallpaper (add your own in Settings > Wallpaper, or to `~/Pictures/Wallpapers`) |
| Super+Shift+Enter | showcase layout (btop, fastfetch, matrix, cava) |
| Super+N | dashboard: Wi-Fi and Bluetooth toggles, theme, wallpaper, screenshot, Settings, lock, power, volume, media, notifications |
| Super+/ | list of all shortcuts |
| Super+L | lock screen |
| Super+X | power menu |
| Super+Shift+S / Print | screenshot of an area (to clipboard) / whole screen (to Pictures) |
| Super+Ctrl+V | clipboard history |
| Super+1…9 | switch workspace (Super+Shift+number moves the window) |
