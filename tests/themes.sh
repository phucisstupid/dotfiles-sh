#!/bin/sh
# Run from test.sh with an isolated Linux checkout, home and XDG directories.
set -eu
work=$1
mkdir "$work/tools"
cat >"$work/tools/ya" <<'EOF'
#!/bin/sh
set -eu
[ "$3" = yazi-rs/flavors:catppuccin-latte ]
if [ "$1 $2" = 'pkg upgrade' ]; then
	touch "$HOME/updated-latte"
	exit 0
fi
[ "$1 $2" = 'pkg add' ]
[ -z "${FAIL_YAZI:-}" ]
mkdir -p "$XDG_CONFIG_HOME/yazi/flavors/catppuccin-latte.yazi"
EOF
cat >"$work/tools/bat" <<'EOF'
#!/bin/sh
[ "$*" = 'cache --build' ] || exit 1
[ -z "${FAIL_BAT:-}" ] || exit 1
cat "$XDG_CONFIG_HOME/catppuccin/flavor" >>"$HOME/bat.log"
EOF
chmod +x "$work/tools/ya" "$work/tools/bat"
export PATH="$work/tools:$PATH"
online=$PATH
mkdir -p "$XDG_CONFIG_HOME/yazi/flavors/catppuccin-mocha.yazi"
original=$(readlink "$XDG_CONFIG_HOME/starship.toml")
[ "$(./themes.sh --current)" = mocha ]
if PATH="$work/offline:$PATH" ./themes.sh --platform linux frappe >"$work/out" 2>&1; then
	exit 1
fi
grep -q 'Could not download.*retry the same command' "$work/out"
[ "$(wc -l <"$HOME/curl-called")" -eq 2 ]
[ "$(./themes.sh --current)" = mocha ]
[ ! -e .themes/frappe ]
rm "$HOME/curl-called"

# Only activate after the package manager also succeeded.
if FAIL_YAZI=yes ./themes.sh --platform linux latte >"$work/out" 2>&1; then
	exit 1
fi
[ -s .themes/latte/config/starship.toml ]
[ "$(./themes.sh --current)" = mocha ]
[ ! -e "$HOME/bat.log" ]
export PATH="$work/offline:$PATH"
./themes.sh --platform linux latte >/dev/null
[ "$(./themes.sh --current)" = latte ]
[ "$(readlink "$XDG_CONFIG_HOME/starship.toml")" = "$original" ]
[ "$(cat "$XDG_CONFIG_HOME/catppuccin/flavor")" = latte ]
grep -q 'catppuccin_latte' "$XDG_CONFIG_HOME/starship.toml"
grep -q 'catppuccin-latte' "$XDG_CONFIG_HOME/yazi/theme.toml"
grep -q 'catppuccin_flavor "latte"' "$XDG_CONFIG_HOME/tmux/catppuccin.conf"
grep -q 'outer_color = rgb(8839ef)' "$XDG_CONFIG_HOME/hypr/hyprlock.conf"
[ "$(git config --includes -f "$XDG_CONFIG_HOME/git/config" delta.features)" = catppuccin-latte ]
[ "$(cat "$HOME/bat.log")" = latte ]
touch "$XDG_CONFIG_HOME/yazi/package.toml"
./plugins.sh --update-yazi
[ -f "$HOME/updated-latte" ]
[ -z "$(./install.sh --platform linux)" ]
[ "$(./themes.sh --current)" = latte ]

if FAIL_BAT=yes ./themes.sh --platform linux mocha >"$work/out" 2>&1; then
	exit 1
fi
[ "$(./themes.sh --current)" = latte ]
./themes.sh --platform linux mocha >/dev/null
grep -q '^# local change$' "$XDG_CONFIG_HOME/starship.toml"
grep -q '^# local theme edit$' "$XDG_CONFIG_HOME/eza/theme.yml"
[ ! -e "$HOME/curl-called" ]

# Pick Blue without changing Mocha, adding Yazi flavors or rebuilding bat.
cp "$HOME/bat.log" "$work/bat-before"
printf '13\n' | PATH="$online" ./themes.sh --platform linux --accent >"$work/picker"
[ "$(./themes.sh --current)" = mocha ]
[ "$(./themes.sh --current-accent)" = blue ]
[ "$(cat "$XDG_CONFIG_HOME/catppuccin/accent")" = blue ]
cmp "$HOME/bat.log" "$work/bat-before"
grep -Fq 'style = "bold blue"' "$XDG_CONFIG_HOME/starship.toml"
grep -Fq 'window_current_number_color "#89b4fa"' "$XDG_CONFIG_HOME/tmux/catppuccin.conf"
grep -Fq 'prompt:#89b4fa' "$XDG_CONFIG_HOME/fzf/catppuccin.rc"
grep -Fq 'outer_color = rgb(89b4fa)' "$XDG_CONFIG_HOME/hypr/hyprlock.conf"
grep -Fq 'Blue' "$XDG_DATA_HOME/icons/catppuccin-cursors/index.theme"
grep -Fiq '#89b4fa' "$XDG_DATA_HOME/icons/Catppuccin Folders/48x48/places/folder.svg"
echo '# blue edit' >>"$XDG_CONFIG_HOME/starship.toml"
[ -z "$(./install.sh --platform linux)" ]
[ "$(./themes.sh --current-accent)" = blue ]

# A failed flavor switch restores both settings. Retry using the cached files.
if FAIL_BAT=yes PATH="$online" ./themes.sh --platform linux latte >"$work/out" 2>&1; then
	exit 1
fi
grep -q 'Restored mocha / blue' "$work/out"
[ "$(./themes.sh --current)" = mocha ]
[ "$(./themes.sh --current-accent)" = blue ]
./themes.sh --platform linux latte >/dev/null
[ "$(./themes.sh --current)" = latte ]
[ "$(./themes.sh --current-accent)" = blue ]
grep -Fq 'outer_color = rgb(1e66f5)' "$XDG_CONFIG_HOME/hypr/hyprlock.conf"
./themes.sh --platform linux --accent mauve >/dev/null
[ "$(./themes.sh --current)" = latte ]
[ "$(./themes.sh --current-accent)" = mauve ]
./themes.sh --platform linux mocha --accent blue >/dev/null
grep -q '^# blue edit$' "$XDG_CONFIG_HOME/starship.toml"
./themes.sh --platform linux --accent mauve >/dev/null
grep -q '^# local change$' "$XDG_CONFIG_HOME/starship.toml"
grep -q '^# local theme edit$' "$XDG_CONFIG_HOME/eza/theme.yml"
[ ! -e "$HOME/curl-called" ]
