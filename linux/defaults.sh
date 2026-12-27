#!/bin/sh
# Run inside the graphical session after installing Helium and the cursor theme.
set -eu
[ "$(uname -s)" = Linux ] || exit 1
for mime in text/html x-scheme-handler/http x-scheme-handler/https x-scheme-handler/about x-scheme-handler/unknown; do
	xdg-mime default "${HELIUM_DESKTOP:-helium.desktop}" "$mime"
done
gsettings set org.gnome.desktop.interface color-scheme prefer-dark
gsettings set org.gnome.desktop.interface cursor-theme catppuccin-mocha-mauve-cursors
gsettings set org.gnome.desktop.interface cursor-size 24
gsettings set org.gnome.desktop.interface icon-theme 'Catppuccin Mocha Mauve'
