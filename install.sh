#!/usr/bin/env bash
# CyberDeck OS dotfiles: the CyberDeck desktop on an Arch Linux system you already have.
# Hyprland, CyberDeck OS desktop (bar, dock, widgets), themes, wallpapers, CyberDeck Settings, the
# terminal and shell setup - the same files the CyberDeck OS ISO installs.
#
#   ./install.sh                 install (shows the plan and asks first)
#   ./install.sh --dry-run       show what would happen; change nothing
#   ./install.sh --yes           don't ask
#   ./install.sh --no-packages   skip pacman (install dotfiles/packages.txt yourself)
#   ./install.sh --live          also render the animated wallpapers (needs ffmpeg; slow)
#   ./install.sh --restore       put back your configs from before the last install and remove
#                                CyberDeck's system files
#
# Your current configs are copied to ~/.local/share/cyberdeck/backups/<date>/ first. Packages come
# only from Arch's official repositories. Nothing touches your disks, boot loader or login screen.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SKEL=$HERE/arch/skel
ROOTFS=$HERE/arch/airootfs
BACKUPS=${XDG_DATA_HOME:-$HOME/.local/share}/cyberdeck/backups
SYSLIST=/usr/local/share/cyberdeck/installed-files     # system files this script added

DRY=0 YES=0 PKGS=1 LIVE=0 RESTORE=0
for a in "$@"; do
    case "$a" in
        --dry-run) DRY=1 ;;
        --yes|-y) YES=1 ;;
        --no-packages) PKGS=0 ;;
        --live) LIVE=1 ;;
        --restore) RESTORE=1 ;;
        -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $a (try --help)" >&2; exit 2 ;;
    esac
done

say() { printf '\033[1;33m::\033[0m %s\n' "$*"; }
run() { if [ $DRY = 1 ]; then printf '   would run: %s\n' "$*"; else "$@"; fi; }
ask() {
    [ $YES = 1 ] || [ $DRY = 1 ] && return 0
    read -r -p "$1 [y/N] " r
    case "$r" in y|Y|yes|Yes) return 0 ;; *) echo "Stopped; nothing more was changed."; exit 1 ;; esac
}

[ "$(id -u)" != 0 ] || { echo "Run this as your normal user (it uses sudo when needed)." >&2; exit 1; }
[ -f /etc/arch-release ] && command -v pacman >/dev/null || {
    echo "This installer is for Arch Linux. (Or install the CyberDeck OS ISO.)" >&2; exit 1; }
if grep -qx 'ID=cyberdeck' /etc/os-release 2>/dev/null; then
    echo "This is already CyberDeck OS: change things in CyberDeck Settings (Super+I)." >&2; exit 1
fi

