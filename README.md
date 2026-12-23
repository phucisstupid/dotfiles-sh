# dotfiles-sh

My Zsh, Ghostty, tmux and LazyVim setup for macOS (AeroSpace) and Linux (Hyprland).

## Install

```sh
git clone https://github.com/phucisstupid/dotfiles-sh.git
cd dotfiles-sh
```

On macOS, review the [Brewfile](macos/Brewfile) and run `brew bundle --file=macos/Brewfile`. On Linux, see the [setup guide](linux/README.md).

```sh
# Preview which files would be backed up and linked. Nothing changes.
./install.sh --dry-run --backup

# Back up conflicting files and link the configs for your OS.
./install.sh --backup

# Back up old Yazi plugin links separately, install missing plugins,
# and rebuild bat's syntax cache.
./plugins.sh --backup
```

The installer links configs to this folder, so keep it in place. Save any backup path it prints.

Open a new Zsh session and check the [Git identity](config/git/config) before committing.

## Uninstall

Log out of Hyprland first if you use it. From this checkout, run `./uninstall.sh` to remove the links or `./uninstall.sh --restore /path/to/backup` to also restore your files.
