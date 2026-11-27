# CyberDeck OS shell (fish). Pick your shell in CyberDeck Settings > Apps > Shell.
# Your own additions go at the bottom (or in ~/.config/fish/conf.d/).
if status is-interactive
    set -g fish_greeting                    # no "Welcome to fish" line

    if command -q eza
        alias ls 'eza --icons=auto --group-directories-first'
        alias ll 'eza -l --icons=auto --group-directories-first --git'
        alias la 'eza -la --icons=auto --group-directories-first'
        alias tree 'eza --tree --icons=auto'
    end
    alias update 'sudo pacman -Syu'
    alias cmatrix 'cmatrix -C blue'          # in the theme colour (the terminal's blue is the accent)

    # System info when a terminal window opens (CyberDeck Settings > Look)
    test -x /usr/local/lib/cyberdeck/terminal-hello; and /usr/local/lib/cyberdeck/terminal-hello
    set -gx CYBERDECK_FETCHED 1

    command -q starship; and starship init fish | source
end

# --- your own settings below ---
