# ================================================
# Interactive Zsh configuration
# ================================================

# Source manjaro-zsh-configuration (if present)
if [[ -e /usr/share/zsh/manjaro-zsh-config ]]; then
  source /usr/share/zsh/manjaro-zsh-config
fi
if [[ -e /usr/share/zsh/manjaro-zsh-prompt ]]; then
  source /usr/share/zsh/manjaro-zsh-prompt
fi

# Prompt, directory jumper, and fuzzy finder
(( $+commands[starship] )) && eval "$(starship init zsh)"
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"
(( $+commands[fzf] )) && source <(fzf --zsh)

# ================================================
# Aliases
# ================================================

alias k="kubectl"
alias task="go-task"
alias cl="clear"
if (( $+commands[pacman] )); then
  alias i="sudo pacman -S"
else
  alias i="sudo apt install"
fi
alias m="make"
alias n="nvim"
alias v="vim"
alias c="clear"
alias q="exit"
alias gptd="cd $1 nvim"
alias l="ls -la"
alias pps="podman ps"
alias lg="lazygit"
alias y="yazi"
alias t="task"
alias uuid="uuidgen"
alias ts="date +%s"
alias gg="git clone"

# ================================================
# Interactive GPG / SSH agent & version managers
# ================================================

if (( $+commands[gpgconf] )); then
  unset SSH_AGENT_PID
  if [ "${gnupg_SSH_AUTH_SOCK_by:-0}" -ne $$ ]; then
    export SSH_AUTH_SOCK="$(gpgconf --list-dirs agent-ssh-socket)"
  fi
  export GPG_TTY="${TTY:-$(tty)}"
  gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
fi

# Gvm
[[ -s "$HOME/.gvm/scripts/gvm" ]] && source "$HOME/.gvm/scripts/gvm"

# Work configs
[[ -f "$HOME/.zshrc_work" ]] && source "$HOME/.zshrc_work"
