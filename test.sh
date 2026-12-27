#!/bin/sh
set -eu

cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset ZDOTDIR XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME TMUX TMUX_PANE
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

# Generate only in a disposable checkout, even if the real one has a local preset.
mkdir "$work/test checkout"
cp -R bin config helium lib linux macos tests zsh ./*.sh "$work/test checkout/"
cd "$work/test checkout"
rm -f config/starship.toml

expect_failure ./install.sh --platform unknown
expect_failure ./uninstall.sh --backup
expect_failure ./install.sh --restore missing
expect_failure ./uninstall.sh --restore missing
# Dry runs and repeated installs must work without network access.
mkdir "$work/offline"
cat >"$work/offline/curl" <<'EOF'
#!/bin/sh
touch "$HOME/curl-called"
exit 1
EOF
chmod +x "$work/offline/curl"
PATH="$work/offline:$PATH" ./install.sh --platform macos --dry-run >"$work/plan"
[ ! -e "$HOME/curl-called" ]
[ ! -e "$HOME/.config" ]
[ ! -L "$HOME/.zshenv" ]
[ ! -L "$HOME/.zshrc" ]
[ ! -e config/starship.toml ]

# A failed preset command must leave the home and checkout unchanged.
mkdir "$work/fail"
printf '%s\n' '#!/bin/sh' 'exit 1' >"$work/fail/starship"
chmod +x "$work/fail/starship"
expect_failure env PATH="$work/fail:$PATH" ./install.sh --platform macos
[ ! -e config/starship.toml ]
[ ! -e "$HOME/.config" ]
[ ! -L "$HOME/.zshrc" ]

# Never back up a working prompt or publish a partial one on download failure.
mkdir "$HOME/.config"
echo '# original' >"$HOME/.config/starship.toml"
expect_failure env PATH="$work/offline:$PATH" ./install.sh --platform macos --backup
grep -q 'Could not download' "$work/output"
rm "$HOME/curl-called"
printf '%s\n' '#!/bin/sh' 'echo incomplete' >"$work/fail/curl"
chmod +x "$work/fail/curl"
rm "$work/fail/starship"
expect_failure env PATH="$work/fail:$PATH" ./install.sh --platform macos --backup
grep -q 'Unexpected checksum' "$work/output"
[ "$(cat "$HOME/.config/starship.toml")" = '# original' ]
[ ! -e "$HOME/.local/state/dotfiles-sh" ]
[ ! -e config/starship.toml ]
[ ! -L "$HOME/.zshrc" ]
rm "$HOME/.config/starship.toml"

./install.sh --platform macos >"$work/links"
cmp "$work/plan" "$work/links"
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
[ ! -d "$HOME/.config/hypr" ]
[ "$(find "$HOME/Library" -name '*.json' | wc -l)" -eq 4 ]
[ -z "$(PATH="$work/offline:$PATH" ./install.sh --platform macos)" ]
[ ! -e "$HOME/curl-called" ]
grep -q '^# local change$' "$HOME/.config/starship.toml"
[ -n "$(./uninstall.sh --platform macos --dry-run)" ]
[ -f "$HOME/.config/ghostty/config" ]
./uninstall.sh --platform macos >/dev/null
[ ! -L "$HOME/.config/ghostty/config" ]
[ ! -L "$HOME/.config/starship.toml" ]
[ ! -L "$HOME/.zshenv" ]
[ ! -L "$HOME/.zshrc" ]

export XDG_CONFIG_HOME="$work/config dir" XDG_STATE_HOME="$work/state dir"
mkdir -p "$XDG_CONFIG_HOME/git"
echo original >"$XDG_CONFIG_HOME/git/config"
echo '# original' >"$XDG_CONFIG_HOME/starship.toml"
mv config/starship.toml "$work/generated.toml"
ln -s /missing/target "$HOME/.zshrc"
expect_failure ./install.sh --platform linux
[ ! -e config/starship.toml ]
[ "$(cat "$XDG_CONFIG_HOME/starship.toml")" = '# original' ]
[ ! -L "$HOME/.zshenv" ]
[ ! -e "$XDG_CONFIG_HOME/bat" ]
./install.sh --platform linux --backup --dry-run >"$work/plan"
[ ! -e "$XDG_STATE_HOME" ]
[ "$(cat "$XDG_CONFIG_HOME/git/config")" = original ]
mv "$work/generated.toml" config/starship.toml
./install.sh --platform linux --backup >/dev/null
set -- "$XDG_STATE_HOME/dotfiles-sh"/backup.*
[ "$#" -eq 1 ]
[ "$(cat "$1/config/git/config")" = original ]
[ "$(cat "$1/config/starship.toml")" = '# original' ]
[ -f "$XDG_CONFIG_HOME/starship.toml" ]
[ -L "$XDG_CONFIG_HOME/starship.toml" ]
[ "$(readlink "$1/zsh/.zshrc")" = /missing/target ]
[ -f "$XDG_CONFIG_HOME/hypr/hyprland.lua" ]
[ -x "$HOME/.local/bin/automount-media" ]
[ -f "$XDG_CONFIG_HOME/systemd/user/dotfiles-sh-hyprland.target" ]
[ ! -e "$XDG_CONFIG_HOME/aerospace" ]
[ "$(find "$XDG_CONFIG_HOME/net.imput.helium" -name '*.json' | wc -l)" -eq 4 ]
[ -z "$(./install.sh --platform linux --backup)" ]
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
		tmux -S "$work/tmux" kill-server
	else
		echo 'Skipped tmux config check (could not start private server)' >&2
	fi
fi

# A failed or previewed restore must leave the installation unchanged.
expect_failure ./uninstall.sh --platform macos --restore "$1"
./uninstall.sh --platform linux --dry-run --restore "$1" >"$work/plan"
grep -q '^Restore ' "$work/plan"
[ -L "$XDG_CONFIG_HOME/git/config" ]
[ -L "$1/zsh/.zshrc" ]
# Old links and backups still work if the generated target has disappeared.
mv config/starship.toml "$work/generated.toml"
./uninstall.sh --platform linux --restore "$1" >/dev/null
[ ! -L "$XDG_CONFIG_HOME/starship.toml" ]
[ "$(cat "$XDG_CONFIG_HOME/starship.toml")" = '# original' ]
[ "$(cat "$XDG_CONFIG_HOME/git/config")" = original ]
[ "$(readlink "$HOME/.zshrc")" = /missing/target ]
[ ! -L "$HOME/.local/bin/sesh" ]
[ -z "$(./uninstall.sh --platform linux)" ]

# Unlink must leave a replacement file and an unrelated symlink alone.
mv "$work/generated.toml" config/starship.toml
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
sh tests/plugins.sh
echo 'Dotfile checks passed.'
