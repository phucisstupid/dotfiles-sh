#!/bin/sh
set -eu

cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset ZDOTDIR YAZI_CONFIG_HOME XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME TMUX TMUX_PANE
export HOME="$work/test home"
mkdir "$HOME"

for script in ./*.sh tests/*.sh lib/*.sh macos/*.sh linux/*.sh bin/* macos/bin/* linux/bin/*; do
	sh -n "$script"
done

for script in zsh/.zshenv zsh/.zshrc tests/shell.zsh; do
	zsh -fn "$script"
done

expect_failure() {
	if "$@" >"$work/output" 2>&1; then
		printf 'Unexpected success: %s\n' "$*" >&2
		exit 1
	fi
}

# Generate only in a disposable checkout, even if local themes already exist.
mkdir "$work/test checkout"
cp -R bin config helium lib linux macos tests zsh ./*.sh "$work/test checkout/"
cd "$work/test checkout"

expect_failure ./themes.sh unknown
expect_failure ./themes.sh ../mocha
expect_failure ./themes.sh latte frappe
expect_failure ./themes.sh --accent unknown
expect_failure ./themes.sh --accent ../red
expect_failure ./themes.sh --accent red --accent blue
[ "$(./themes.sh --current)" = mocha ]
[ "$(./themes.sh --current-accent)" = mauve ]
[ "$(./themes.sh --list | wc -l)" -eq 4 ]
[ "$(./themes.sh --list-accents | wc -l)" -eq 14 ]
# Check every variant without downloading all the cursor archives in CI.
./themes.sh --list | awk '
	FILENAME == ARGV[1] { if (length($1) != 64 || seen[$2]++) exit 1; next }
	FILENAME == ARGV[2] { accent[$1] = 1; next }
	FILENAME == ARGV[3] { if ($1 ~ /@accent@/) variant[$1] = 1; next }
	{
		for (pattern in variant) for (color in accent) {
			key = pattern
			gsub(/@flavor@/, $1, key)
			gsub(/@accent@/, color, key)
			if (!(key in seen)) { print "Missing checksum for " key; exit 1 }
		}
	}
' lib/themes.sha256 lib/accents lib/themes.lock -
./themes.sh --dry-run --platform linux latte --accent blue >"$work/preview"
grep -q 'mocha / mauve -> latte / blue' "$work/preview"
printf '\n' | ./themes.sh --accent >/dev/null
printf 'peach\n' | ./themes.sh --accent --dry-run >"$work/preview"
grep -q 'mocha / mauve -> mocha / peach' "$work/preview"
[ ! -e .themes ]

expect_failure ./install.sh --platform unknown
expect_failure ./uninstall.sh --backup
expect_failure ./install.sh --restore missing
expect_failure ./uninstall.sh --restore missing

# Dry runs and repeated installs must work without network access.
mkdir "$work/offline"
cat >"$work/offline/curl" <<'EOF'
#!/bin/sh
echo attempt >>"$HOME/curl-called"
exit 22
EOF
chmod +x "$work/offline/curl"
PATH="$work/offline:$PATH" ./install.sh --platform macos --dry-run >"$work/plan"
[ ! -e "$HOME/curl-called" ]
[ ! -e "$HOME/.config" ]
[ ! -L "$HOME/.zshenv" ]
[ ! -L "$HOME/.zshrc" ]
[ ! -e .themes/current/config/starship.toml ]
[ ! -e .themes/current/config/eza/theme.yml ]
[ ! -e .themes/current/linux/config/ashell/config.toml ]

# A failed preset command must leave the home and checkout unchanged.
mkdir "$work/fail"
printf '%s\n' '#!/bin/sh' 'exit 1' >"$work/fail/starship"
chmod +x "$work/fail/starship"
expect_failure env PATH="$work/fail:$PATH" ./install.sh --platform macos
[ ! -e .themes/current/config/starship.toml ]
[ ! -e "$HOME/.config" ]
[ ! -L "$HOME/.zshrc" ]

# Never back up a working prompt or publish a partial one on download failure.
mkdir "$HOME/.config"
echo '# original' >"$HOME/.config/starship.toml"
expect_failure env PATH="$work/offline:$PATH" ./install.sh --platform macos --backup
grep -q 'Could not download' "$work/output"
rm "$HOME/curl-called"
cat >"$work/fail/curl" <<'EOF'
#!/bin/sh
for arg do
	if [ "$arg" = -o ]; then
		echo incomplete >"$2"
		exit 0
	fi
	shift
done
exit 1
EOF
chmod +x "$work/fail/curl"
rm "$work/fail/starship"
expect_failure env PATH="$work/fail:$PATH" ./install.sh --platform macos --backup
grep -q 'Unexpected checksum' "$work/output"
[ "$(cat "$HOME/.config/starship.toml")" = '# original' ]
[ ! -e "$HOME/.local/state/dotfiles-sh" ]
[ ! -e .themes/current/config/starship.toml ]
[ ! -L "$HOME/.zshrc" ]
rm "$HOME/.config/starship.toml"

# Preflight destinations that do not exist in a fresh checkout.
ln -s "$work" "$HOME/.config/eza"
expect_failure env PATH="$work/offline:$PATH" ./install.sh --platform macos --backup
grep -q 'Expected a real directory' "$work/output"
[ ! -e "$HOME/curl-called" ]
rm "$HOME/.config/eza"

./install.sh --platform macos >"$work/links"
cmp "$work/plan" "$work/links"
while read -r _hash _url file; do
	case "$file" in
	config/*)
		[ -s ".themes/current/$file" ]
		[ -L "$HOME/.$file" ]
		;;
	linux/*) [ ! -e ".themes/current/$file" ] ;;
	esac
done <lib/themes.lock
[ "$(git config --includes -f "$HOME/.config/git/config" delta.catppuccin-mocha.syntax-theme)" = Catppuccin ]
grep -q '^  theme:' "$HOME/.config/lazygit/catppuccin.yml"
grep -q '^  border: rounded' "$HOME/.config/lazygit/config.yml"
grep -q '^dark = "catppuccin-mocha"' "$HOME/.config/yazi/theme.toml"
grep -q '^\[mgr\]' "$HOME/.config/yazi/theme.toml"
echo '# local theme edit' >>"$HOME/.config/eza/theme.yml"
[ -L "$HOME/.config/starship.toml" ]
starship preset nerd-font-symbols -o "$work/preset.toml"
for file in "$work/preset.toml" "$HOME/.config/starship.toml"; do
	STARSHIP_CONFIG="$file" starship print-config git_branch.symbol directory.read_only battery.full_symbol >"$work/${file##*/}.icons"
