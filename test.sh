#!/bin/sh
set -eu

cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME TMUX TMUX_PANE
export HOME="$work/test home"
mkdir "$HOME"

for script in ./*.sh lib/*.sh macos/*.sh linux/*.sh bin/* macos/bin/* linux/bin/*; do
	sh -n "$script"
done

expect_failure() {
	if "$@" >"$work/output" 2>&1; then
		printf 'Unexpected success: %s\n' "$*" >&2
		exit 1
	fi
}

expect_failure ./install.sh --platform unknown
expect_failure ./uninstall.sh --backup
expect_failure ./install.sh --restore missing
expect_failure ./uninstall.sh --restore missing
./install.sh --platform macos --dry-run >"$work/plan"
[ ! -e "$HOME/.config" ]
./install.sh --platform macos >"$work/links"
cmp "$work/plan" "$work/links"
[ -x "$HOME/.local/bin/open-new-window" ]
if [ "$(uname -s)" = Darwin ] && command -v xcrun >/dev/null; then
	"$HOME/.local/bin/open-new-window" --warm-up
fi
[ ! -e "$HOME/.config/sketchybar" ]
[ ! -e "$HOME/.zshrc" ]
[ -f "$HOME/.config/aerospace/aerospace.toml" ]
[ ! -d "$HOME/.config/hypr" ]
[ "$(find "$HOME/Library" -name '*.json' | wc -l)" -eq 4 ]
[ -z "$(./install.sh --platform macos)" ]
[ -n "$(./uninstall.sh --platform macos --dry-run)" ]
[ -f "$HOME/.config/ghostty/config" ]
./uninstall.sh --platform macos >/dev/null
[ ! -L "$HOME/.config/ghostty/config" ]

export XDG_CONFIG_HOME="$work/config dir" XDG_STATE_HOME="$work/state dir"
mkdir -p "$XDG_CONFIG_HOME/git" "$XDG_CONFIG_HOME/fish"
echo original >"$XDG_CONFIG_HOME/git/config"
ln -s /missing/target "$XDG_CONFIG_HOME/fish/config.fish"
expect_failure ./install.sh --platform linux
[ ! -e "$XDG_CONFIG_HOME/bat" ]
./install.sh --platform linux --backup --dry-run >"$work/plan"
[ ! -e "$XDG_STATE_HOME" ]
[ "$(cat "$XDG_CONFIG_HOME/git/config")" = original ]
./install.sh --platform linux --backup >/dev/null
set -- "$XDG_STATE_HOME/dotfiles-sh"/backup.*
[ "$#" -eq 1 ]
[ "$(cat "$1/config/git/config")" = original ]
[ "$(readlink "$1/config/fish/config.fish")" = /missing/target ]
[ -f "$XDG_CONFIG_HOME/hypr/hyprland.lua" ]
[ -x "$HOME/.local/bin/automount-media" ]
[ -f "$XDG_CONFIG_HOME/systemd/user/dotfiles-sh-hyprland.target" ]
[ ! -e "$XDG_CONFIG_HOME/aerospace" ]
[ "$(find "$XDG_CONFIG_HOME/net.imput.helium" -name '*.json' | wc -l)" -eq 4 ]
[ -z "$(./install.sh --platform linux --backup)" ]
[ "$(git config -f "$XDG_CONFIG_HOME/git/config" pager.diff)" = delta ]

if command -v fish >/dev/null; then
	for script in config/fish/config.fish config/fish/functions/*.fish; do
		fish -n "$script"
	done
fi
if command -v lua >/dev/null; then
	lua tests/hyprland.lua
fi
if command -v tmux >/dev/null; then
	# Use a private server with no user config. -n parses without running plugins.
	if tmux -S "$work/tmux" -f /dev/null new-session -d 'sleep 20'; then
		tmux -S "$work/tmux" source-file -n "$XDG_CONFIG_HOME/tmux/tmux.conf"
		tmux -S "$work/tmux" kill-server
	else
		echo 'Skipped tmux config check (could not start private server)' >&2
	fi
fi

# A failed or previewed restore must leave the installation unchanged.
expect_failure ./uninstall.sh --platform macos --restore "$1"
./uninstall.sh --platform linux --dry-run --restore "$1" >"$work/plan"
grep -q '^Restore ' "$work/plan"
[ -L "$XDG_CONFIG_HOME/git/config" ]
[ -L "$1/config/fish/config.fish" ]
./uninstall.sh --platform linux --restore "$1" >/dev/null
[ "$(cat "$XDG_CONFIG_HOME/git/config")" = original ]
[ "$(readlink "$XDG_CONFIG_HOME/fish/config.fish")" = /missing/target ]
[ ! -L "$HOME/.local/bin/sesh" ]
[ -z "$(./uninstall.sh --platform linux)" ]

# Unlink must leave a replacement file and an unrelated symlink alone.
./install.sh --platform linux --backup >/dev/null
set -- "$XDG_STATE_HOME/dotfiles-sh"/backup.*/config/git/config
second_backup=${1%/config/git/config}
rm "$XDG_CONFIG_HOME/git/config" "$XDG_CONFIG_HOME/fish/config.fish"
echo mine >"$XDG_CONFIG_HOME/git/config"
ln -s elsewhere "$XDG_CONFIG_HOME/fish/config.fish"
./uninstall.sh --platform linux --restore "$second_backup" >/dev/null 2>"$work/warnings"
grep -q 'Keeping ' "$work/warnings"
[ "$(cat "$second_backup/config/git/config")" = original ]
[ -L "$second_backup/config/fish/config.fish" ]
[ "$(cat "$XDG_CONFIG_HOME/git/config")" = mine ]
[ "$(readlink "$XDG_CONFIG_HOME/fish/config.fish")" = elsewhere ]
[ ! -L "$HOME/.local/bin/sesh" ]

mkdir -p "$XDG_CONFIG_HOME/hypr/hyprland.lua"
expect_failure ./install.sh --platform linux --backup
[ -d "$XDG_CONFIG_HOME/hypr/hyprland.lua" ]
[ ! -L "$XDG_CONFIG_HOME/bat/config" ]
echo 'Dotfile checks passed.'
