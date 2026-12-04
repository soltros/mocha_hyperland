# Managed interactive Zsh configuration for Arch Linux. Personal additions stay in ~/.zshrc.
[[ -o interactive ]] || return

typeset -U path
path=("$HOME/.local/bin" "$HOME/.cargo/bin" $path)
export EDITOR=nano VISUAL=nano
HISTFILE="${ZDOTDIR:-$HOME}/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt append_history inc_append_history hist_ignore_dups hist_ignore_space
setopt auto_cd interactive_comments
bindkey -e
bindkey '^[[A' up-line-or-search
bindkey '^[[B' down-line-or-search

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""
plugins=(git sudo)
zstyle ':omz:update' mode disabled
if [[ -r "$ZSH/oh-my-zsh.sh" ]]; then
    source "$ZSH/oh-my-zsh.sh"
else
    autoload -Uz compinit && compinit
    autoload -Uz colors && colors
    print -u2 'Soltros: Oh My Zsh is missing; run sudo bash run.sh --shell-only from your installer checkout.'
fi

(( $+commands[bat] )) && alias cat='bat --paging=never'
(( $+commands[fd] )) && alias find=fd
(( $+commands[rg] )) && alias grep=rg
(( $+commands[duf] )) && alias df=duf
if (( $+commands[eza] )); then
    alias ls='eza --icons=auto'
    alias ll='eza -la --icons=auto --git'
    alias tree='eza --tree --icons=auto'
fi

# Pacman & AUR aliases for Arch Linux package maintenance.
alias pac-update='sudo pacman -Syu'
alias pac-upgrade='sudo pacman -Syu'
alias pac-install='sudo pacman -S --needed'
alias pac-remove='sudo pacman -Rns'
alias pac-search='pacman -Ss'
alias pac-show='pacman -Si'
alias pac-list='pacman -Q'
alias pac-own='pacman -Qo'
alias pac-files='pacman -Ql'
alias pac-orphans='pacman -Qdt'
alias pac-clean='sudo pacman -Sc'
if (( $+commands[yay] )); then
    alias update='yay -Syu && agy update'
    alias upgrade='yay -Syu'
elif (( $+commands[paru] )); then
    alias update='paru -Syu && agy update'
    alias upgrade='paru -Syu'
else
    alias update='sudo pacman -Syu && agy update'
    alias upgrade='sudo pacman -Syu'
fi
alias ugc='sudo pacman -Rns $(pacman -Qdtq) 2>/dev/null || true'

# Reapply this checkout, refresh it, or refresh and reapply it.
urb() { sudo bash "$SOLTROS_INSTALLER_DIR/run.sh" "$@"; }
ufu() { command git -C "$SOLTROS_INSTALLER_DIR" pull --ff-only && sudo pacman -Syu; }
ufu-rebuild() { ufu && urb "$@"; }
alias-help() {
    local name
    printf '%-22s %s\n' 'ALIAS' 'COMMAND'
    for name in ${(ok)aliases}; do
        printf '%-22s %s\n' "$name" "$aliases[$name]"
    done
    printf '\nurb [options]          Reapply the workstation profile\n'
    printf 'ufu                    Update this checkout and pacman sync DB\n'
    printf 'ufu-rebuild [options]  Update and reapply the profile\n'
}
alias aliases=alias-help
alias alises=alias-help

# Autosuggestions and highlighting must load after the framework.
[[ ! -r /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] || source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ ! -r /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] || source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Initialize last so an earlier theme/prompt cannot override Starship.
if (( $+commands[starship] )); then
    eval "$(starship init zsh)"
else
    print -u2 'Soltros: Starship is missing. Install it with sudo pacman -S starship, then exec zsh.'
fi
