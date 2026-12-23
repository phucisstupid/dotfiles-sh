if test -x /opt/homebrew/bin/brew
    fish_add_path --global --path /opt/homebrew/bin /opt/homebrew/sbin
end
fish_add_path --global --path "$HOME/.local/bin"

set -q XDG_CONFIG_HOME; or set -gx XDG_CONFIG_HOME "$HOME/.config"
set -q XDG_DATA_HOME; or set -gx XDG_DATA_HOME "$HOME/.local/share"
set -q XDG_CACHE_HOME; or set -gx XDG_CACHE_HOME "$HOME/.cache"
set -q XDG_STATE_HOME; or set -gx XDG_STATE_HOME "$HOME/.local/state"
set -gx XDG_BIN_HOME "$HOME/.local/bin"
set -gx EDITOR nvim
set -gx VISUAL $EDITOR
set -gx TERMINAL ghostty
set -gx BROWSER helium
set -gx MANROFFOPT -c
set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"
set -gx RIPGREP_CONFIG_PATH "$XDG_CONFIG_HOME/ripgrep/ripgreprc"
set -gx GLAMOUR_STYLE "$XDG_CONFIG_HOME/glamour/mocha.json"
set -gx LG_CONFIG_FILE "$XDG_CONFIG_HOME/lazygit/config.yml"

set -gx FZF_DEFAULT_OPTS_FILE "$XDG_CONFIG_HOME/fzf/mocha.rc"
set -gx FZF_DEFAULT_OPTS '--height 40% --layout=reverse --border=rounded --info=inline-right'
set -gx FZF_DEFAULT_COMMAND 'fd --type f --strip-cwd-prefix --hidden --follow --exclude .git'
set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND
set -gx FZF_CTRL_T_OPTS "--preview 'bat --color=always --style=numbers --line-range=:500 {}'"
set -gx FZF_ALT_C_COMMAND 'fd --type d --strip-cwd-prefix --hidden --follow --exclude .git'
set -gx FZF_ALT_C_OPTS "--preview 'eza --tree --color=always --icons=always --level=2 {} | head -200'"
set -gx FZF_TMUX 1
set -gx FZF_TMUX_OPTS '-p 80%,60%'

status is-interactive; or return

set -g fish_greeting
fish_config theme choose catppuccin-mocha
fish_vi_key_bindings

abbr --add -- ... 'cd ../..'
abbr --add -- .... 'cd ../../..'
abbr --add -- s sesh
if type -q eza
    alias eza 'eza --icons auto --color auto --git --group-directories-first --hyperlink'
    abbr --add -- ls eza
    abbr --add -- la 'eza -a'
    abbr --add -- ll 'eza -l'
    abbr --add -- lla 'eza -la'
    abbr --add -- lt 'eza --tree'
end
type -q fd; and alias fd 'fd --hidden'

type -q fzf; and fzf --fish | source
type -q zoxide; and zoxide init fish --cmd=cd | source
if type -q starship; and not contains -- "$TERM" dumb linux
    starship init fish | source
    enable_transience
end
type -q pay-respects; and pay-respects fish --alias | source
type -q mise; and mise activate fish | source
type -q carapace; and carapace _carapace fish | source
if type -q direnv; and not functions -q __direnv_export_eval
    direnv hook fish | source
end
