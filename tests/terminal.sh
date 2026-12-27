#!/bin/sh
# Exercise helpers without touching real sessions, panes or the clipboard.
set -eu
work=$(mktemp -d)
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
export HOME="$work/it's home" PATH="$work:$PATH" TMUX_BATTERY_SYSFS="$work/power"
mkdir -p "$HOME/code/in.use" "$HOME/code/other repo" "$TMUX_BATTERY_SYSFS/BAT0"
cp bin/sesh bin/tmux-extrakto "$HOME/"
cat >"$work/tmux" <<'EOF'
#!/bin/sh
case "$1" in
list-sessions) printf '1:first\n20:code/in_use\n' ;;
has-session) exit 1 ;;
capture-pane) printf 'read this ./file\nhttps://example.org/test\n' ;;
*) printf '%s\n' "$*" >>"$HOME/calls" ;;
esac
EOF
cat >"$work/zoxide" <<'EOF'
#!/bin/sh
if [ "$1" = query ]; then printf '%s\n' "$HOME/code/in.use" "$HOME/code/other repo"; fi
EOF
cat >"$work/fzf" <<'EOF'
#!/bin/sh
set -eu
if [ -n "${SESH_CMD:-}" ]; then
	"$SESH_CMD" list tmux >"$HOME/sessions"
	tail -1
else
	cat >/dev/null
	printf 'tab\n'
	"$EXTRACTOR" extract paths "$CAPTURE" | head -1
fi
EOF
chmod +x "$work/tmux" "$work/zoxide" "$work/fzf"

"$HOME/sesh" list all | cut -f3 >"$work/list"
printf '%s\n' code/in_use first "$HOME/code/other repo" >"$work/expected"
cmp "$work/expected" "$work/list"
TMUX=fake "$HOME/sesh" pick --popup
[ "$(wc -l <"$HOME/sessions")" -eq 2 ]
grep -Fxq "new-session -ds code/other repo -c $HOME/code/other repo" "$HOME/calls"
grep -Fxq 'switch-client -t =code/other repo' "$HOME/calls"
TMPDIR="$HOME" "$HOME/tmux-extrakto" pick %1
grep -Fxq 'send-keys -l -t %1 -- https://example.org/test' "$HOME/calls"

bat=$TMUX_BATTERY_SYSFS/BAT0
echo Battery >"$bat/type"
echo 008 >"$bat/capacity"
echo Discharging >"$bat/status"
[ "$(bin/tmux-battery)" = '8%' ]
[ "$(bin/tmux-battery icon)" = '󰁺' ]
echo Device >"$bat/scope"
[ -z "$(bin/tmux-battery)" ]
