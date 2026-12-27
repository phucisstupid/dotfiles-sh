#!/bin/sh
# Exercise the real updater with local Git remotes and no network access.
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work/test home" XDG_CONFIG_HOME="$work/config dir"
export XDG_DATA_HOME="$work/data dir" XDG_STATE_HOME="$work/state dir"
export GIT_CONFIG_GLOBAL="$work/gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file
unset YAZI_CONFIG_HOME XDG_CACHE_HOME ZDOTDIR
mkdir -p "$HOME"
# Only the shell links are needed here. Keep the plugin checks offline.
mkdir -p "$HOME/.local/bin"
ln -s "$(pwd -P)/zsh/.zshenv" "$HOME/.zshenv"
ln -s "$(pwd -P)/zsh/.zshrc" "$HOME/.zshrc"

upstream=$work/upstream
plugins=$XDG_DATA_HOME/zsh/plugins
tmux_dir=$HOME/.tmux/plugins
yazi_dir=$XDG_CONFIG_HOME/yazi
state=$XDG_STATE_HOME/zsh
git init -qb main "$upstream"
git -C "$upstream" config user.name Test
git -C "$upstream" config user.email test@example.org
revision() {
	printf '%s\n' "$1" >"$upstream/version"
	git -C "$upstream" add version
	git -C "$upstream" commit -qm "$1"
}
clone() {
	url="https://github.com/$1.git"
	git config --global --add "url.file://$upstream.insteadOf" "$url"
	git clone -q --depth 1 "$url" "$2"
}

revision first
clone Aloxaf/fzf-tab "$plugins/fzf-tab"
clone zsh-users/zsh-autosuggestions "$plugins/zsh-autosuggestions"
clone zsh-users/zsh-syntax-highlighting "$plugins/zsh-syntax-highlighting"
clone catppuccin/zsh-syntax-highlighting "$plugins/catppuccin"
clone catppuccin/tmux "$tmux_dir/catppuccin"
clone christoomey/vim-tmux-navigator "$tmux_dir/vim-tmux-navigator"
clone tmux-plugins/tmux-resurrect "$tmux_dir/tmux-resurrect"
clone tmux-plugins/tmux-continuum "$tmux_dir/tmux-continuum"
printf 'local\n' >"$tmux_dir/tmux-resurrect/version"
printf 'local\n' >"$plugins/zsh-autosuggestions/version"
git -C "$plugins/zsh-syntax-highlighting" switch -qc custom
git -C "$plugins/catppuccin" remote set-url origin "file://$upstream"
revision second

# Record targeted upgrades. Reject bulk upgrades or forced discards.
export PATH="$HOME/.local/bin:$PATH"
cat >"$HOME/.local/bin/ya" <<'EOF'
#!/bin/sh
set -eu
[ "$#" = 3 ] && [ "$1" = pkg ] && [ "$2" = upgrade ] || exit 2
printf '%s\n' "$3" >>"$HOME/ya.log"
[ "$3" != "${FAIL_PACKAGE:-}" ]
EOF
chmod +x "$HOME/.local/bin/ya"
for name in git mount toggle-pane smart-enter lazygit unrelated; do
	mkdir -p "$yazi_dir/plugins/$name.yazi"
done
ln -s "$work" "$yazi_dir/plugins/chmod.yazi"
flavor=$(./themes.sh --current)
mkdir -p "$yazi_dir/flavors/catppuccin-$flavor.yazi"
touch "$yazi_dir/package.toml"
cat >"$work/expected" <<EOF
yazi-rs/plugins:git
yazi-rs/plugins:mount
yazi-rs/plugins:toggle-pane
yazi-rs/plugins:smart-enter
Lil-Dank/lazygit
yazi-rs/flavors:catppuccin-$flavor
EOF

# Loading the installed config should start one background update.
start_zsh() {
	env -i HOME="$HOME" PATH=/usr/bin:/bin TERM=dumb XDG_CONFIG_HOME="$XDG_CONFIG_HOME" XDG_DATA_HOME="$XDG_DATA_HOME" \
		XDG_STATE_HOME="$XDG_STATE_HOME" GIT_CONFIG_GLOBAL="$GIT_CONFIG_GLOBAL" \
		GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file "$@" "$(command -v zsh)" -dic true
}
start_zsh DOTFILES_ZSH_AUTO_UPDATE=0
[ ! -e "$state/plugins.log" ]
start_zsh
for _ in 1 2 3 4 5 6 7 8 9 10; do
	[ ! -e "$state/plugins.updated" ] || break
	sleep 1
done
[ -e "$state/plugins.updated" ] || { cat "$state/plugins.log" >&2; exit 1; }
[ "$(cat "$plugins/fzf-tab/version")" = second ]
[ "$(cat "$plugins/zsh-autosuggestions/version")" = local ]
[ "$(cat "$plugins/zsh-syntax-highlighting/version")" = first ]
[ "$(cat "$plugins/catppuccin/version")" = first ]

for name in catppuccin vim-tmux-navigator tmux-continuum; do
	[ "$(cat "$tmux_dir/$name/version")" = second ]
done
[ "$(cat "$tmux_dir/tmux-resurrect/version")" = local ]
cmp "$work/expected" "$HOME/ya.log"

# A new shell respects the cooldown. An explicit update bypasses it.
revision third
rm "$state/plugins.log" "$HOME/ya.log"
start_zsh
[ ! -e "$state/plugins.log" ]
./plugins.sh --update-zsh >"$work/output" 2>&1
[ "$(cat "$plugins/fzf-tab/version")" = third ]

[ "$(cat "$tmux_dir/catppuccin/version")" = second ]
./plugins.sh --update-tmux >"$work/output" 2>&1
[ "$(cat "$tmux_dir/catppuccin/version")" = third ]
[ ! -e "$HOME/ya.log" ]

# A failed package must not stop later updates or be reported as a success.
if FAIL_PACKAGE=yazi-rs/plugins:git ./plugins.sh --update-yazi; then
	echo 'Expected the Yazi package failure to propagate' >&2
	exit 1
fi
cmp "$work/expected" "$HOME/ya.log"
rm "$HOME/ya.log"

mv "$upstream" "$work/offline"
if ./plugins.sh --update >"$work/output" 2>&1; then
	echo 'Unexpected success with an unavailable remote' >&2
	exit 1
fi
[ "$(cat "$plugins/fzf-tab/version")" = third ]
[ "$(cat "$tmux_dir/catppuccin/version")" = third ]
cmp "$work/expected" "$HOME/ya.log"

# Installation and upgrade use the same list. Old plugin links need --backup.
cat >"$HOME/.local/bin/ya" <<'EOF'
#!/bin/sh
[ "$*" = 'pkg add yazi-rs/plugins:chmod' ] || exit 1
mkdir "$XDG_CONFIG_HOME/yazi/plugins/chmod.yazi"
EOF
printf '%s\n' '#!/bin/sh' '[ "$*" = "cache --build" ]' >"$HOME/.local/bin/bat"
chmod +x "$HOME/.local/bin/bat"
if ./plugins.sh >"$work/output" 2>&1; then exit 1; fi
grep -q 'Found linked plugin' "$work/output"
./plugins.sh --backup >"$work/output"
set -- "$yazi_dir"/plugins-backup.*
[ "$#" -eq 1 ]
[ -L "$1/chmod.yazi" ]
[ -d "$yazi_dir/plugins/chmod.yazi" ]
[ ! -L "$yazi_dir/plugins/chmod.yazi" ]
./plugins.sh