done
cmp "$work/preset.toml.icons" "$work/starship.toml.icons"
STARSHIP_CONFIG="$HOME/.config/starship.toml" starship print-config palette git_branch.style directory.style \
	directory.truncation_length git_metrics.disabled battery.display character.vimcmd_symbol \
	palettes.catppuccin_mocha.mauve >"$work/prompt"
grep -Fq 'mauve = "#cba6f7"' "$work/prompt"
grep -Fq 'palette = "catppuccin_mocha"' "$work/prompt"
grep -Fq 'style = "bold mauve"' "$work/prompt"
grep -Fq 'style = "bold lavender"' "$work/prompt"
grep -Fq 'disabled = false' "$work/prompt"
grep -Fq 'truncation_length = 4' "$work/prompt"
grep -Fq 'threshold = 30' "$work/prompt"
grep -Fq 'vimcmd_symbol = "[❮](subtext1)"' "$work/prompt"
echo '# local change' >>"$HOME/.config/starship.toml"
[ -x "$HOME/.local/bin/open-new-window" ]
if [ "$(uname -s)" = Darwin ] && command -v xcrun >/dev/null; then
	"$HOME/.local/bin/open-new-window" --warm-up
fi
[ -L "$HOME/.zshenv" ]
[ -L "$HOME/.zshrc" ]
# Load the linked files without personal settings or system startup scripts.
env -i HOME="$HOME" PATH=/usr/bin:/bin "$(command -v zsh)" -d <<'EOF'
	[[ $EDITOR == nvim && $XDG_CONFIG_HOME == "$HOME/.config" && $path[1] == "$HOME/.local/bin" ]] &&
	(( ! $+functions[y] && ! $+aliases[s] ))