# ------------------------------------------------------------------------------ restore
if [ $RESTORE = 1 ]; then
    last=$(ls -1d "$BACKUPS"/*/ 2>/dev/null | sort | tail -1)
    [ -n "$last" ] || { echo "No backup found in $BACKUPS." >&2; exit 1; }
    say "Restoring your configs from $last"
    ask "Replace the CyberDeck configs with that backup?"
    while IFS=$'\t' read -r state rel; do
        [ -n "$rel" ] || continue
        run rm -rf "$HOME/$rel"
        if [ "$state" = had ]; then
            run mkdir -p "$(dirname "$HOME/$rel")"
            run cp -a "$last/files/$rel" "$HOME/$rel"
        fi
    done < "$last/manifest"
    if [ -f "$SYSLIST" ]; then
        say "Removing CyberDeck's system files"
        while read -r f; do [ -n "$f" ] && run sudo rm -rf "$f"; done < "$SYSLIST"
        run sudo rm -f "$SYSLIST"
    fi
    say "Done. Packages stay installed; remove any you don't want with: sudo pacman -Rns <name>"
    exit 0
fi

# ------------------------------------------------------------------------------ plan
mapfile -t pkgs < <(grep -v '^\s*#' "$HERE/dotfiles/packages.txt" | awk 'NF {print $1}')
missing=()
for p in "${pkgs[@]}"; do pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p"); done

# home configs: everything in the ISO's /etc/skel except the Xfce "Lite" session
homefiles=()
for f in "$SKEL"/.bashrc "$SKEL"/.zshrc "$SKEL"/.config/*; do
    rel=${f#"$SKEL"/}
    case "$rel" in .config/xfce4) continue ;; esac
    homefiles+=("$rel")
done
# an older CyberDeck put the bar and lock screen in ~/.config/quickshell; they now live in
# /etc/xdg/quickshell (updated with CyberDeck), and a copy in your home would hide the new one,
# so it is backed up and removed (--restore brings it back)
retired=()
for rel in .config/quickshell/cyberdeck .config/quickshell/cyberdeck-lock; do
    [ -e "$HOME/$rel" ] && retired+=("$rel")
done

cat <<EOF

CyberDeck OS dotfiles
  packages to install : ${#missing[@]} (of ${#pkgs[@]})$( [ $PKGS = 0 ] && echo " - skipped (--no-packages)")
  your configs        : backed up, then replaced: ${homefiles[*]}
  system files        : CyberDeck tools in /usr/local, themes and wallpapers in /usr/share
  afterwards          : log out and pick "Hyprland" on your login screen

EOF
ask "Go ahead?"

# ------------------------------------------------------------------------------ packages
if [ $PKGS = 1 ] && [ ${#missing[@]} -gt 0 ]; then
    say "Installing packages from Arch's official repositories"
    run sudo pacman -S --needed "${missing[@]}"
fi

# ------------------------------------------------------------------------------ backup + configs
stamp=$(date +%Y%m%d-%H%M%S)
bk="$BACKUPS/$stamp"
say "Backing up your configs to $bk"
run mkdir -p "$bk/files"
manifest=""
for rel in "${homefiles[@]}" "${retired[@]}"; do
    if [ -e "$HOME/$rel" ]; then
        run mkdir -p "$bk/files/$(dirname "$rel")"
        run cp -a "$HOME/$rel" "$bk/files/$rel"
        manifest+="had	$rel"$'\n'
    else
        manifest+="new	$rel"$'\n'
    fi
done
[ $DRY = 1 ] || printf '%s' "$manifest" > "$bk/manifest"

say "Installing the CyberDeck configs"
for rel in "${homefiles[@]}"; do
    run rm -rf "$HOME/$rel"
    run mkdir -p "$(dirname "$HOME/$rel")"
    run cp -a "$SKEL/$rel" "$HOME/$rel"
done
for rel in "${retired[@]}"; do run rm -rf "$HOME/$rel"; done

# ------------------------------------------------------------------------------ system files
say "Installing CyberDeck tools, themes and wallpapers (sudo)"
added=()
put() {      # put SRC DEST MODE
    run sudo install -D -m "$3" "$1" "$2"
    added+=("$2")
}
for f in "$ROOTFS"/usr/local/bin/*; do
    case "$(basename "$f")" in cyberdeck-install|cyberdeck-xfce-wallpaper) continue ;; esac   # ISO only
    put "$f" "/usr/local/bin/$(basename "$f")" 755
done
for f in "$ROOTFS"/usr/local/lib/cyberdeck/*; do
    [ "$(basename "$f")" = postinstall ] && continue                                         # ISO only
    put "$f" "/usr/local/lib/cyberdeck/$(basename "$f")" 755
done
for f in "$ROOTFS"/usr/share/cyberdeck/* "$HERE"/arch/themes/*.theme; do
    case "$f" in *.theme) dest=/usr/share/cyberdeck/themes/$(basename "$f") ;;
                 *) dest=/usr/share/cyberdeck/$(basename "$f") ;; esac
    put "$f" "$dest" 644
done
for f in "$ROOTFS"/usr/share/applications/*.desktop; do
    [ "$(basename "$f")" = cyberdeck-install.desktop ] && continue
    put "$f" "/usr/share/applications/$(basename "$f")" 644
done
for f in "$ROOTFS"/usr/share/polkit-1/actions/*.policy; do
    put "$f" "/usr/share/polkit-1/actions/$(basename "$f")" 644
done
put "$ROOTFS/etc/pam.d/cyberdeck-lock" /etc/pam.d/cyberdeck-lock 644         # lock screen password check
# the bar, dock, island and lock screen (Quickshell), and the Hyprland base config that
# ~/.config/hypr/hyprland.lua loads
for d in cyberdeck cyberdeck-lock; do
    for f in "$HERE"/arch/shell/$d/*; do put "$f" "/etc/xdg/quickshell/$d/$(basename "$f")" 644; done
done
put "$HERE/arch/shell/hypr/cyberdeck.lua" /usr/share/cyberdeck/hypr/cyberdeck.lua 644
put "$HERE/branding/wallpapers/render.py" /usr/share/cyberdeck/render-wallpaper.py 644
put "$HERE/branding/logo.svg" /usr/share/icons/hicolor/scalable/apps/cyberdeck-logo.svg 644
put "$HERE/branding/logo-mark.svg" /usr/share/icons/hicolor/scalable/apps/cyberdeck-mark.svg 644
put "$HERE/branding/logo-mark-dark.svg" /usr/share/icons/hicolor/scalable/apps/cyberdeck-mark-dark.svg 644

say "Drawing the CyberDeck wallpapers$( [ $LIVE = 1 ] && echo ' (and the animated ones; this takes a while)')"
walls=/usr/share/backgrounds/cyberdeck
tmp=$(mktemp -d)
if ! python3 -c "import cairo" 2>/dev/null; then
    echo "   (skipped: python-cairo is not installed; run ./install.sh again after installing it)"
else
    if [ $LIVE = 1 ]; then run python3 "$HERE/branding/wallpapers/render.py" "$tmp" --live
    else run python3 "$HERE/branding/wallpapers/render.py" "$tmp"; fi
    run sudo mkdir -p "$walls"
    if [ $DRY = 0 ]; then
        for f in "$tmp"/*; do put "$f" "$walls/$(basename "$f")" 644; done
    fi
    added+=("$walls")
fi
rm -rf "$tmp"

if [ $DRY = 0 ]; then
    list=$(mktemp)
    { [ -f "$SYSLIST" ] && cat "$SYSLIST"; printf '%s\n' "${added[@]}"; } | sort -u > "$list"
    sudo install -D -m 644 "$list" "$SYSLIST"
    rm -f "$list"
    sudo gtk-update-icon-cache -q /usr/share/icons/hicolor 2>/dev/null || true
    xdg-user-dirs-update 2>/dev/null || true
fi

cat <<EOF

Done. Log out and choose "Hyprland" on your login screen.
  Super+I  CyberDeck Settings (layout, theme, motion, bar, dock, terminal and shell, apps)
  Super+/  every shortcut
  Undo     ./install.sh --restore   (your old configs are in $bk)
EOF
