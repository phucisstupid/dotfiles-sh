#!/bin/sh
# Both commands use the same mapping and preflight all paths before writing.
set -eu
case "$1" in
install | uninstall) action=$1 ;;
*) exit 2 ;;
esac
shift

usage() {
	echo 'Usage: ./install.sh [--dry-run] [--backup] [--platform macos|linux]'
	echo '       ./uninstall.sh [--dry-run] [--restore BACKUP_DIR] [--platform macos|linux]'
}

fail() {
	printf '%s\n' "$*" >&2
	exit 1
}

root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd -P)
config=${XDG_CONFIG_HOME:-$HOME/.config}
state=${XDG_STATE_HOME:-$HOME/.local/state}
bin=$HOME/.local/bin
starship_file=$root/config/starship.toml

for dir in "$HOME" "$config" "$state"; do
	case "$dir" in
	/?*) ;;
	*) fail "Expected an absolute directory path: $dir" ;;
	esac
done

platform=
dry_run=false
backup=false
restore=
while [ "$#" -gt 0 ]; do
	case "$1" in
	--dry-run) dry_run=true ;;
	--backup)
		[ "$action" = install ] || fail '--backup is only available during installation.'
		backup=true
		;;
	--restore)
		[ "$action" = uninstall ] || fail '--restore is only available during uninstallation.'
		[ -n "${2:-}" ] || fail 'Missing backup directory'
		shift
		restore=$1
		;;
	--platform)
		[ -n "${2:-}" ] || fail 'Missing platform'
		shift
		platform=$1
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		usage >&2
		exit 2
		;;
	esac
	shift
done

if [ -z "$platform" ]; then
	case $(uname -s) in
	Darwin) platform=macos ;;
	Linux) platform=linux ;;
	*) fail 'Unsupported OS' ;;
	esac
fi
case "$platform" in
macos) extensions="$HOME/Library/Application Support/net.imput.helium/External Extensions" ;;
linux) extensions="$config/net.imput.helium/External Extensions" ;;
*) fail "Unknown platform: $platform" ;;
esac

exists() {
	[ -e "$1" ] || [ -L "$1" ]
}

our_link() {
	[ -L "$2" ] && [ "$(readlink "$2")" = "$1" ]
}

if [ -n "$restore" ]; then
	[ -f "$restore/platform" ] && [ "$(cat "$restore/platform")" = "$platform" ] ||
		fail "Expected a $platform backup directory from install.sh: $restore"
fi

backup_dir=
conflicts=0
install_file() {
	src=$1
	dest=$2
	if our_link "$src" "$dest"; then return; fi

	if exists "$dest"; then
		if [ -d "$dest" ] && [ ! -L "$dest" ]; then
			fail "Refusing to replace directory: $dest"
		fi
		if ! $backup; then
			[ "$phase" = check ] || fail "New conflict during install: $dest"
			printf 'Conflict %s\n' "$dest" >&2
			conflicts=1
			return
		fi
		if [ "$phase" = apply ]; then
			if [ -z "$backup_dir" ]; then
				mkdir -p "$state/dotfiles-sh"
				backup_dir=$(mktemp -d "$state/dotfiles-sh/backup.XXXXXXXX")
				printf '%s\n' "$platform" >"$backup_dir/platform"
				printf 'Backups saved under %s\n' "$backup_dir"
			fi
			saved=$backup_dir/${src#"$root"/}
			mkdir -p "${saved%/*}"
			mv "$dest" "$saved"
		else
			printf 'Back up %s\n' "$dest"
		fi
	fi
	if [ "$phase" = apply ]; then
		mkdir -p "${dest%/*}"
		ln -s "$src" "$dest"
	else
		printf 'Link %s -> %s\n' "$dest" "$src"
	fi
}

uninstall_file() {
	src=$1
	dest=$2
	saved=$restore/${src#"$root"/}
	if our_link "$src" "$dest"; then
		if [ "$phase" = apply ]; then
			rm "$dest"
		else
			printf 'Unlink %s\n' "$dest"
		fi
	elif exists "$dest"; then
		# The user or an application replaced this link. Keep both versions.
		if [ "$phase" = check ] && [ -n "$restore" ] && exists "$saved"; then
			printf 'Keeping %s (backup left at %s)\n' "$dest" "$saved" >&2
		fi
		return
	fi
	if [ -n "$restore" ] && exists "$saved"; then
		if [ -d "$saved" ] && [ ! -L "$saved" ]; then
			fail "Unexpected directory in backup: $saved"
		fi
		if [ "$phase" = apply ]; then
			mkdir -p "${dest%/*}"
			mv -n "$saved" "$dest"
		else
			printf 'Restore %s -> %s\n' "$saved" "$dest"
		fi
	fi
}

link_file() {
	if [ "$action" = install ]; then
		install_file "$1" "$2"
	else
		uninstall_file "$1" "$2"
	fi
}

# Link files individually so programs can still keep local state alongside them.
walk_tree() {
	if [ -L "$2" ] || { [ -e "$2" ] && [ ! -d "$2" ]; }; then
		fail "Expected a real directory: $2"
	fi
	for entry in "$1"/*; do
		[ "$entry" != "$starship_file" ] || continue
		if [ -d "$entry" ]; then
			walk_tree "$entry" "$2/${entry##*/}"
		elif [ -f "$entry" ]; then
			link_file "$entry" "$2/${entry##*/}"
		fi
	done
}

walk_links() {
	link_file "$root/zsh/.zshenv" "$HOME/.zshenv"
	link_file "$root/zsh/.zshrc" "$HOME/.zshrc"
	# Include this link in previews and restores even before the preset exists.
	link_file "$starship_file" "$config/starship.toml"
	walk_tree "$root/config" "$config"
	walk_tree "$root/$platform/config" "$config"
	walk_tree "$root/bin" "$bin"
	walk_tree "$root/$platform/bin" "$bin"
	walk_tree "$root/helium" "$extensions"
}

if [ "$action" = install ]; then
	if [ -L "$starship_file" ] || { exists "$starship_file" && [ ! -f "$starship_file" ]; }; then
		fail "Expected a regular Starship config: $starship_file"
	fi
	if [ ! -f "$starship_file" ]; then
		printf 'Generate %s with Starship nerd-font-symbols and Catppuccin Mocha from GitHub\n' "$starship_file"
	fi
fi

phase=check
walk_links
[ "$conflicts" = 0 ] || fail 'No changes made. Move conflicts aside or use --backup.'
if ! $dry_run; then
	if [ "$action" = install ] && [ ! -f "$starship_file" ]; then
		sh "$root/lib/starship.sh" "$starship_file"
	fi
	phase=apply
	walk_links
fi
