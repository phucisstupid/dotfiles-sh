setopt AUTO_CD HIST_IGNORE_DUPS SHARE_HISTORY
bindkey -v

mkdir -p "$XDG_STATE_HOME/zsh" "$XDG_CACHE_HOME/zsh"
HISTFILE="$XDG_STATE_HOME/zsh/history"
HISTSIZE=10000
SAVEHIST=10000

if [[ -d /opt/homebrew/share/zsh/site-functions ]]; then
    fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
fi
autoload -Uz compinit
compinit -i -d "$XDG_CACHE_HOME/zsh/zcompdump-$ZSH_VERSION"

alias ...='cd ../..'
alias ....='cd ../../..'
alias s='sesh'
if (( $+commands[eza] )); then
    alias eza='eza --icons auto --color auto --git --group-directories-first --hyperlink'
    alias ls='eza' la='eza -a' ll='eza -l' lla='eza -la' lt='eza --tree'
fi
(( $+commands[fd] )) && alias fd='fd --hidden'

# Both programs can hand a directory back to the calling shell.
_run_and_cd() {
    local app=$1 tmp cwd
    shift
    tmp=$(mktemp) || return
    {
        case $app in
            yazi) command yazi "$@" --cwd-file="$tmp" || return ;;
            lazygit) LAZYGIT_NEW_DIR_FILE="$tmp" command lazygit "$@" || return ;;
        esac
        [[ -s $tmp ]] || return 0
        cwd=$(<"$tmp")
        if [[ -d $cwd && $cwd != $PWD ]]; then
            builtin cd -- "$cwd"
        fi
    } always {
        rm -f -- "$tmp"
    }
}
y() { _run_and_cd yazi "$@" }
lg() { _run_and_cd lazygit "$@" }

[[ -t 0 ]] && (( $+commands[fzf] )) && eval "$(fzf --zsh)"
(( $+commands[zoxide] )) && eval "$(zoxide init zsh --cmd=cd)"
if (( $+commands[starship] )) && [[ $TERM != (dumb|linux) ]]; then
    eval "$(starship init zsh)"
    # Collapse the previous prompt once the command is accepted.
    _transient_prompt() {
        [[ $CONTEXT == start ]] || return 0
        local PROMPT='%B%F{green}❯%f%b ' RPROMPT=''
        zle reset-prompt
    }
    autoload -Uz add-zle-hook-widget
    add-zle-hook-widget line-finish _transient_prompt
fi
(( $+commands[pay-respects] )) && eval "$(pay-respects zsh --alias)"
(( $+commands[mise] )) && eval "$(mise activate zsh)"
(( $+commands[carapace] )) && eval "$(carapace _carapace zsh)"
(( $+commands[direnv] )) && eval "$(direnv hook zsh)"
(( $+_comps[yazi] )) && compdef y=yazi
(( $+_comps[lazygit] )) && compdef lg=lazygit

# Load fzf-tab before plugins that wrap ZLE widgets. Highlighting runs last.
_zsh_plugins="$XDG_DATA_HOME/zsh/plugins"
if [[ -t 0 && -r $_zsh_plugins/fzf-tab/fzf-tab.plugin.zsh ]] && (( $+commands[fzf] )); then
    source "$_zsh_plugins/fzf-tab/fzf-tab.plugin.zsh"
fi
if [[ -r $XDG_CONFIG_HOME/zsh/autosuggestion-color ]]; then
    ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=$(<"$XDG_CONFIG_HOME/zsh/autosuggestion-color")"
fi
_flavor=mocha
if [[ -r $XDG_CONFIG_HOME/catppuccin/flavor ]]; then
    _flavor=$(<"$XDG_CONFIG_HOME/catppuccin/flavor")
    [[ $_flavor == (latte|frappe|macchiato|mocha) ]] || _flavor=mocha
fi
for _plugin in \
    zsh-autosuggestions/zsh-autosuggestions.zsh \
    "catppuccin/themes/catppuccin_${_flavor}-zsh-syntax-highlighting.zsh" \
    zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
do
    [[ ! -r $_zsh_plugins/$_plugin ]] || source "$_zsh_plugins/$_plugin"
done
unset _flavor

# Check weekly after loading the plugins. A failed attempt backs off for a day.
() {
    [[ ${DOTFILES_ZSH_AUTO_UPDATE:-1} == 1 ]] || return 0
    local yazi_dir=${YAZI_CONFIG_HOME:-$XDG_CONFIG_HOME/yazi}
    [[ -d $_zsh_plugins || -d $HOME/.tmux/plugins || -f $yazi_dir/package.toml ]] || return 0
    local state=$XDG_STATE_HOME/zsh
    local -a recent=("$state/plugins.updated"(Nm-7) "$state/plugins.log"(Nmh-24))
    (( $#recent )) && return 0

    # Resolve the installed ~/.zshrc symlink back to this checkout.
    local script=${${(%):-%x}:A:h:h}/plugins.sh
    [[ -x $script ]] || return 0
    setopt localoptions nobgnice
    (
        zmodload zsh/system || exit 1
        : >> "$state/plugins.lock"
        zsystem flock -t 0 -f fd "$state/plugins.lock" || exit 0
        "$script" --update > "$state/plugins.log" 2>&1 && touch "$state/plugins.updated"
    ) </dev/null >/dev/null 2>&1 &!
}
unset _plugin _zsh_plugins
