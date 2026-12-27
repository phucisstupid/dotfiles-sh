#!/bin/sh
# Install missing plugins or update the ones managed by this checkout.
set -eu
tmux_dir=$HOME/.tmux/plugins
yazi_dir=${YAZI_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/yazi}
zsh_dir=${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins
yazi_plugins='git mount chmod toggle-pane smart-enter lazygit'
mode=$*
group=all
failed=0

case "$mode" in
"" | --backup)
	update=false
	for tool in git ya bat; do
		command -v "$tool" >/dev/null || { echo "Install $tool first." >&2; exit 1; }
	done
	;;
--update | --update-zsh | --update-tmux | --update-yazi)
	update=true
	[ "$mode" = --update ] || group=${mode#--update-}
	export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false
	unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
	;;
*)
	echo 'Usage: ./plugins.sh [--backup | --update | --update-zsh | --update-tmux | --update-yazi]' >&2
	exit 2
	;;
esac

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

# A failed update should not prevent other plugins from updating.
git_plugin() {
	if $update; then
		fast_forward "$1" "$2" || failed=1
	elif [ ! -d "$2" ]; then
		git clone --depth 1 "https://github.com/$1.git" "$2"
	fi
}

yazi_package() {
	if $update; then
		[ -d "$2" ] && [ ! -L "$2" ] && [ ! -L "${2%/*}" ] || return 0
		ya pkg upgrade "$1" || failed=1
	elif [ ! -d "$2" ]; then
		ya pkg add "$1"
	fi
}

# Only move links belonging to the plugins managed below.
backup_yazi_links() {
	backup_dir=
	for name in $yazi_plugins; do
		path=$yazi_dir/plugins/$name.yazi
		[ -L "$path" ] || continue
		if [ "$mode" != --backup ]; then
			echo "Found linked plugin $path. Use --backup to migrate it." >&2
			exit 1
		fi
		if [ -z "$backup_dir" ]; then
			backup_dir=$(mktemp -d "$yazi_dir/plugins-backup.XXXXXXXX")
			echo "Saving old plugin links under $backup_dir"
		fi
		mv "$path" "$backup_dir/"
	done
}

if [ "$group" = all ] || [ "$group" = tmux ]; then
	git_plugin catppuccin/tmux "$tmux_dir/catppuccin"
	git_plugin christoomey/vim-tmux-navigator "$tmux_dir/vim-tmux-navigator"
	git_plugin tmux-plugins/tmux-resurrect "$tmux_dir/tmux-resurrect"
	git_plugin tmux-plugins/tmux-continuum "$tmux_dir/tmux-continuum"
fi
if [ "$group" = all ] || [ "$group" = zsh ]; then
	git_plugin Aloxaf/fzf-tab "$zsh_dir/fzf-tab"
	git_plugin zsh-users/zsh-autosuggestions "$zsh_dir/zsh-autosuggestions"
	git_plugin zsh-users/zsh-syntax-highlighting "$zsh_dir/zsh-syntax-highlighting"
	git_plugin catppuccin/zsh-syntax-highlighting "$zsh_dir/catppuccin"
fi

[ "$group" = all ] || [ "$group" = yazi ] || exit "$failed"
if $update; then
	[ -f "$yazi_dir/package.toml" ] && [ ! -L "$yazi_dir" ] && [ ! -L "$yazi_dir/package.toml" ] || exit "$failed"
	command -v ya >/dev/null || { echo 'Install ya to update Yazi packages.' >&2; exit 1; }
else
	backup_yazi_links
fi

for name in $yazi_plugins; do
	id=yazi-rs/plugins:$name
	[ "$name" != lazygit ] || id=Lil-Dank/lazygit
	yazi_package "$id" "$yazi_dir/plugins/$name.yazi"
done
flavor=$(sh "$(dirname "$0")/themes.sh" --current)
yazi_package "yazi-rs/flavors:catppuccin-$flavor" "$yazi_dir/flavors/catppuccin-$flavor.yazi"

if ! $update; then bat cache --build; fi
exit "$failed"
