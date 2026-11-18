# ReTweaks for Linux

Linux port of RETWEAKS, the owner's Windows PC optimizer, for CyberDeck OS (Ubuntu 24.04 + XFCE).
GPL-3.0-only, the same as RETWEAKS.

- `PORTING.md`: what each Windows feature became, and what couldn't be ported and why.
- `TEST-RESULTS.md`: what was tested in the CyberDeck OS VM.
- `install.sh`: installs into the image. `build/chroot-setup.sh` runs it after installing `packages.list`.
- `tests/`: `vm_check.py` (backend, real actions with undo), `gui_drive.py` (GUI) and `smoke_pages.py`
  (every page). They're installed to `/usr/share/retweaks/tests/` and run by hand only.

Run from the repo: `PYTHONPATH=. python3 -m retweaks`. The command line has `retweaks --list`,
`retweaks --preset KEY [--undo]`, `retweaks --undo-all` and `retweaks --page NAME`.
