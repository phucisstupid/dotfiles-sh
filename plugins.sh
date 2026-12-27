#!/bin/sh
# Install missing plugins or refresh only managed Zsh checkouts.
set -eu
config=${XDG_CONFIG_HOME:-$HOME/.config}
zsh_dir=${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins

clone_plugin() {
	if [ ! -d "$2" ]; then
		git clone --depth 1 "https://github.com/$1.git" "$2"
	fi
}

update_plugin() (
	[ -d "$2/.git" ] && [ ! -L "$2" ] || exit 0
	cd "$2" || exit 1
	# Only follow the original default branch of a clean, managed clone.
	branch=$(git branch --show-current) || exit 1
	if [ -z "$branch" ] || [ "$(git config --get remote.origin.url)" != "https://github.com/$1.git" ] ||
		[ "$(git symbolic-ref -q --short refs/remotes/origin/HEAD)" != "origin/$branch" ]; then
		printf 'Skipping custom checkout %s\n' "$1"
		exit 0
	fi
	changes=$(git status --porcelain) || exit 1
	if [ -n "$changes" ]; then
		printf 'Skipping local changes in %s\n' "$1"
		exit 0
	fi
	printf 'Checking %s\n' "$1"
	git -c credential.helper= -c http.lowSpeedLimit=1 -c http.lowSpeedTime=20 \
		pull --ff-only --no-rebase --no-autostash origin "$branch"
)

zsh_plugins() {
	result=0
	"$1" Aloxaf/fzf-tab "$zsh_dir/fzf-tab" || result=1
	"$1" zsh-users/zsh-autosuggestions "$zsh_dir/zsh-autosuggestions" || result=1
	"$1" zsh-users/zsh-syntax-highlighting "$zsh_dir/zsh-syntax-highlighting" || result=1
	"$1" catppuccin/zsh-syntax-highlighting "$zsh_dir/catppuccin" || result=1
	return "$result"
}

case "$*" in
"" | --backup) ;;
--update-zsh)
	export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false
	unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
	zsh_plugins update_plugin
	exit 0
	;;
*)
	echo 'Usage: ./plugins.sh [--backup | --update-zsh]' >&2
	exit 2
	;;
esac

for tool in git ya bat; do
	command -v "$tool" >/dev/null || {
		printf 'Install %s first.\n' "$tool" >&2
		exit 1
	}
done

tmux_dir=$HOME/.tmux/plugins
clone_plugin catppuccin/tmux "$tmux_dir/catppuccin"
clone_plugin christoomey/vim-tmux-navigator "$tmux_dir/vim-tmux-navigator"
clone_plugin tmux-plugins/tmux-resurrect "$tmux_dir/tmux-resurrect"
clone_plugin tmux-plugins/tmux-continuum "$tmux_dir/tmux-continuum"

zsh_plugins clone_plugin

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

# A flavor may have been selected before the first installation.
root=$(CDPATH='' cd -- "$(dirname "$0")" && pwd -P)
flavor=$(sh "$root/themes.sh" --current)
if [ "$flavor" != mocha ]; then
	sh "$root/lib/yazi-flavor.sh" "$flavor"
fi