EOF
[ -f "$HOME/.config/aerospace/aerospace.toml" ]
[ "$(readlink "$HOME/.config/fastfetch/config.jsonc")" = "$(pwd -P)/config/fastfetch/config.jsonc" ]
[ ! -d "$HOME/.config/hypr" ]
[ "$(find "$HOME/Library" -name '*.json' | wc -l)" -eq 4 ]
[ -z "$(PATH="$work/offline:$PATH" ./install.sh --platform macos)" ]
[ ! -e "$HOME/curl-called" ]
grep -q '^# local change$' "$HOME/.config/starship.toml"
grep -q '^# local theme edit$' "$HOME/.config/eza/theme.yml"
[ -n "$(./uninstall.sh --platform macos --dry-run)" ]
[ -f "$HOME/.config/ghostty/config" ]
./uninstall.sh --platform macos >/dev/null
[ ! -L "$HOME/.config/ghostty/config" ]
[ ! -L "$HOME/.config/starship.toml" ]
[ ! -L "$HOME/.zshenv" ]
[ ! -L "$HOME/.zshrc" ]

export XDG_CONFIG_HOME="$work/config dir" XDG_STATE_HOME="$work/state dir" XDG_DATA_HOME="$work/data dir"
mkdir -p "$XDG_CONFIG_HOME/git" "$XDG_CONFIG_HOME/fzf" "$XDG_DATA_HOME/icons"
# A checkout upgrade must replace old platform links and still restore old backups.
mkdir "$XDG_CONFIG_HOME/fastfetch" "$XDG_CONFIG_HOME/ghostty"
ln -s "$(pwd -P)/linux/config/fastfetch/config.jsonc" "$XDG_CONFIG_HOME/fastfetch/config.jsonc"
echo original >"$XDG_CONFIG_HOME/ghostty/config"
cursor=$XDG_DATA_HOME/icons/catppuccin-cursors
ln -s /missing/cursor "$cursor"
echo old >"$XDG_CONFIG_HOME/fzf/catppuccin.rc"
echo original >"$XDG_CONFIG_HOME/git/config"
echo '# original' >"$XDG_CONFIG_HOME/starship.toml"
mv .themes/current/config/starship.toml "$work/generated.toml"
ln -s /missing/target "$HOME/.zshrc"
expect_failure ./install.sh --platform linux
[ ! -e .themes/current/config/starship.toml ]
[ "$(cat "$XDG_CONFIG_HOME/starship.toml")" = '# original' ]
[ ! -L "$HOME/.zshenv" ]
[ ! -e "$XDG_CONFIG_HOME/bat" ]
./install.sh --platform linux --backup --dry-run >"$work/plan"
[ ! -e "$XDG_STATE_HOME" ]
[ "$(cat "$XDG_CONFIG_HOME/git/config")" = original ]
mv "$work/generated.toml" .themes/current/config/starship.toml
./install.sh --platform linux --backup >/dev/null
[ -L "$cursor" ]
[ -s "$cursor/index.theme" ]
icons=$XDG_DATA_HOME/icons/Catppuccin\ Folders
[ -L "$icons" ]
grep -q '^Inherits=Papirus-Dark$' "$icons/index.theme"
[ -s "$icons/48x48/places/folder.svg" ]
[ -s "$icons/22x22/places/user-home.svg" ]
[ -s "$XDG_DATA_HOME/vicinae/themes/catppuccin.toml" ]
[ -s "$XDG_DATA_HOME/vicinae/themes/icons/catppuccin.png" ]
grep -q 'primary_color = { base = "#cba6f7"' "$XDG_CONFIG_HOME/ashell/config.toml"
grep -q 'outer_color = rgb(cba6f7)' "$XDG_CONFIG_HOME/hypr/hyprlock.conf"
grep -q 'background = 0xff11111b' "$XDG_CONFIG_HOME/hypr/hyprtoolkit.conf"
set -- "$XDG_STATE_HOME/dotfiles-sh"/backup.*
[ "$#" -eq 1 ]
[ "$(cat "$1/config/git/config")" = original ]
[ "$(cat "$1/linux/config/ghostty/config")" = original ]
[ ! -L "$1/linux/config/fastfetch/config.jsonc" ]
[ "$(readlink "$XDG_CONFIG_HOME/fastfetch/config.jsonc")" = "$(pwd -P)/config/fastfetch/config.jsonc" ]
[ "$(readlink "$XDG_CONFIG_HOME/ghostty/config")" = "$(pwd -P)/config/ghostty/config" ]
[ "$(cat "$1/config/starship.toml")" = '# original' ]
[ -f "$XDG_CONFIG_HOME/starship.toml" ]
[ -L "$XDG_CONFIG_HOME/starship.toml" ]
[ "$(readlink "$1/zsh/.zshrc")" = /missing/target ]
[ -f "$XDG_CONFIG_HOME/hypr/hyprland.lua" ]
[ -x "$HOME/.local/bin/automount-media" ]
[ -f "$XDG_CONFIG_HOME/systemd/user/dotfiles-sh-hyprland.target" ]
[ ! -e "$XDG_CONFIG_HOME/aerospace" ]
[ "$(find "$XDG_CONFIG_HOME/net.imput.helium" -name '*.json' | wc -l)" -eq 4 ]
[ -z "$(PATH="$work/offline:$PATH" ./install.sh --platform linux --backup)" ]
[ ! -e "$HOME/curl-called" ]
[ "$(git config -f "$XDG_CONFIG_HOME/git/config" pager.diff)" = delta ]

