# Installing CyberDeck OS

CyberDeck OS is a free Linux system built on **Arch Linux** with the **Hyprland** desktop. You
start it from a USB stick, which opens the CyberDeck installer (nothing on your computer changes
until you confirm the install). This guide goes step by step; it takes about 30 minutes.

Contents: [What you need](#what-you-need) · [1. Download](#1-download) ·
[2. Check the download](#2-check-the-download) · [3. Make the USB stick](#3-make-the-usb-stick) ·
[4. Start from the USB stick](#4-start-from-the-usb-stick) · [5. Install](#5-install) ·
[6. First start](#6-first-start) · [Dual booting with Windows](#dual-booting-with-windows) ·
[NVIDIA graphics](#nvidia-graphics) · [Virtual machines](#in-a-virtual-machine) ·
[Troubleshooting](#troubleshooting) · [Removing CyberDeck](#removing-cyberdeck)

## What you need
- A 64-bit PC with an Intel or AMD processor (most PCs from the last 12 years).
- **4 GB of RAM** or more (8 GB is smoother), and **20 GB** of free disk space (40 GB or more if
  you'll install games).
- A **USB stick of 4 GB or more**. Everything on it will be erased.
- An internet connection is recommended (for the time zone, weather and optional apps), but the
  install itself works offline.
- **Back up anything important** before installing. The installer is careful, but disks are
  disks.

## 1. Download
On the [Releases page](https://github.com/w1zr/CyberDeck-OS/releases/latest), download both:
- `cyberdeck-os-<version>-x86_64.iso` - the system (about 1.9 GB)
- `cyberdeck-os-<version>-x86_64.iso.sha256` - its checksum

(The release called "Package repository" is for updates; you never need to download it.)

## 2. Check the download
A damaged download won't start, or worse, half works. The checksum proves the file is exactly
the one that was published.

**Windows** (PowerShell: right-click the Start button > Terminal, then go to your Downloads):

```powershell
cd $HOME\Downloads
(Get-FileHash .\cyberdeck-os-*.iso -Algorithm SHA256).Hash.ToLower()
Get-Content .\cyberdeck-os-*.iso.sha256
```

The long number from the first command must match the start of the second line exactly.

**Linux or macOS** (in the download folder):

```sh
sha256sum -c cyberdeck-os-*.iso.sha256      # says "OK" when it matches
```

If they don't match, download the ISO again.

## 3. Make the USB stick
Pick one tool. Each one erases the stick.

- **Rufus** (Windows, [rufus.ie](https://rufus.ie)): Device = your stick, Boot selection =
  *SELECT* the ISO, leave the rest, press **START**. When it asks how to write the image, pick
  **"Write in DD Image mode"** (important: ISO mode won't start CyberDeck).
- **balenaEtcher** (Windows, macOS, Linux, [etcher.balena.io](https://etcher.balena.io)): *Flash
  from file* > the ISO > *Select target* > the stick > **Flash**.
- **Ventoy** (Windows, Linux, [ventoy.net](https://www.ventoy.net)): install Ventoy on the stick
  once, then copy the ISO onto it like a normal file. Handy if you keep several systems on one
  stick.
- **Linux command line**: `sudo dd if=cyberdeck-os-<version>-x86_64.iso of=/dev/sdX bs=4M
  status=progress oflag=sync` (replace `sdX` with the stick, check with `lsblk` first: the wrong
  letter erases the wrong disk).

## 4. Start from the USB stick
1. **Turn Secure Boot off.** CyberDeck's USB stick isn't Secure Boot signed (Arch's isn't
   either). Restart, open the firmware setup (often **F2** or **Del** right after power on; on
   Windows 11 you can also use Settings > System > Recovery > Advanced startup > Restart now >
   Troubleshoot > Advanced options > UEFI Firmware Settings), find **Secure Boot** (usually under
   *Boot* or *Security*), set it to **Disabled**, save and exit (often **F10**).
2. **Plug in the stick and restart.** As the PC starts, press the **boot menu key** and pick the
   USB stick (the line that says *UEFI* if there are two):

   | PC brand | Boot menu key | | PC brand | Boot menu key |
   |---|---|---|---|---|
   | Acer | F12 | | HP | F9 (or Esc, then F9) |
   | ASUS | F8 or Esc | | Lenovo | F12 (or the small Novo button) |
   | Dell | F12 | | MSI | F11 |
   | Gigabyte | F12 | | Samsung | F2 or Esc |
   | ASRock | F11 | | Microsoft Surface | hold Volume Down while pressing Power |

3. In CyberDeck's boot menu choose **CyberDeck OS (x86_64, UEFI)** (older PCs show a BIOS menu
   with the same name).

The CyberDeck installer opens on its own and runs from the stick. Nothing is installed yet.
The bar under the installer has:
- **Command prompt** (or press **Super+C**, Super is the Windows key): a terminal, for checking
  disks (`lsblk`), the network (`ip a`) or anything else before installing. Type `exit` to close it.
- **Restart** and **Shut down**: click twice (the first click asks you to confirm).
- **Open the installer**: shows up if you closed the installer with Cancel.

## 5. Install
1. The installer is already open (if you closed it, click **Open the installer** in the bar).
2. **Welcome, Location, Keyboard**: choose your language, time zone (CyberDeck guesses it from
   your network) and keyboard layout. Type in the test box to check the keyboard.
3. **Partitions** - where CyberDeck goes:
   - **Erase disk** - removes *everything* on the chosen disk and uses all of it. Simplest.
   - **Install alongside** - keeps Windows (or another system) and splits the disk; drag the
     divider to choose the sizes. See [Dual booting](#dual-booting-with-windows) first.
   - **Replace a partition** / **Manual partitioning** - for people who know partitions. With
     manual partitioning, UEFI PCs need an EFI system partition (FAT32, mounted at `/boot/efi`,
     300 MB or more) and a root partition (`/`, ext4 or btrfs).
   Pick the right disk in the drop-down at the top (check its size). Nothing on any disk changes
   until you press **Install** on the summary page and confirm.
4. **Users**: your name, login name, the computer's name and a password (you'll type it to sign
   in, unlock and install software).
5. **Apps (optional)**: tick anything you want installed with the system - everyday apps
   (office, mail, notes, passwords), chat (Discord, Telegram, Signal, Element), media and
   creative (VLC, OBS, Kdenlive, GIMP, Krita, Blender), gaming (Steam with Proton, Prism Launcher
   for Minecraft, Lutris/Wine, emulators), development, and security and pentesting tools (Nmap,
   Wireshark, Metasploit, Hashcat, Ghidra and more - only use them on systems you own or have
   written permission to test). All come from Arch's official repositories and need internet;
   anything you skip can be added later in CyberDeck Settings > Apps.
6. **Boot menu**: pick its look - CyberDeck, MineGrub (Minecraft style) or Catppuccin. The menu
   only appears when you dual boot; otherwise CyberDeck starts straight away (hold **Shift** or
   **Esc** while starting to see it). Change it later in Settings > System > Boot menu.
7. **Summary**: read it. Press **Install** and confirm. It takes 5 to 20 minutes.
8. When it says *All done*, click **Done**: the computer restarts into CyberDeck OS (a DVD, or the
   ISO in a virtual machine, is ejected for you). Remove the USB stick when the screen goes dark.

## 6. First start
- The CyberDeck **sign-in screen** shows a clock: press any key, type your password, press Enter.
- **Super+I** opens CyberDeck Settings (Super is the Windows key). Good first stops:
  - *Look*: theme and colours, glass, font and corner rounding.
  - *Motion*: how things move (with a live preview).
  - *Bar and dock*: bar style, the dynamic island, dock size and icons.
  - *Wallpaper*: still and live wallpapers, and whether the sign-in screen uses yours.
  - *Updates*: CyberDeck's version and updates.
- **Super+Space** opens the CyberDeck Menu; **Super+/** lists every shortcut.
- **Updates**: CyberDeck tells you when updates are ready; install them from Settings > Updates
  (or run `sudo pacman -Syu`). See [UPDATING.md](UPDATING.md).
- **Software**: Settings > Apps installs bundles with one click (office, media, gaming, security
  tools); `sudo pacman -S <name>` installs any app from Arch's official repositories.

### Keyboard shortcuts (Super is the Windows key)
| Keys | Does |
|---|---|
| Super+Space | the CyberDeck Menu: apps, search, sums, Settings |
| Super+Enter | terminal (Kitty, foot or Alacritty: Settings > Terminal) |
| Super+E / Super+B | files / Firefox |
| Super+Q | close the window |
| Super+F / Super+V | fullscreen / float the window |
| Super+I | CyberDeck Settings |
| Super+T | colour theme |
| Super+W | wallpaper picker (arrows to browse, Enter to set) |
| Super+Tab | overview of every workspace; type to find a window |
| Super+N | notifications and quick settings (Wi-Fi, Bluetooth, Do not disturb, Night light, volume) |
| Super+/ | every shortcut |
| Super+L | lock the screen |
| Super+X | power menu |
| Super+Shift+S / Print | screenshot of an area (to the clipboard) / the whole screen (to Pictures) |
| Super+Ctrl+V | clipboard history |
| Super+1…9 | switch workspace (Super+Shift+number moves the window there) |
| Super+Shift+Enter | the showcase layout (btop, fastfetch, matrix rain, cava) |

## Dual booting with Windows
- In Windows first: **turn off Fast Startup** (Control Panel > Power Options > *Choose what the
  power buttons do* > *Change settings that are currently unavailable* > untick *Turn on fast
  startup*), and if the disk is encrypted with **BitLocker**, write down your recovery key
  (aka.ms/myrecoverykey) - changing the boot order can make Windows ask for it once.
- Make room: Windows' *Disk Management* > right-click the Windows partition > *Shrink Volume*
  (leave Windows at least 30 GB free), or let the installer's **Install alongside** do it.
- After installing, the boot menu (in the style you picked) lists **CyberDeck OS** and
  **Windows Boot Manager**; CyberDeck is the default. If Windows is missing from it, start
  CyberDeck once and run `sudo grub-mkconfig -o /boot/grub/grub.cfg` (it finds Windows with
  os-prober).
- Your PC's clock may jump by some hours between the two systems; fix it in Windows with
  (Administrator PowerShell)
  `reg add "HKLM\System\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /d 1 /t REG_DWORD /f`.

## NVIDIA graphics
Intel and AMD graphics work out of the box. For NVIDIA:
- **GeForce GTX 16xx, RTX 20xx or newer**: the installer notices your card and installs
  NVIDIA's own driver from Arch's repositories (it needs internet while installing; it's too big
  to fit on the USB stick). Missed it, or installed offline? CyberDeck Settings > Apps shows an
  **NVIDIA graphics driver** button on PCs with such a card; restart afterwards.
- **Older NVIDIA cards** (GTX 10xx and before): NVIDIA's current driver doesn't support them, so
  CyberDeck keeps the open-source driver (nouveau). It works, but games are slow; see the
  [Arch Wiki NVIDIA page](https://wiki.archlinux.org/title/NVIDIA) for the legacy options.
- The **live USB** always uses the open-source driver. If its desktop won't start on your NVIDIA
  PC, pick **Xfce Session** in the sign-in screen's session menu (bottom left), which needs no 3D.

## In a virtual machine
- **VirtualBox**: Settings > Display: Graphics Controller **VMSVGA**, Video Memory 128 MB,
  **Enable 3D Acceleration** on; 4 GB RAM or more, 2 or more CPUs, a 30 GB disk, EFI on
  (System > Motherboard > Enable EFI). Guest tools are included.
- **VMware** and **Hyper-V** guest tools are included too.
- VMs draw slowly, so CyberDeck uses a lighter blur and no shadows there (Settings > Look >
  Effects: Automatic; choose Full for everything, or Light if it still stutters). If VirtualBox is very slow on Windows,
  Hyper-V or WSL is probably on, which forces VirtualBox into a slow mode.

## Troubleshooting
| Problem | Try |
|---|---|
| The PC starts Windows, not the stick | Use the boot menu key (table above); check Secure Boot is off; with Rufus, write in **DD Image mode** |
| "Secure Boot violation" | Secure Boot is still on: turn it off in the firmware setup |
| Black screen after the boot menu | Start again, press **e** on the CyberDeck line, add `nomodeset` at the end of the `linux` line, press **Ctrl+X**. On NVIDIA see [above](#nvidia-graphics) |
| The desktop is slow or flickers | Settings > Look > Effects > **Light**; or pick **Xfce Session** at sign-in |
| No Wi-Fi | Click the network icon in the bar, pick your network and type its password; some Broadcom chips need `sudo pacman -S broadcom-wl` (over Ethernet or phone tethering) |
| No sound | Click the volume in the bar, then the output's name, and pick the right device (Advanced… there opens `pavucontrol` for sound-card profiles such as HDMI) |
| The installer doesn't see my disk | In the firmware setup set the SATA mode from **RAID/RST** to **AHCI** (Windows needs a fix first: search "switch RAID to AHCI Windows") |
| Windows is missing from the boot menu | `sudo grub-mkconfig -o /boot/grub/grub.cfg` |
| Forgot the password | Start the USB stick, open a terminal, `sudo mount /dev/<root-partition> /mnt && sudo arch-chroot /mnt passwd <your-login>` |
| Updates fail with a signature error | `sudo pacman -Sy archlinux-keyring && sudo pacman -Syu` |

Still stuck? Open an [issue](https://github.com/w1zr/CyberDeck-OS/issues) with your PC model,
what you did and what you saw (a photo of the screen helps).

## Removing CyberDeck
- **CyberDeck was the only system**: install another system over it the same way.
- **Next to Windows**: in Windows, open *Disk Management*, delete CyberDeck's partitions (the
  ones Windows can't read, *not* the EFI partition) and extend Windows into the free space. Then
  remove CyberDeck's boot entry: Administrator PowerShell `bcdedit /enum firmware`, find the
  CyberDeck / GRUB entry's `{id}`, `bcdedit /delete {id}`. Your firmware's boot order may still
  list it once; Windows starts normally either way.

(The older Ubuntu-based CyberDeck 0.2 is kept in git as the tag `ubuntu-0.2`.)
