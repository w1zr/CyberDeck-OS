# CyberDeck OS shell (bash). Your own additions go at the bottom.
[[ $- != *i* ]] && return          # only for interactive shells

# Colours and friendly listings (eza, if installed, adds icons)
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
alias update='sudo pacman -Syu'          # update everything

HISTSIZE=10000
HISTFILESIZE=20000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend checkwinsize autocd 2>/dev/null
[ -r /usr/share/bash-completion/bash_completion ] && . /usr/share/bash-completion/bash_completion

# System info when a terminal window opens (once per window; not over SSH or in tmux).
# Turn it off in CyberDeck Settings > Look > "System info in new terminals".
case "${TERM:-}" in
    foot|foot-extra|xterm-kitty) _cd_window=1 ;;
    *) _cd_window= ;;
esac
if [ -n "$_cd_window" ] && [ -z "${CYBERDECK_FETCHED:-}" ] && [ -z "${CYBERDECK_NO_FETCH:-}" ] \
   && [ -z "${SSH_TTY:-}" ] && [ -z "${TMUX:-}" ] \
   && [ ! -e "${XDG_CONFIG_HOME:-$HOME/.config}/cyberdeck/no-terminal-fetch" ] \
   && command -v fastfetch >/dev/null 2>&1; then
    fastfetch --config "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/terminal.jsonc" 2>/dev/null
fi
export CYBERDECK_FETCHED=1         # shells started inside this window skip it
unset _cd_window

# Prompt: starship (theme colours), or a clean fallback
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
else
    PS1='\[\e[36m\]\w\[\e[0m\] \[\e[36m\]❯\[\e[0m\] '
fi

# --- your own settings below ---
