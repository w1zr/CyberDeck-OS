# Installing CyberDeck OS

CyberDeck OS is a free Linux system based on Ubuntu 24.04 LTS with the XFCE desktop.
You can try it from a USB stick without changing your computer, then install it if you like it.

## What you need
- A 64-bit PC (Intel or AMD), 4 GB RAM or more, 40 GB free disk space.
- A USB stick of 16 GB or more. **Everything on the stick will be erased.**
- The files: `cyberdeck-os-<version>-amd64.iso` and `cyberdeck-os-<version>-amd64.iso.sha256`.

## 1. Check the download
The ISO is large; a damaged download won't boot. Compare its checksum with the `.sha256` file.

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
1. Plug in the stick and restart the computer.
2. Open the boot menu while it starts (often **F12**, **F11**, **F10**, **Esc** or **F8**, depending on the maker) and choose the USB stick.
3. Choose **Try or install CyberDeck OS**. If the screen stays black, restart and choose **safe graphics**.

The live desktop runs from the stick. Nothing is installed yet.

## 4. Install
1. Double-click **Install CyberDeck OS** on the desktop.
2. Choose language, time zone and keyboard.
3. Choose where to install:
   - **Erase disk** removes everything on the chosen disk.
   - **Install alongside** keeps Windows (or another system) and lets you pick at start-up.
   - **Manual** is for people who know partitions.
   Back up anything important first. The installer never changes a disk until you confirm on the summary page.
4. Create your user name and password.
5. When it finishes, restart and remove the USB stick when asked.

## Secure Boot
CyberDeck OS boots with Secure Boot on most PCs. If a PC refuses to start it, turn Secure Boot off in the firmware settings.

## After installing
- **CyberDeck Appearance** (in Settings): wallpapers, live wallpapers, clear and liquid glass, layouts (CyberDeck, Mac-style, Windows 11-style, Windows 10-style, Classic), dark or light.
- **Software**: more apps, including Flathub.
- **ReTweaks**: tune and clean up the system.
- **CyberDeck Security** menu: security tools. Use them only on systems you own or have written permission to test.
- **Visual Studio Code** installs from Microsoft the first time you open it.
- **Steam** downloads its runtime from Valve the first time you open it.
