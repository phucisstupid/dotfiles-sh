#!/bin/sh
# Build missing assets in a separate directory before selecting a flavor.
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd -P)
platform=$1
flavor=$2
case "$flavor" in
latte) title=Latte ;;
frappe) title=Frappe ;;
macchiato) title=Macchiato ;;
mocha) title=Mocha ;;
*) exit 2 ;;
esac
accent=$3
case "$accent" in ''|*[!a-z]*) exit 2 ;; esac
grep -Fxq "$accent" "$root/lib/accents" || exit 2

# Keep existing flavor-only caches as the default Mauve variant.
selection=$flavor
[ "$accent" = mauve ] || selection=$flavor-$accent
cache=$root/.themes
dir=$cache/$selection
if [ -L "$cache" ] || [ -L "$cache/assets" ] || [ -L "$dir" ] || { [ -e "$cache/current" ] && [ ! -L "$cache/current" ]; }; then
	echo 'Expected a local .themes folder and a managed current link.' >&2
	exit 1
fi

check_parents() {
	[ ! -L "$1" ] && { [ ! -e "$1" ] || [ -d "$1" ]; } || exit 1
	case "$2" in
	*/*) check_parents "$1/${2%%/*}" "${2#*/}" ;;
	esac
}

pending=
while read -r key url file; do
	case "$file" in config/*|"$platform"/*) ;; *) continue ;; esac
	check_parents "$dir" "$file"
	[ ! -L "$dir/$file" ] || { echo "Unexpected symlink: $dir/$file" >&2; exit 1; }
	if [ -e "$dir/$file" ]; then
		case "$file" in
		linux/data/icons/*) test -s "$dir/$file/index.theme" ;;
		*) test -f "$dir/$file" ;;
		esac
		continue
	fi
	printf 'Generate %s (%s / %s)\n' "$file" "$flavor" "$accent"
	pending="$pending$key $url $file
"
done <"$root/lib/themes.lock"
[ "${4:-}" != --dry-run ] || exit 0

download() {
	curl -q -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 10 --max-time 60 \
		--parallel --parallel-max 5 --fail-early "$@"
}

generate() {
	work=$(mktemp -d "$root/.themes.XXXXXXXX")
	trap 'rm -rf "$work"' EXIT

	# Fetch the verified palette once for templates and individual accent settings.
	printf '%s' "$pending" | awk -v flavor="$flavor" -v title="$title" -v accent="$accent" -v palette_file="$work/palette" '
		FILENAME == ARGV[1] { hash[$2] = $1; next }
		{
			gsub(/@flavor@/, flavor)
			gsub(/@Flavor@/, title)
			gsub(/@accent@/, accent)
		}
		FILENAME == ARGV[2] {
			if ($3 == "config/starship.toml") {
				palette = $1
				source = $2
				if (!(palette in hash)) exit 1
				print hash[palette], source >palette_file
			}
			next
		}
		$2 == "palette" { $1 = palette; $2 = source }
		$1 != "-" {
			if (!($1 in hash)) { print "Missing checksum for " $1 > "/dev/stderr"; exit 1 }
			$1 = hash[$1]
		}
		{ print }
	' "$root/lib/themes.sha256" "$root/lib/themes.lock" - >"$work/plan"

	if grep -q ' config/starship.toml$' "$work/plan"; then
		mkdir -p "$work/config"
		sh "$root/lib/starship.sh" "$work/config/starship.toml" "$flavor" "$accent"
	fi

	# Download each asset once. Verify every file before using or extracting it.
	awk '$1 != "-" && !seen[$1]++ { print $1, $2 }' "$work/palette" "$work/plan" >"$work/downloads"
	set --
	while read -r hash url; do
		if [ -f "$cache/assets/$hash" ] && [ ! -L "$cache/assets/$hash" ]; then
			cp "$cache/assets/$hash" "$work/$hash"
		else
			set -- "$@" -o "$work/$hash" "$url"
		fi
	done <"$work/downloads"
	# Retry the batch once. Avoid long server-requested delays on a 503 response.
	if [ "$#" -gt 0 ] && ! download "$@"; then
		sleep 2
		if ! download "$@"; then
			echo 'Could not download themes from GitHub. Check your connection and retry the same command.' >&2
			exit 1
		fi
	fi
	while read -r hash url; do
		if command -v sha256sum >/dev/null; then
			sum=$(sha256sum <"$work/$hash")
		else
			sum=$(shasum -a 256 <"$work/$hash")
		fi
		if [ "${sum%% *}" != "$hash" ]; then
			printf 'Unexpected checksum for %s\n' "$url" >&2
			exit 1
		fi
	done <"$work/downloads"

	read -r palette_hash _url <"$work/palette"
	color=$(awk -v accent="$accent" '$1 == accent { print substr($3, 2, 7) }' "$work/$palette_hash")
	printf '%s\n' "$color" | grep -Eq '^#[a-fA-F0-9]{6}$' || exit 1

	while read -r hash _url file; do
		asset=$work/$hash
		target=$work/$file
		mkdir -p "${target%/*}"
		case "$file" in
		config/catppuccin/flavor)
			printf '%s\n' "$flavor" >"$target"
			;;
		config/catppuccin/accent)
			printf '%s\n' "$accent" >"$target"
			;;
		config/tmux/catppuccin.conf)
			printf 'set -g @catppuccin_flavor "%s"\n' "$flavor" >"$target"
			printf 'set -g @catppuccin_window_current_number_color "%s"\n' "$color" >>"$target"
			;;
		config/starship.toml)
			printf '\n' >>"$target"
			cat "$asset" >>"$target"
			;;
		config/zsh/autosuggestion-color)
			awk -F'"' '/^overlay0 = / {print $2}' "$asset" >"$target"
			;;
		config/git/catppuccin.gitconfig)
			{
				printf '[delta]\n\tfeatures = catppuccin-%s\n\n' "$flavor"
				awk -v section="[delta \"catppuccin-$flavor\"]" '
					/^\[/ { show = ($0 == section) }
					show { sub(/syntax-theme = .*/, "syntax-theme = Catppuccin"); print }
				' "$asset"
			} >"$target"
			;;
		config/yazi/theme.toml)
			# Keep preview highlighting and file icons from the installed Yazi flavor.
			{
				printf '[flavor]\ndark = "catppuccin-%s"\nlight = "catppuccin-%s"\n\n' "$flavor" "$flavor"
				sed '/^syntect_theme = /d; /^files = /,$d' "$asset"
			} >"$target"
			;;
		config/fzf/catppuccin.rc)
			sed -E "s/(info|prompt):#[0-9a-fA-F]{6}/\1:$color/g" "$asset" >"$target"
			;;
		linux/config/hypr/themes/catppuccin.lua)
			awk -v accent="$accent" '/^return M/ {print "M.accent = M." accent} {print}' "$asset" >"$target"
			;;
		linux/data/vicinae/themes/catppuccin.toml)
			sed "s/^accent = .*/accent = \"$color\"/" "$asset" >"$target"
			;;
		linux/data/icons/*-cursors)
			unzip -q "$asset" -d "${target%/*}"
			mv "${target%/*}/catppuccin-$flavor-$accent-cursors" "$target"
			test -s "$target/index.theme"
			;;
		linux/data/icons/*)
			sh "$root/lib/papirus.sh" "$asset" "$target" "$flavor" "$accent"
			;;
		*)
			template="$root/linux/templates/${file#linux/config/}"
			if [ -f "$template" ]; then
				awk -v accent="$accent" 'NR == FNR {
					if ($2 == "=") colors["@" $1 "@"] = substr($3, 3, 6)
					if ($1 == accent) colors["@accent@"] = substr($3, 3, 6)
					next
				}
				{
					for (key in colors) gsub(key, colors[key])
					if (/@[a-z0-9]+@/) exit 1
					print
				}' "$asset" "$template" >"$target"
			else
				cp "$asset" "$target"
			fi
			;;
		esac
		[ -d "$target" ] || [ -s "$target" ] || { echo "Empty theme: $file" >&2; exit 1; }
	done <"$work/plan"

	# Reuse verified assets when only the accent changes.
	mkdir -p "$cache/assets"
	while read -r hash _url; do
		[ -e "$cache/assets/$hash" ] || mv -n "$work/$hash" "$cache/assets/$hash"
	done <"$work/downloads"

	# Keep previous files and home links intact if any dependency failed.
	while read -r _hash _url file; do
		mkdir -p "$dir/${file%/*}"
		mv -n "$work/$file" "$dir/$file"
	done <"$work/plan"
}

if [ -n "$pending" ]; then
	generate
fi
# Fetch Yazi's matching preview styles before activating a new selection.
config=${XDG_CONFIG_HOME:-$HOME/.config}
if [ "${4:-}" = --switch ] && command -v ya >/dev/null &&
	[ "$(readlink "$config/yazi/theme.toml" 2>/dev/null || :)" = "$cache/current/config/yazi/theme.toml" ]; then
	yazi_dir=${YAZI_CONFIG_HOME:-$config/yazi}
	if [ ! -d "$yazi_dir/flavors/catppuccin-$flavor.yazi" ]; then
		ya pkg add "yazi-rs/flavors:catppuccin-$flavor"
	fi
fi

if [ "$(readlink "$cache/current" 2>/dev/null || :)" != "$selection" ]; then
	ln -sfn "$selection" "$cache/current"
fi