mkdir "$work/tmp" "$work/next dir"
cat >"$HOME/.local/bin/yazi" <<'EOF'
#!/bin/sh
[ "$1" = "a b" ] && [ "$#" = 2 ] || exit 1
printf '%s' "$TEST_DIR" >"${2#--cwd-file=}"
EOF
cat >"$HOME/.local/bin/lazygit" <<'EOF'
#!/bin/sh
[ "$1" != --fail ] || exit 17
printf '%s\n' "$1" >"$LAZYGIT_NEW_DIR_FILE"
EOF
chmod +x "$HOME/.local/bin/yazi" "$HOME/.local/bin/lazygit"
env -i HOME="$HOME" PATH=/usr/bin:/bin TERM=dumb TMPDIR="$work/tmp" \
	XDG_CONFIG_HOME="$XDG_CONFIG_HOME" XDG_STATE_HOME="$XDG_STATE_HOME" TEST_DIR="$(cd "$work/next dir" && pwd -P)" \
	"$(command -v zsh)" -dic 'source tests/shell.zsh'
[ -z "$(ls -A "$work/tmp")" ]

if command -v lua >/dev/null; then
	lua tests/hyprland.lua
fi
if command -v tmux >/dev/null; then
	# Use a private server with no user config. -n parses without running plugins.
	if tmux -S "$work/tmux" -f /dev/null new-session -d 'sleep 20'; then
		tmux -S "$work/tmux" source-file -n "$XDG_CONFIG_HOME/tmux/tmux.conf"
		# Check the theme include without loading a real tmux plugin.
		grep '^source-file .*catppuccin.conf' "$XDG_CONFIG_HOME/tmux/tmux.conf" >"$work/theme-test.conf"
		ln -s "$work/theme-test.conf" "$XDG_CONFIG_HOME/tmux/theme-test.conf"
		tmux -S "$work/tmux" source-file "$XDG_CONFIG_HOME/tmux/theme-test.conf"
		[ "$(tmux -S "$work/tmux" show-option -gqv @catppuccin_flavor)" = mocha ]
		tmux -S "$work/tmux" kill-server
	else
		echo 'Skipped tmux config check (could not start private server)' >&2
	fi
