#!/bin/sh
# Pick a Catppuccin flavor, an accent, or both.
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")" && pwd -P)
cd "$root"

usage() {
	echo 'Usage: ./themes.sh [FLAVOR] [--accent [COLOR]] [--dry-run] [--platform macos|linux]'
	echo '       ./themes.sh --current | --current-accent | --list | --list-accents'
	echo 'Omit either setting to keep it. Use --accent alone for the color picker.'
}

valid_accent() {
	case "$1" in ''|*[!a-z]*) return 1 ;; esac
	grep -Fxq "$1" lib/accents
}

# Existing flavor-only caches use Mauve.
selection=mocha
if [ -L .themes/current ]; then
	selection=$(readlink .themes/current)
fi
current=${selection%%-*}
current_accent=mauve
case "$selection" in *-*) current_accent=${selection#*-} ;; esac
case "$current" in
latte|frappe|macchiato|mocha) ;;
*) echo 'Unexpected .themes/current target.' >&2; exit 1 ;;
esac
valid_accent "$current_accent" || { echo 'Invalid cached accent.' >&2; exit 1; }

dry=false
platform=
flavor=
accent=
pick_accent=false
while [ "$#" -gt 0 ]; do
	case "$1" in
	-h|--help) usage; exit 0 ;;
	--list) printf '%s\n' latte frappe macchiato mocha; exit 0 ;;
	--list-accents) cat lib/accents; exit 0 ;;
	--current) echo "$current"; exit 0 ;;
	--current-accent) echo "$current_accent"; exit 0 ;;
	--dry-run) dry=true ;;
	--platform)
		shift
		case "${1:-}" in
		macos|linux) platform=$1 ;;
		*) usage >&2; exit 2 ;;
		esac
		;;
	--accent)
		if $pick_accent || [ -n "$accent" ]; then usage >&2; exit 2; fi
		if [ "$#" -eq 1 ] || [ "${2#--}" != "$2" ]; then
			pick_accent=true
		else
			shift
			valid_accent "$1" || { echo 'Unknown accent. Run ./themes.sh --list-accents.' >&2; exit 2; }
			accent=$1
		fi
		;;
	latte|frappe|macchiato|mocha)
		[ -z "$flavor" ] || { usage >&2; exit 2; }
		flavor=$1
		;;
	*) usage >&2; exit 2 ;;
	esac
	shift
done

if [ -z "$flavor$accent" ] && ! $pick_accent; then
	printf 'Current flavor and accent: %s / %s\n' "$current" "$current_accent"
	if [ ! -t 0 ]; then
		usage
		exit 0
	fi
	echo '1) Latte    2) Frappé    3) Macchiato    4) Mocha    a) Change accent'
	printf 'Select a flavor or a for accent. Enter cancels > '
	IFS= read -r choice || exit 0
	case "$choice" in
	1|latte) flavor=latte ;;
	2|frappe) flavor=frappe ;;
	3|macchiato) flavor=macchiato ;;
	4|mocha) flavor=mocha ;;
	a|accent) pick_accent=true ;;
	'') exit 0 ;;
	*) echo 'Choose 1 to 4 or a.' >&2; exit 2 ;;
	esac
fi
flavor=${flavor:-$current}
if $pick_accent; then
	printf 'Accent for %s (currently %s)\n' "$flavor" "$current_accent"
	# Draw swatches from the cached palette only. Opening the picker stays offline.
	palette=/dev/null
	if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
		if [ "$flavor" = "$current" ] && [ -r .themes/current/config/starship.toml ]; then
			palette=.themes/current/config/starship.toml
		elif [ -r ".themes/$flavor/config/starship.toml" ]; then
			palette=.themes/$flavor/config/starship.toml
		fi
	fi
	awk '
		function byte(hex, pos,    digits) {
			digits = "0123456789abcdef"
			return (index(digits, substr(hex, pos, 1)) - 1) * 16 + index(digits, substr(hex, pos + 1, 1)) - 1
		}
		FILENAME == ARGV[1] {
			if ($2 == "=" && $3 ~ /^"#[0-9a-fA-F]+"$/ && length($3) == 9)
				color[$1] = tolower(substr($3, 3, 6))
			next
		}
		{
			printf "%2d) ", FNR
			if ($1 in color) {
				hex = color[$1]
				printf "\033[38;2;%d;%d;%dm●\033[0m ", byte(hex, 1), byte(hex, 3), byte(hex, 5)
			}
			printf "%-12s%s", $1, FNR % 3 ? "" : "\n"
		}
		END { print "" }
	' "$palette" lib/accents
	printf 'Select a number or color name. Enter cancels > '
	IFS= read -r choice || exit 0
	case "$choice" in
	'') exit 0 ;;
	*[!0-9]*) accent=$choice ;;
	*) accent=$(awk -v n="$choice" 'NR == n {print}' lib/accents) ;;
	esac
	valid_accent "$accent" || { echo 'Choose an accent from the list.' >&2; exit 2; }
fi
accent=${accent:-$current_accent}

if [ -z "$platform" ]; then
	case $(uname -s) in
	Darwin) platform=macos ;;
	Linux) platform=linux ;;
	*) echo 'Unsupported OS' >&2; exit 1 ;;
	esac
fi
printf 'Catppuccin %s / %s -> %s / %s (%s)\n' "$current" "$current_accent" "$flavor" "$accent" "$platform"
if $dry; then
	sh lib/themes.sh "$platform" "$flavor" "$accent" --dry-run
	exit 0
fi
mode=--switch
if [ "$flavor" = "$current" ]; then mode=--accent; fi
sh lib/themes.sh "$platform" "$flavor" "$accent" "$mode"

config=${XDG_CONFIG_HOME:-$HOME/.config}
if [ "$(readlink "$config/catppuccin/flavor" 2>/dev/null || :)" != "$root/.themes/current/config/catppuccin/flavor" ]; then
	echo 'Run ./install.sh and ./plugins.sh to link this checkout and install plugins.'
	exit 0
fi
if [ "$current" != "$flavor" ] && command -v bat >/dev/null; then
	if ! bat cache --build; then
		ln -sfn "$selection" .themes/current
		echo "Could not refresh bat. Restored $current / $current_accent." >&2
		exit 1
	fi
fi
echo 'Restart your apps and open a new shell. In tmux, press Ctrl+b then r.'
