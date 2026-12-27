#!/bin/sh
# Select a Catppuccin flavor for the apps linked to this checkout.
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")" && pwd -P)
cd "$root"

usage() {
	echo 'Usage: ./themes.sh [--dry-run] [--platform macos|linux] [latte|frappe|macchiato|mocha]'
	echo '       ./themes.sh --current | --list'
}

current=mocha
if [ -L .themes/current ]; then
	current=$(readlink .themes/current)
fi
case "$current" in
latte|frappe|macchiato|mocha) ;;
*) echo 'Unexpected .themes/current target.' >&2; exit 1 ;;
esac

dry=false
platform=
flavor=
while [ "$#" -gt 0 ]; do
	case "$1" in
	-h|--help) usage; exit 0 ;;
	--list) printf '%s\n' latte frappe macchiato mocha; exit 0 ;;
	--current) echo "$current"; exit 0 ;;
	--dry-run) dry=true ;;
	--platform)
		shift
		case "${1:-}" in
		macos|linux) platform=$1 ;;
		*) usage >&2; exit 2 ;;
		esac
		;;
	latte|frappe|macchiato|mocha)
		[ -z "$flavor" ] || { usage >&2; exit 2; }
		flavor=$1
		;;
	*) usage >&2; exit 2 ;;
	esac
	shift
done

if [ -z "$flavor" ]; then
	printf 'Current flavor: %s\n' "$current"
	if [ ! -t 0 ]; then
		usage
		exit 0
	fi
	echo '1) Latte    2) Frappé    3) Macchiato    4) Mocha'
	printf 'Select a number or press Enter to cancel > '
	IFS= read -r choice || exit 0
	case "$choice" in
	1|latte) flavor=latte ;;
	2|frappe) flavor=frappe ;;
	3|macchiato) flavor=macchiato ;;
	4|mocha) flavor=mocha ;;
	'') exit 0 ;;
	*) echo 'Choose a number from 1 to 4.' >&2; exit 2 ;;
	esac
fi
if [ -z "$platform" ]; then
	case $(uname -s) in
	Darwin) platform=macos ;;
	Linux) platform=linux ;;
	*) echo 'Unsupported OS' >&2; exit 1 ;;
	esac
fi

printf 'Catppuccin %s -> %s (%s)\n' "$current" "$flavor" "$platform"
if $dry; then
	sh lib/themes.sh "$platform" "$flavor" --dry-run
	exit 0
fi

sh lib/themes.sh "$platform" "$flavor" --switch

config=${XDG_CONFIG_HOME:-$HOME/.config}
if [ "$(readlink "$config/catppuccin/flavor" 2>/dev/null || :)" != "$root/.themes/current/config/catppuccin/flavor" ]; then
	echo 'Run ./install.sh and ./plugins.sh to link this checkout and install plugins.'
	exit 0
fi
if [ "$current" != "$flavor" ] && command -v bat >/dev/null; then
	if ! bat cache --build; then
		ln -sfn "$current" .themes/current
		echo "Could not refresh bat. Restored $current." >&2
		exit 1
	fi
fi
echo 'Restart your apps and open a new shell. In tmux, press Ctrl+b then r.'
