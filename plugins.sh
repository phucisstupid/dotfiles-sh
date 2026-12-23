#!/bin/sh
# Fetch missing plugins into the user's home. Never update existing checkouts.
set -eu
config=${XDG_CONFIG_HOME:-$HOME/.config}
case "$*" in
"" | --backup) ;;
*)
	echo 'Usage: ./plugins.sh [--backup]' >&2
	exit 2
	;;
esac
for tool in git ya bat; do
	command -v "$tool" >/dev/null || {
		printf 'Install %s first.\n' "$tool" >&2
		exit 1
	}
done

clone_plugin() {
	if [ ! -d "$2" ]; then
		git clone --depth 1 "https://github.com/$1.git" "$2"
	fi
}

tmux_dir=$HOME/.tmux/plugins
clone_plugin catppuccin/tmux "$tmux_dir/catppuccin"
clone_plugin christoomey/vim-tmux-navigator "$tmux_dir/vim-tmux-navigator"
clone_plugin tmux-plugins/tmux-resurrect "$tmux_dir/tmux-resurrect"
clone_plugin tmux-plugins/tmux-continuum "$tmux_dir/tmux-continuum"

zsh_dir=${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins
clone_plugin Aloxaf/fzf-tab "$zsh_dir/fzf-tab"
clone_plugin zsh-users/zsh-autosuggestions "$zsh_dir/zsh-autosuggestions"
clone_plugin zsh-users/zsh-syntax-highlighting "$zsh_dir/zsh-syntax-highlighting"
clone_plugin catppuccin/zsh-syntax-highlighting "$zsh_dir/catppuccin"

# Linked plugin directories can still point at the previous installation.
# Move just those links aside when migrating, leaving local checkouts alone.
plugins=$config/yazi/plugins
backup_dir=
for name in git mount chmod toggle-pane smart-enter lazygit; do
	path=$plugins/$name.yazi
	if [ -L "$path" ]; then
		if [ "${1:-}" != --backup ]; then
			printf 'Found linked plugin %s. Use --backup to migrate it.\n' "$path" >&2
			exit 1
		fi
		if [ -z "$backup_dir" ]; then
			backup_dir=$(mktemp -d "$config/yazi/plugins-backup.XXXXXXXX")
			printf 'Saving old plugin links under %s\n' "$backup_dir"
		fi
		mv "$path" "$backup_dir/"
	fi
done

for name in git mount chmod toggle-pane smart-enter; do
	if [ ! -d "$plugins/$name.yazi" ]; then
		ya pkg add "yazi-rs/plugins:$name"
	fi
done
if [ ! -d "$plugins/lazygit.yazi" ]; then
	ya pkg add Lil-Dank/lazygit
fi
if [ ! -d "$config/yazi/flavors/catppuccin-mocha.yazi" ]; then
	ya pkg add yazi-rs/flavors:catppuccin-mocha
fi

bat cache --build
