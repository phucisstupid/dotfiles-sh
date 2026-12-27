#!/bin/sh
# The installer pipes in only the missing rows from themes.lock.
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd -P)
work=$(mktemp -d "$root/.themes.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

# Use the same upstream palette for all templates, even if Starship was edited.
awk 'NR == FNR {
	if ($3 == "config/starship.toml") { hash = $1; url = $2 }
	next
}
$2 == "palette" { $1 = hash; $2 = url }
{ print }' "$root/lib/themes.lock" - >"$work/plan"

if grep -q ' config/starship.toml$' "$work/plan"; then
	mkdir -p "$work/config"
	sh "$root/lib/starship.sh" "$work/config/starship.toml"
fi

# Download each asset once. Verify every file before using or extracting it.
awk '!seen[$1]++ { print $1, $2 }' "$work/plan" >"$work/downloads"
set --
while read -r hash url; do
	set -- "$@" -o "$work/$hash" "$url"
done <"$work/downloads"
if ! curl -q -fsSL --proto '=https' --proto-redir '=https' --retry 2 --max-time 120 \
	--parallel --parallel-max 5 --fail-early "$@"; then
	echo 'Could not download themes from GitHub. Check your connection and rerun install.sh.' >&2
	exit 1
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

while read -r hash _url file; do
	asset=$work/$hash
	target=$work/$file
	mkdir -p "${target%/*}"
	case "$file" in
	config/starship.toml)
		printf '\n' >>"$target"
		cat "$asset" >>"$target"
		;;
	config/zsh/autosuggestion-color)
		awk -F'"' '/^overlay0 = / {print $2}' "$asset" >"$target"
		;;
	config/git/catppuccin.gitconfig)
		sed -n '/^\[delta "catppuccin-mocha"\]/,$p' "$asset" >"$target"
		;;
	config/yazi/theme.toml)
		# Keep preview highlighting and file icons from the installed Yazi flavor.
		{
			printf '[flavor]\ndark = "catppuccin-mocha"\nlight = "catppuccin-mocha"\n\n'
			sed '/^syntect_theme = /d; /^files = /,$d' "$asset"
		} >"$target"
		;;
	linux/data/icons/*-cursors)
		unzip -q "$asset" -d "${target%/*}"
		test -s "$target/index.theme"
		;;
	linux/data/icons/*)
		sh "$root/lib/papirus.sh" "$asset" "$target"
		;;
	*)
		template="$root/linux/templates/${file#linux/config/}"
		if [ -f "$template" ]; then
			awk 'NR == FNR {
				if ($2 == "=") colors["@" $1 "@"] = substr($3, 3, 6)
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

# Keep previous files and home links intact if any dependency failed.
while read -r _hash _url file; do
	mkdir -p "$root/${file%/*}"
	mv -n "$work/$file" "$root/$file"
done <"$work/plan"
