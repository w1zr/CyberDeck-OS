# CyberDeck OS

A dark, very customisable desktop built on **Arch Linux** and **Hyprland**, with its own
bar, dock and widgets (made with Quickshell) and one Settings app for all of it.

Two ways to get it:

- **The CyberDeck OS ISO**: a live USB with a graphical installer. The easy way to get Arch +
  Hyprland with everything set up. See [docs/INSTALL.md](docs/INSTALL.md).
- **The dotfiles** on an Arch Linux system you already have:

  ```sh
  git clone <this repository> cyberdeck && cd cyberdeck
  ./install.sh --dry-run    # see what it will do
  ./install.sh              # install (your configs are backed up first)
  ./install.sh --restore    # undo
  ```

  It installs the packages in [dotfiles/packages.txt](dotfiles/packages.txt) (Arch's official
  repositories only), backs up your configs to `~/.local/share/cyberdeck/backups/`, copies the
  CyberDeck configs and puts the CyberDeck tools in `/usr/local`. Log out and pick Hyprland.

## What you get

- **Bar, dock and widgets**: a floating island bar (logo, music, workspaces, date and time, status,
  weather) in five styles, a dock whose icons grow under the pointer (original or tinted icons),
  a Today card, and desktop widgets: big clock, weather, usage, music, calendar, to-do.
- **Motion**: Smooth, Snappy, Bouncy or Calm animations with adjustable length, for windows,
  workspaces, menus and the shell.
- **Themes**: Dusk, Cyber, Ember, Forest, Mono, Ocean, Rose, Sand, Violet, or colours taken from
  your wallpaper; still and live wallpapers.
- **Your terminal and shell**: Kitty (foot in virtual machines) or Alacritty; Bash by default,
  or Zsh or Fish, from Settings > Apps.
- **CyberDeck Settings** (Super+I) for all of it; Super+/ lists every shortcut.

## Building the ISO

See [docs/BUILD.md](docs/BUILD.md).