fi

# Switch a linked installation without reinstalling or touching local edits.
sh tests/themes.sh "$work"

# A failed or previewed restore must leave the installation unchanged.
expect_failure ./uninstall.sh --platform macos --restore "$1"
./uninstall.sh --platform linux --dry-run --restore "$1" >"$work/plan"
grep -q '^Restore ' "$work/plan"
[ -L "$XDG_CONFIG_HOME/git/config" ]
[ -L "$1/zsh/.zshrc" ]
# Old links and backups still work if the generated target has disappeared.
mv .themes/current/config/starship.toml "$work/generated.toml"
mv .themes/current/config/fzf/catppuccin.rc "$work/generated.rc"
PATH="$work/offline:$PATH" ./uninstall.sh --platform linux --restore "$1" >/dev/null
[ ! -e "$HOME/curl-called" ]
[ "$(cat "$XDG_CONFIG_HOME/fzf/catppuccin.rc")" = old ]
[ "$(cat "$XDG_CONFIG_HOME/ghostty/config")" = original ]
[ ! -L "$XDG_CONFIG_HOME/fastfetch/config.jsonc" ]
[ "$(readlink "$cursor")" = /missing/cursor ]
[ ! -L "$icons" ]
[ ! -L "$XDG_DATA_HOME/vicinae/themes/catppuccin.toml" ]
mv "$work/generated.rc" .themes/current/config/fzf/catppuccin.rc
[ ! -L "$XDG_CONFIG_HOME/starship.toml" ]
[ "$(cat "$XDG_CONFIG_HOME/starship.toml")" = '# original' ]
[ "$(cat "$XDG_CONFIG_HOME/git/config")" = original ]
[ "$(readlink "$HOME/.zshrc")" = /missing/target ]
[ ! -L "$HOME/.local/bin/sesh" ]
[ -z "$(./uninstall.sh --platform linux)" ]

# Unlink must leave a replacement file and an unrelated symlink alone.
mv "$work/generated.toml" .themes/current/config/starship.toml
./install.sh --platform linux --backup >/dev/null
set -- "$XDG_STATE_HOME/dotfiles-sh"/backup.*/config/git/config
second_backup=${1%/config/git/config}
rm "$XDG_CONFIG_HOME/git/config" "$HOME/.zshrc"
echo mine >"$XDG_CONFIG_HOME/git/config"
ln -s elsewhere "$HOME/.zshrc"
./uninstall.sh --platform linux --restore "$second_backup" >/dev/null 2>"$work/warnings"
grep -q 'Keeping ' "$work/warnings"
[ "$(cat "$second_backup/config/git/config")" = original ]
[ -L "$second_backup/zsh/.zshrc" ]
[ "$(cat "$XDG_CONFIG_HOME/git/config")" = mine ]
[ "$(readlink "$HOME/.zshrc")" = elsewhere ]
[ ! -L "$HOME/.local/bin/sesh" ]

mkdir -p "$XDG_CONFIG_HOME/hypr/hyprland.lua"
expect_failure ./install.sh --platform linux --backup
[ -d "$XDG_CONFIG_HOME/hypr/hyprland.lua" ]
[ ! -L "$XDG_CONFIG_HOME/bat/config" ]
sh tests/terminal.sh
sh tests/plugins.sh
echo 'Dotfile checks passed.'
