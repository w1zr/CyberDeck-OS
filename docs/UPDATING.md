# Updating CyberDeck OS

CyberDeck is Arch Linux underneath, so it's a *rolling* system: there are no big upgrades to
wait for, just regular updates that keep everything current.

## How to update
- **CyberDeck Settings > Updates** (Super+I): *Check now* shows what's waiting, *Update* opens a
  terminal, asks for your password and installs everything. Keep the computer on until it says
  **Done**, then sign out and back in (restart after kernel or graphics driver updates).
- Or in a terminal: `sudo pacman -Syu`

CyberDeck looks for updates a few minutes after you sign in and twice a day, and tells you once
when new ones are ready. It never installs anything by itself. Turn the check off in Settings >
Updates > *Look for updates automatically*.

Update every week or two. If you wait months, update Arch's keyring first:
`sudo pacman -Sy archlinux-keyring && sudo pacman -Syu`.

## Where updates come from
| What | From | Checked by |
|---|---|---|
| The system, apps, drivers, Hyprland, Quickshell... | Arch Linux's official repositories | Arch's package signatures |
| CyberDeck's desktop (`cyberdeck-desktop`): the bar, dock, island, lock screen, CyberDeck Settings, themes, the Hyprland base config, tools | the `[cyberdeck]` repository: the [Package repository release](https://github.com/w1zr/CyberDeck-OS/releases/tag/repo) on GitHub | CyberDeck's signing key |
| The installer and boot menu themes (`calamares`, `grub-theme-*`) | the `[cyberdeck]` repository | CyberDeck's signing key |

`/etc/pacman.conf` on an installed CyberDeck has:

```ini
[cyberdeck]
SigLevel = Required DatabaseRequired
Server = https://github.com/w1zr/CyberDeck-OS/releases/download/repo
```

`SigLevel = Required` means pacman refuses CyberDeck's package list and packages unless they're
signed with CyberDeck's key, which the installer trusted for you (its public half is in
[arch/keys/](../arch/keys/) and at `/usr/share/cyberdeck/keys/`). Check it yourself with
`pacman-key --list-keys "CyberDeck OS packages"`.

## Your own changes are kept
Updates replace CyberDeck's files, never yours:
- Your settings (`~/.config/cyberdeck/settings.json`), theme, wallpaper and setup file stay.
- Your Hyprland changes go in `~/.config/hypr/user.lua`, which is loaded last.
- `~/.config/hypr/hyprland.lua` just loads CyberDeck's base config from
  `/usr/share/cyberdeck/hypr/cyberdeck.lua` (updated by CyberDeck).
- Want to change the bar or lock screen's code? Copy `/etc/xdg/quickshell/cyberdeck` (or
  `cyberdeck-lock`) to `~/.config/quickshell/`: your copy wins. It then doesn't get CyberDeck's
  updates until you delete it.

## Something went wrong?
- *"signature from ... is unknown trust"* / *"invalid or corrupted package"*: update the keyring
  (`sudo pacman -Sy archlinux-keyring`) and try again. For CyberDeck's own packages, check the key
  is trusted: `sudo pacman-key --lsign-key "CyberDeck OS packages"`.
- *"failed to retrieve some files"*: no internet, or GitHub or a mirror is down; try again later.
  Nothing was half-installed.
- After an update the desktop looks wrong: sign out and back in. Still wrong? Open an
  [issue](https://github.com/w1zr/CyberDeck-OS/issues) with the output of
  `pacman -Q cyberdeck-desktop` and what you see.
- Need to go back one version of CyberDeck's desktop? pacman keeps the previous package:
  `sudo pacman -U /var/cache/pacman/pkg/cyberdeck-desktop-<older-version>-any.pkg.tar.zst`.

## Installed CyberDeck with `install.sh` (dotfiles) instead of the ISO?
Then Arch updates as usual (`sudo pacman -Syu`), and CyberDeck's own files update with
`git pull && ./install.sh` in your copy of this repository.
