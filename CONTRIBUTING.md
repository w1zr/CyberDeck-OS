# Contributing to CyberDeck OS

Thanks for helping! Bug reports, ideas and fixes are all welcome.

## Reporting a bug
Open an [issue](https://github.com/w1zr/CyberDeck-OS/issues) with:
- your PC (or VM) and graphics (Intel, AMD, NVIDIA),
- the CyberDeck version (`pacman -Q cyberdeck-desktop`, or the ISO name),
- what you did, what you expected and what happened (a screenshot or photo helps).

## Changing CyberDeck
- `arch/shell/` - the bar, dock, island, widgets, menus (`cyberdeck/`) and lock screen
  (`cyberdeck-lock/`), in QML for Quickshell; `arch/shell/hypr/cyberdeck.lua` - the Hyprland config.
- `arch/airootfs/usr/local/bin/` - CyberDeck Settings (`cyberdeck-settings`, Python + GTK 4 /
  libadwaita), `cyberdeck-apply` (turns settings into config files), `cyberdeck-theme`,
  `cyberdeck-wallpaper` and the other tools.
- `arch/themes/`, `branding/` - colour themes, logo, wallpapers (drawn by `branding/wallpapers/render.py`).
- `arch/calamares/` - the installer; `arch/build-in-container.sh` - how the ISO is made.

Try a change on a running CyberDeck by copying the file into place (QML: restart the shell with
`qs -c cyberdeck kill; cyberdeck-shell &`), then build an ISO ([docs/BUILD.md](docs/BUILD.md)) and test it in a VM
before opening a pull request.

## House rules
- **Real features only**: no mock-ups, placeholder buttons or made-up numbers.
- **Lightweight**: every package and background service needs a reason; one app per job.
- **Packages** come only from Arch's official repositories, or are built from their official
  upstream source with a PKGBUILD and pinned checksums. Never unverified binaries or scripts.
- **Your own work**: no copied artwork, themes or code from other projects unless their licence
  allows it and it's credited.
- Security tools are for systems you own or have written permission to test.

By contributing you agree your work is shared under the project's licence (GPL-3.0).
