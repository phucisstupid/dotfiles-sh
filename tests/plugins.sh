#!/bin/sh
# Exercise the real updater with local Git remotes and no network access.
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work/test home" XDG_DATA_HOME="$work/data dir" XDG_STATE_HOME="$work/state dir"
export GIT_CONFIG_GLOBAL="$work/gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file
unset XDG_CONFIG_HOME XDG_CACHE_HOME ZDOTDIR
mkdir -p "$HOME"
# Only the shell links are needed here. Keep the plugin checks offline.
mkdir -p "$HOME/.local/bin"
ln -s "$(pwd -P)/zsh/.zshenv" "$HOME/.zshenv"
ln -s "$(pwd -P)/zsh/.zshrc" "$HOME/.zshrc"

upstream=$work/upstream
plugins=$XDG_DATA_HOME/zsh/plugins
state=$XDG_STATE_HOME/zsh
git init -qb main "$upstream"
git -C "$upstream" config user.name Test
git -C "$upstream" config user.email test@example.org
revision() {
	printf '%s\n' "$1" >"$upstream/version"
	git -C "$upstream" add version
	git -C "$upstream" commit -qm "$1"
}
clone() {
	url="https://github.com/$1.git"
	git config --global --add "url.file://$upstream.insteadOf" "$url"
	git clone -q --depth 1 "$url" "$plugins/$2"
}

revision first
clone Aloxaf/fzf-tab fzf-tab
clone zsh-users/zsh-autosuggestions zsh-autosuggestions
clone zsh-users/zsh-syntax-highlighting zsh-syntax-highlighting
clone catppuccin/zsh-syntax-highlighting catppuccin
printf 'local\n' >"$plugins/zsh-autosuggestions/version"
git -C "$plugins/zsh-syntax-highlighting" switch -qc custom
git -C "$plugins/catppuccin" remote set-url origin "file://$upstream"
revision second

# Loading the installed config should start one background update.
start_zsh() {
	env -i HOME="$HOME" PATH=/usr/bin:/bin TERM=dumb XDG_DATA_HOME="$XDG_DATA_HOME" \
		XDG_STATE_HOME="$XDG_STATE_HOME" GIT_CONFIG_GLOBAL="$GIT_CONFIG_GLOBAL" \
		GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file "$@" "$(command -v zsh)" -dic true
}
start_zsh DOTFILES_ZSH_AUTO_UPDATE=0
[ ! -e "$state/plugins.log" ]
start_zsh
for _ in 1 2 3 4 5 6 7 8 9 10; do
	[ ! -e "$state/plugins.updated" ] || break
	sleep 1
done
[ -e "$state/plugins.updated" ] || { cat "$state/plugins.log" >&2; exit 1; }
[ "$(cat "$plugins/fzf-tab/version")" = second ]
[ "$(cat "$plugins/zsh-autosuggestions/version")" = local ]
[ "$(cat "$plugins/zsh-syntax-highlighting/version")" = first ]
[ "$(cat "$plugins/catppuccin/version")" = first ]

# A new shell respects the cooldown. An explicit update bypasses it.
revision third
rm "$state/plugins.log"
start_zsh
[ ! -e "$state/plugins.log" ]
./plugins.sh --update-zsh >"$work/output" 2>&1
[ "$(cat "$plugins/fzf-tab/version")" = third ]

mv "$upstream" "$work/offline"
if ./plugins.sh --update-zsh >"$work/output" 2>&1; then
	echo 'Unexpected success with an unavailable remote' >&2
	exit 1
fi
[ "$(cat "$plugins/fzf-tab/version")" = third ]
