#!/bin/sh
# Install missing plugins or update the ones managed by this checkout.
set -eu
tmux_dir=$HOME/.tmux/plugins
yazi_dir=${YAZI_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/yazi}
zsh_dir=${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins

clone_plugin() {
	if [ ! -d "$2" ]; then
		git clone --depth 1 "https://github.com/$1.git" "$2"
	fi
}

fast_forward() (
	[ -d "$2/.git" ] && [ ! -L "$2" ] && [ ! -L "${2%/*}" ] || exit 0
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

# Continue with the other packages if one fails. A failed run is retried tomorrow.
update_plugin() {
	fast_forward "$1" "$2" || failed=1
}

zsh_plugins() {
	"$1" Aloxaf/fzf-tab "$zsh_dir/fzf-tab"
	"$1" zsh-users/zsh-autosuggestions "$zsh_dir/zsh-autosuggestions"
	"$1" zsh-users/zsh-syntax-highlighting "$zsh_dir/zsh-syntax-highlighting"
	"$1" catppuccin/zsh-syntax-highlighting "$zsh_dir/catppuccin"
}

tmux_plugins() {
	"$1" catppuccin/tmux "$tmux_dir/catppuccin"
	"$1" christoomey/vim-tmux-navigator "$tmux_dir/vim-tmux-navigator"
	"$1" tmux-plugins/tmux-resurrect "$tmux_dir/tmux-resurrect"
	"$1" tmux-plugins/tmux-continuum "$tmux_dir/tmux-continuum"
}

yazi_packages() {
	for name in git mount chmod toggle-pane smart-enter; do
		"$1" "yazi-rs/plugins:$name" "$yazi_dir/plugins/$name.yazi"
	done
	"$1" Lil-Dank/lazygit "$yazi_dir/plugins/lazygit.yazi"
	"$1" yazi-rs/flavors:catppuccin-mocha "$yazi_dir/flavors/catppuccin-mocha.yazi"
}

add_package() {
	if [ ! -d "$2" ]; then
		ya pkg add "$1"
	fi
}

update_package() {
	# Ask ya to check one package at a time so local edits only block that package.
	if [ -d "$2" ] && [ ! -L "$2" ] && [ ! -L "${2%/*}" ]; then
		ya pkg upgrade "$1" || failed=1
	fi
}

update_yazi() {
	[ -f "$yazi_dir/package.toml" ] || return 0
	[ ! -L "$yazi_dir" ] && [ ! -L "$yazi_dir/package.toml" ] || return 0
	if command -v ya >/dev/null; then
		yazi_packages update_package
	else
		echo 'Install ya to update Yazi packages.' >&2
		failed=1
	fi
}

case "$*" in
"" | --backup) ;;
--update | --update-zsh | --update-tmux | --update-yazi)
	export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false
	unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
	failed=0
	case "$1" in --update | --update-zsh) zsh_plugins update_plugin ;; esac
	case "$1" in --update | --update-tmux) tmux_plugins update_plugin ;; esac
	case "$1" in --update | --update-yazi) update_yazi ;; esac
	exit "$failed"
	;;
*)
	echo 'Usage: ./plugins.sh [--backup | --update | --update-zsh | --update-tmux | --update-yazi]' >&2
	exit 2
	;;
esac

for tool in git ya bat; do
	command -v "$tool" >/dev/null || {
		printf 'Install %s first.\n' "$tool" >&2
		exit 1
	}
done

tmux_plugins clone_plugin
zsh_plugins clone_plugin

# Linked plugin directories can still point at the previous installation.
# Move just those links aside when migrating, leaving local checkouts alone.
plugins=$yazi_dir/plugins
backup_dir=
for name in git mount chmod toggle-pane smart-enter lazygit; do
	path=$plugins/$name.yazi
	if [ -L "$path" ]; then
		if [ "${1:-}" != --backup ]; then
			printf 'Found linked plugin %s. Use --backup to migrate it.\n' "$path" >&2
			exit 1
		fi
		if [ -z "$backup_dir" ]; then
			backup_dir=$(mktemp -d "$yazi_dir/plugins-backup.XXXXXXXX")
			printf 'Saving old plugin links under %s\n' "$backup_dir"
		fi
		mv "$path" "$backup_dir/"
	fi
done

yazi_packages add_package
bat cache --build

# A flavor may have been selected before the first installation.
root=$(CDPATH='' cd -- "$(dirname "$0")" && pwd -P)
flavor=$(sh "$root/themes.sh" --current)
if [ "$flavor" != mocha ]; then
	sh "$root/lib/yazi-flavor.sh" "$flavor"
fi
