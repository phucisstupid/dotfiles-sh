#!/bin/sh
# Build the four Vicinae extensions from the same upstream revision as lg-gram.
set -eu
[ "$(uname -s)" = Linux ] || exit 1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
rev=c27cc657ec6a16f24c8b202bfbd3d9c600fdf632

git init -q "$work"
git -C "$work" fetch -q --depth 1 https://github.com/vicinaehq/extensions.git "$rev"
for name in hypr-keybinds power-profile vscrot wifi-commander; do
	git -C "$work" checkout -q FETCH_HEAD -- "extensions/$name"
	(
		cd "$work/extensions/$name"
		npm ci
		npm run build
	)
done
