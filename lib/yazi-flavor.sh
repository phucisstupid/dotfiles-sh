#!/bin/sh
set -eu
dir=${YAZI_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/yazi}
if [ ! -d "$dir/flavors/catppuccin-$1.yazi" ]; then
	ya pkg add "yazi-rs/flavors:catppuccin-$1"
fi
