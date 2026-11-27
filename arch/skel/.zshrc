# CyberDeck OS shell (zsh). Pick your shell in CyberDeck Settings > Apps > Shell.
# Your own additions go at the bottom.
[[ -o interactive ]] || return

HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=20000
setopt hist_ignore_all_dups share_history autocd interactive_comments
bindkey -e                                  # Emacs-style keys (Ctrl+A, Ctrl+E, ...)
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select          # Tab shows a menu you can move through
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

if command -v eza >/dev/null 2>&1; then
    alias ls='eza --icons=auto --group-directories-first'
    alias ll='eza -l --icons=auto --group-directories-first --git'
    alias la='eza -la --icons=auto --group-directories-first'
    alias tree='eza --tree --icons=auto'
else
    alias ls='ls --color=auto --group-directories-first'
    alias ll='ls -lh'
    alias la='ls -lha'
fi
alias grep='grep --color=auto'
alias ip='ip -color=auto'
alias update='sudo pacman -Syu'
alias cmatrix='cmatrix -C blue'          # in the theme colour (the terminal's blue is the accent)

# grey suggestions from history (Right arrow accepts) and coloured commands
for f in /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh          /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
    [ -r "$f" ] && . "$f"
done

# System info when a terminal window opens (CyberDeck Settings > Look)
[ -x /usr/local/lib/cyberdeck/terminal-hello ] && /usr/local/lib/cyberdeck/terminal-hello
export CYBERDECK_FETCHED=1

if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
else
    PROMPT='%F{yellow}%~%f %F{yellow}❯%f '
fi

# --- your own settings below ---
