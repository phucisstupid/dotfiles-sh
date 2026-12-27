#!/bin/sh
# Shared by the installer and the interactive switcher.
valid_accent() {
	case "$1" in ''|*[!a-z]*) return 1 ;; esac
	grep -Fxq "$1" "$root/lib/accents"
}

read_theme() {
	root=$1
	cache=$root/.themes
	# Existing flavor-only caches use Mauve.
	previous=mocha
	if [ -L "$cache/current" ]; then
		previous=$(readlink "$cache/current")
	fi
	current=${previous%%-*}
	current_accent=mauve
	case "$previous" in *-*) current_accent=${previous#*-} ;; esac
	case "$current" in
	latte|frappe|macchiato|mocha) ;;
	*) echo 'Unexpected .themes/current target.' >&2; exit 1 ;;
	esac
	valid_accent "$current_accent" || { echo 'Invalid cached accent.' >&2; exit 1; }
}

check_theme_dir() {
	[ ! -L "$1" ] && { [ ! -e "$1" ] || [ -d "$1" ]; } || exit 1
	case "$2" in
	*/*) check_theme_dir "$1/${2%%/*}" "${2#*/}" ;;
	esac
}

download() {
	curl -q -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 10 --max-time 60 \
		--parallel --parallel-max 5 --fail-early "$@"
}

# Always include the Starship palette, even when only a template is missing.
plan_assets() {
	printf '%s\n%s' "$palette_source" "$pending" | awk -v flavor="$flavor" -v accent="$accent" -v downloads="$work/downloads" '
		NR == FNR { hash[$2] = $1; next }
		{
			gsub(/@flavor@/, flavor)
			gsub(/@Flavor@/, toupper(substr(flavor, 1, 1)) substr(flavor, 2))
			gsub(/@accent@/, accent)
		}
		$1 != "-" {
			if (!($1 in hash)) { print "Missing checksum for " $1 > "/dev/stderr"; exit 1 }
			$1 = hash[$1]
			if (!seen[$1]++) print $1, $2 > downloads
		}
		NF > 2 { print }
	' "$root/lib/themes.sha256" - >"$work/plan"
}

fetch_assets() {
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
}

render_themes() {
	read -r palette_hash _url <"$work/downloads"
	palette=$work/$palette_hash
	color=$(awk -v accent="$accent" '$1 == accent { print substr($3, 2, 7) }' "$palette")
	printf '%s\n' "$color" | grep -Eq '^#[a-fA-F0-9]{6}$' || exit 1

	while read -r hash url file; do
		asset=$work/$hash
		[ "$url" != palette ] || asset=$palette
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
}

generate() {
	work=$(mktemp -d "$root/.themes.XXXXXXXX")
	trap 'rm -rf "$work"' EXIT
	plan_assets
	if grep -q ' config/starship.toml$' "$work/plan"; then
		mkdir -p "$work/config"
		sh "$root/lib/starship.sh" "$work/config/starship.toml" "$flavor" "$accent"
	fi
	fetch_assets
	render_themes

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

# Keep temporary files, traps and renderer variables local to this operation.
apply_theme() (
	target_platform=$1
	flavor=$2
	accent=$3
	preview=$4
	# Keep existing flavor-only caches as the default Mauve variant.
	selection=$flavor
	[ "$accent" = mauve ] || selection=$flavor-$accent
	dir=$cache/$selection
	if [ -L "$cache" ] || [ -L "$cache/assets" ] || [ -L "$dir" ] || { [ -e "$cache/current" ] && [ ! -L "$cache/current" ]; }; then
		echo 'Expected a local .themes folder and a managed current link.' >&2
		exit 1
	fi

	pending=
	while read -r key url file; do
		case "$file" in config/*|"$target_platform"/*) ;; *) continue ;; esac
		if [ "$file" = config/starship.toml ]; then palette_source="$key $url"; fi
		check_theme_dir "$dir" "$file"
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
	if $preview; then exit 0; fi
	if [ -n "$pending" ]; then generate; fi

	# Fetch Yazi's matching preview styles before activating a new selection.
	config=${XDG_CONFIG_HOME:-$HOME/.config}
	if [ "$current" != "$flavor" ] && command -v ya >/dev/null &&
		[ "$(readlink "$config/yazi/theme.toml" 2>/dev/null || :)" = "$cache/current/config/yazi/theme.toml" ]; then
		yazi_dir=${YAZI_CONFIG_HOME:-$config/yazi}
		if [ ! -d "$yazi_dir/flavors/catppuccin-$flavor.yazi" ]; then
			ya pkg add "yazi-rs/flavors:catppuccin-$flavor"
		fi
	fi

	if [ "$(readlink "$cache/current" 2>/dev/null || :)" != "$selection" ]; then
		ln -sfn "$selection" "$cache/current"
	fi
)
