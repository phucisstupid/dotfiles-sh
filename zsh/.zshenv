# Environment for interactive shells and scripts.
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
export XDG_BIN_HOME="$HOME/.local/bin"

typeset -U path PATH
if [[ -x /opt/homebrew/bin/brew ]]; then
    path=(/opt/homebrew/bin /opt/homebrew/sbin $path)
fi
path=("$XDG_BIN_HOME" $path)

export EDITOR=nvim
export VISUAL=$EDITOR
export TERMINAL=ghostty
export BROWSER=helium
export MANROFFOPT=-c
export MANPAGER="sh -c 'col -bx | bat -l man -p'"
export STARSHIP_CONFIG="${STARSHIP_CONFIG:-$XDG_CONFIG_HOME/starship.toml}"
export RIPGREP_CONFIG_PATH="$XDG_CONFIG_HOME/ripgrep/ripgreprc"
export GLAMOUR_STYLE="$XDG_CONFIG_HOME/glamour/catppuccin.json"
export LG_CONFIG_FILE="$XDG_CONFIG_HOME/lazygit/config.yml,$XDG_CONFIG_HOME/lazygit/catppuccin.yml"

export FZF_DEFAULT_OPTS_FILE="$XDG_CONFIG_HOME/fzf/catppuccin.rc"
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border=rounded --info=inline-right'
export FZF_DEFAULT_COMMAND='fd --type f --strip-cwd-prefix --hidden --follow --exclude .git'
export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:500 {}'"
export FZF_ALT_C_COMMAND='fd --type d --strip-cwd-prefix --hidden --follow --exclude .git'
export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always --icons=always --level=2 {} | head -200'"
export FZF_TMUX=1
export FZF_TMUX_OPTS='-p 80%,60%'
