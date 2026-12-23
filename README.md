# dotfiles-sh

My macOS and Linux dotfiles, managed with shell scripts. Fish, Ghostty, tmux and LazyVim share a Catppuccin Mocha theme with Maple Mono NF. The Mac uses AeroSpace and the Linux laptop uses Hyprland.

## Install

Clone into a permanent location. The scripts link individual files back to this checkout.

```sh
git clone https://github.com/phucisstupid/dotfiles-sh.git
cd dotfiles-sh
./install.sh --dry-run --backup
```

On macOS, install the Xcode Command Line Tools and Homebrew. Review the apps and third-party taps in [macos/Brewfile](macos/Brewfile), then run `brew bundle --file=macos/Brewfile`. For Linux, follow the [package and session guide](linux/README.md).

```sh
./install.sh --backup
./plugins.sh --backup
```

- `install.sh` checks for conflicts before writing. Without `--backup`, it stops on existing files and foreign links. With it, conflicts move to a new directory under `~/.local/state/dotfiles-sh/`. Keep the printed path for restoration.
- `plugins.sh` downloads missing tmux and Yazi plugins and builds bat's syntax cache. Its separate `--backup` option moves older Yazi plugin symlinks to `yazi/plugins-backup.*` in your config directory. Existing plugin checkouts stay in place.
- Open a new Fish shell and run `nvim` once to bootstrap LazyVim. Review the Git identity in [config/git/config](config/git/config) before committing. Sign in to GitHub and Copilot locally.

The installer and uninstaller detect the operating system. Override with `--platform macos` or `--platform linux`. They respect `XDG_CONFIG_HOME` and `XDG_STATE_HOME`. Executables link into `~/.local/bin`. Running the installer again skips links it already owns.

### Migrating an existing checkout

Keep the current folder name if other links point into it. Update its remote with `git remote set-url origin https://github.com/phucisstupid/dotfiles-sh.git`. The original Zsh files remain at the root for existing links.

Before upgrading, check for directories linked by Stow. The installer expects real config directories and will stop at a symlinked app directory. Unlink those old directories with the old setup first. Retire any overlapping Home Manager settings before letting these scripts take over. A backup of a symlink preserves the link itself, so its original target must still exist to use it.

## Uninstall

Run these from the same checkout with the same home and XDG paths. Log out of Hyprland first on Linux.

```sh
./uninstall.sh --dry-run
./uninstall.sh
```

To restore your previous files in the same step, substitute the backup directory printed during installation.

```sh
./uninstall.sh --dry-run --restore /path/to/backup.XXXXXXXX
./uninstall.sh --restore /path/to/backup.XXXXXXXX
```

The uninstaller removes only links pointing to this checkout. It leaves replacement files alone and keeps their backups available. Edits made through a link stay in this repo. Packages, plugins, caches, login shell, and optional OS preferences stay in place. To restore older Yazi plugins, move their new directories aside and return the saved symlinks to `yazi/plugins`.

## macOS

Select Colemak-DH in Keyboard settings, choose Helium as the default browser, and open AeroSpace once. Allow Accessibility when prompted. The launcher compiles on first use. `Alt+Enter` opens Ghostty and `Alt+Shift+Enter` opens the browser.

To use Fish at login, make sure its native executable appears in `/etc/shells`, then run `chsh -s "$(brew --prefix)/bin/fish"`. Do this before removing any package manager that provides your current login shell.

Review these optional scripts before running them.

- [macos/defaults.sh](macos/defaults.sh) sets Finder, Dock, input, and accessibility preferences. It hides desktop icons and enables automatic removal of Trash items after 30 days. Log out and back in to reload preferences.
- [macos/system.sh](macos/system.sh) changes guest and console login, firewall, and Cloudflare DNS settings with administrator access.

## Layout

| Path | Contents |
| --- | --- |
| `config/` | Shared terminal, editor, and CLI settings |
| `bin/` | Session picker, tmux helpers, and `vi` shortcut |
| `macos/` and `linux/` | Platform-specific configs, scripts, and optional system settings |
| `helium/` | Bitwarden, Refined GitHub, SponsorBlock, and Vimium extension manifests |
| `browser/` | Stylus import maintained by the weekly workflow |
| `extras/` | Older app configs kept for reference and excluded from installation |

Use `s` in Fish to pick a session, `y` for Yazi, and `lg` for LazyGit. In tmux, prefix + `s` opens the session picker and prefix + `Tab` extracts text from the current pane.

Run `./test.sh` to check both profiles in a temporary home. [Catppuccin](https://github.com/catppuccin) theme files are covered by [LICENSE.catppuccin](LICENSE.catppuccin).
