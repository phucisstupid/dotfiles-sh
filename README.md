# dotfiles-sh

Zsh, Ghostty, tmux and LazyVim for macOS and Linux.

## Install

Clone the repo and keep it in place. Your config files will link to it.

```sh
git clone https://github.com/phucisstupid/dotfiles-sh.git ~/dotfiles-sh
```

On **Linux**, install the [required packages](linux/README.md). On **macOS**, check the [Brewfile](macos/Brewfile), then install the tools with [Homebrew](https://brew.sh/).

```sh
brew bundle --file="$HOME/dotfiles-sh/macos/Brewfile"
```

Preview the links and backups without changing any files.

```sh
~/dotfiles-sh/install.sh --dry-run --backup
```

The installer backs up conflicts, downloads themes and links your configs. The plugin script saves old Yazi links separately, installs missing plugins and rebuilds bat’s cache. **Save the backup paths.**

```sh
~/dotfiles-sh/install.sh --backup &&
  ~/dotfiles-sh/plugins.sh --backup
```

Start Zsh with `zsh -l` and check your [Git identity](config/git/config). On Linux, finish the [Hyprland setup](linux/README.md#first-session).

## Themes

Run `~/dotfiles-sh/themes.sh` to pick a flavor, or press `a` for accents. Each setting keeps the other. The default is **Mocha with Mauve**.

| Change | Command |
| --- | --- |
| Pick an accent | `~/dotfiles-sh/themes.sh --accent` |
| Accent only | `~/dotfiles-sh/themes.sh --accent blue` |
| Flavor only | `~/dotfiles-sh/themes.sh latte` |
| Reset both | `~/dotfiles-sh/themes.sh mocha --accent mauve` |

Each combination keeps its own edits. Reopen your apps and shell after switching.

## Plugins

Zsh updates Zsh, tmux and Yazi plugins weekly in the background. To update now, run

```sh
~/dotfiles-sh/plugins.sh --update
```

Use `--update-zsh`, `--update-tmux` or `--update-yazi` for one app. Reopen Zsh and Yazi to reload. In tmux, press `Ctrl+b` then `r`.

See [automatic update settings and logs](AGENTS.md#plugin-updates).

## Uninstall

Log out of Hyprland first. Apps and plugins stay installed.

To remove just the links, run

```sh
~/dotfiles-sh/uninstall.sh
```

To also restore your files, run this instead and paste the installer backup path when prompted.

```zsh
read -r 'backup?Installer backup path > ' && ~/dotfiles-sh/uninstall.sh --restore "$backup"
```
