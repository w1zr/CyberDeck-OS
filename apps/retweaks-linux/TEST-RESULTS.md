# ReTweaks for Linux: test results

**Test machine:** VirtualBox VM "CyberDeck OS ReTweaks Test" (2 CPU, 4 GB, BIOS, NAT), CyberDeck OS 0.1 live
session built from branch `retweaks-linux`. Tested 2026-11-18 by reading screenshots of the VM.

**How it was tested:**

- `tests/vm_check.py` covers the backend. It does each real action, reads the result back from the system, and
  undoes it.
- `tests/gui_drive.py` covers the GUI. It drives the real ReTweaks window through its own button handlers.
- `tests/smoke_pages.py` opens every page and was also run in the build chroot under WSLg.

The checks run in the live ISO. Later fixes were installed over it in the same VM, then the ISO was rebuilt with
all of them.

## Passed in the VM

| Area | Checks |
|---|---|
| Install | ISO build installs ReTweaks with no errors. The app is found in the app menu with its icon, opens from the menu, and shows the welcome tour on first run (keyboard works) |
| Monitor | Hardware report (CPU, GPU, disk, monitor). Live readings. Health Check (11 checks). Hardware export as TXT, JSON and CSV. 15 s snapshot. Sensor CSV log |
| Tweaks | Apply, state readback and exact undo for writeback, max_map_count, BBR, shadows, Thunar hidden files, recent files, journal cap, core dumps. `/etc/sysctl.d/98-retweaks.conf` is removed after undo. One-shots: flush DNS, apt clean, thumbnails, journal trim, TRIM, package repair, autoremove. `dpkg --verify`. Presets tick their tweaks. `retweaks --list` |
| Admin prompts | With the live session's polkit grant disabled (as on an installed system), the ReTweaks password prompt appears. Cancel → "Cancelled: administrator permission was not given." The password works, and isn't asked again for 5 minutes. The helper refuses packages that aren't in the list |
| Display | Stretched resolution 1024x800 on the 1280x800 panel. Auto-revert after 15 s with no answer. Keep keeps it and saves it for sign-in. Back to native removes that |
| Benchmark | CPU benchmark (2479 / 4884 MB/s). MangoHud installed from the archive and its overlay drawn in glxgears. FPS test: 153.4 FPS average, 1 % low 43.7, 0.1 % low 38.1 |
| Games | Finds `~/.minecraft/options.txt`. Applies Low (only existing keys, backup first) from the API and from the page. Restores the original backup |
| Startup | Lists 11 autostart entries. Disables and re-enables a system entry from the API and from the page. Adds and removes your own entry |
| Network | DNS to 8.8.8.8 and back to automatic (read back from NetworkManager). DNS speed test (20.7 ms). Ping test (34.8 ms, 0 % loss) |
| Storage | Cache size measured. Cleanup runs |
| Crosshair | Overlay shows on top (composited) and F9 hides/shows it. Share code and `.rtxhair` round trips. Online gallery loads (33 designs) |
| Auto clicker / mouse | XTest clicks reach a real window. Auto clicker → CPS test reads 13.2 CPS. F9 global key grab |
| Rules | Lower priority (no password); raise priority (admin) |
| Transfers | Encrypted upload to litterbox and download; contents match |
| Audio | Devices listed; volume set and read back; volume lock holds 55 % when another program changes it |
| Daily tools | Keep awake (systemd-inhibit), keep on top, OCR read "CyberDeck 2026" (Tesseract installed on demand), image to WEBP, images to PDF, SHA-256 |
| Appearance | Gradient wallpaper set on the desktop and restored. Theme switch |
| Drivers | `ubuntu-drivers` installed on demand. Recommendation shown (open-vm-tools-desktop in the VM) |
| Every page | All 25 pages open with no errors |

## Bugs found in the VM and fixed

1. **CPU benchmark started extra copies of the program.** It used multiprocessing "spawn", which re-runs the main
   module. It now uses threads; hashlib releases the GIL, so all cores still work. `__main__.py` is also guarded.
2. **Closing the app could error on pages that were never opened.** Fixed.
3. **The welcome tour ignored Enter.** Next is now the default, focused button.
4. **IPv6 DNS addresses showed nmcli's `\:` escaping.** Fixed.
5. **The Install MangoHud button showed after MangoHud was installed.** Fixed.
6. **The resolution list defaulted to the largest mode.** It now defaults to the current mode.
7. **Buttons inside cards stretched to full width.** Fixed.

## Not verified in the VM (and why)

| Feature | Reason |
|---|---|
| 4D render benchmark result | Firefox opens the benchmark page, but on first start Firefox asks the user to accept its Terms of Use. Accepting is the owner's decision, so the test stopped there. Same page and local result bridge as the Windows version |
| CPU governor tweak, Game Mode, auto Game Mode | VirtualBox has no CPU frequency control, so ReTweaks correctly shows "Unavailable". The working path needs a real PC |
| Temperatures and fan speeds | The VM has no sensors; the page correctly says so. Needs a real PC |
| GPU load | The VM's GPU driver (vmwgfx/llvmpipe) doesn't report load; shown as Unavailable. AMD (`gpu_busy_percent`) and NVIDIA (`nvidia-smi`) need real hardware |
| Install updates, Install recommended drivers | They use the same tested helper and apt path. They weren't run, because they'd upgrade or install drivers in the test VM for a long time |
| Bluetooth, printing, Avahi, ModemManager, man-db, apport/motd tweaks | Those services aren't installed in CyberDeck OS, so the tweaks correctly show "Not installed on this system" |
| Installed (not live) system | Admin prompts were tested by turning off the live grant. A full Calamares install wasn't done for this app |
