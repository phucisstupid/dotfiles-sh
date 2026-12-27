#!/bin/sh
# Use the Catppuccin folders and inherit the rest of the system Papirus icons.
set -eu
mkdir -p "$2"
tar -tzf "$1" | grep -E '/src/[0-9]+x[0-9]+/places/.*-cat-mocha-mauve.*\.svg$' >"$2/files"
tar -xzf "$1" -C "$2" --strip-components=2 -T "$2/files"
rm "$2/files"

for icon in "$2"/*/places/*-cat-mocha-mauve*.svg; do
	mv "$icon" "${icon%-cat-mocha-mauve*}${icon##*-cat-mocha-mauve}"
done

{
	echo '[Icon Theme]'
	echo 'Name=Catppuccin Mocha Mauve'
	echo 'Comment=Catppuccin folders for Papirus Dark'
	echo 'Inherits=Papirus-Dark'
	echo 'Directories=22x22/places,24x24/places,32x32/places,48x48/places,64x64/places'
	for size in 22 24 32 48 64; do
		printf '\n[%sx%s/places]\nSize=%s\nContext=Places\nType=Fixed\n' "$size" "$size" "$size"
	done
} >"$2/index.theme"
