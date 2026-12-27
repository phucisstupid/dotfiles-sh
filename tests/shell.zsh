# Run via test.sh with an isolated home and stub Yazi and LazyGit commands.
set -eu
[[ -o autocd && $(bindkey -lL main) == 'bindkey -A viins main' ]]
(( $+functions[compdef] && $+_comps[cd] ))
[[ $aliases[s] == sesh && $aliases[...] == 'cd ../..' ]]
[[ $STARSHIP_CONFIG == "$XDG_CONFIG_HOME/starship.toml" ]]
[[ $RIPGREP_CONFIG_PATH == "$XDG_CONFIG_HOME/ripgrep/ripgreprc" ]]
[[ $FZF_DEFAULT_OPTS_FILE == "$XDG_CONFIG_HOME/fzf/catppuccin.rc" ]]
[[ $LG_CONFIG_FILE == "$XDG_CONFIG_HOME/lazygit/config.yml,$XDG_CONFIG_HOME/lazygit/catppuccin.yml" ]]
[[ $ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE == 'fg=#6c7086' ]]
[[ $FZF_CTRL_T_COMMAND == "$FZF_DEFAULT_COMMAND" ]]
[[ $HISTFILE == "$XDG_STATE_HOME/zsh/history" ]]
[[ $TERMINAL == ghostty && $BROWSER == helium ]]

start=$PWD
y 'a b'
[[ $PWD == "$TEST_DIR" ]]
lg "$start"
[[ $PWD == "$start" ]]
if lg --fail; then
    exit 1
else
    [[ $? == 17 && $PWD == "$start" ]]
fi
(( ! ${+LAZYGIT_NEW_DIR_FILE} ))
