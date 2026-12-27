# dotfiles-sh

My Zsh, Ghostty, tmux and LazyVim setup for macOS and Linux.

## Install

Clone with Git. Keep this folder in place because your configs link to it.

```sh
git clone https://github.com/phucisstupid/dotfiles-sh.git ~/dotfiles-sh
```

**macOS** — Review the [Brewfile](macos/Brewfile) before installing apps and tools with [Homebrew](https://brew.sh/).

```sh
brew bundle --file="$HOME/dotfiles-sh/macos/Brewfile"
```

**Linux** — Install the [required packages](linux/README.md).

Preview the backups and links without changing any files.

```sh
~/dotfiles-sh/install.sh --dry-run --backup
```

`install.sh` downloads Catppuccin Mocha from GitHub, backs up conflicting files and links your configs. **Save the backup path.**

`plugins.sh` saves old Yazi links separately, installs missing plugins and rebuilds bat’s cache.

```sh
~/dotfiles-sh/install.sh --backup &&
  ~/dotfiles-sh/plugins.sh --backup
```

Start Zsh with `zsh -l` and check your [Git identity](config/git/config). On Linux, finish the [Hyprland setup](linux/README.md#first-session).

## Change themes

The default is **Mocha with Mauve**. Run `~/dotfiles-sh/themes.sh` to pick a flavor or press `a` to choose from 14 accents. Changing one keeps the other.

| To do this | Run |
| --- | --- |
| Open the accent picker | `~/dotfiles-sh/themes.sh --accent` |
| Switch to Blue | `~/dotfiles-sh/themes.sh --accent blue` |
| Switch to Latte | `~/dotfiles-sh/themes.sh latte` |
| Restore both defaults | `~/dotfiles-sh/themes.sh mocha --accent mauve` |

Each combination keeps its own edits. Reopen your apps and shell after switching. In tmux, press `Ctrl+b` then `r`.

## Update plugins

Once a week, Zsh updates plugins for Zsh, tmux and Yazi in the background when you open a shell. You can also update them now.

```sh
~/dotfiles-sh/plugins.sh --update
```

For one app, use `--update-zsh`, `--update-tmux` or `--update-yazi` instead.

Reopen Zsh and Yazi to load changes. In tmux, press `Ctrl+b` then `r`.

<details>
<summary>Update log and settings</summary>

Zsh retries failed checks after 24 hours. To disable weekly checks, run `export DOTFILES_ZSH_AUTO_UPDATE=0` before starting Zsh.

**Latest automatic update log**

```sh
cat "${XDG_STATE_HOME:-$HOME/.local/state}/zsh/plugins.log"
```

</details>

## Uninstall

Log out of Hyprland first if you use it. Apps and plugins stay installed.

**Remove links only**

```sh
~/dotfiles-sh/uninstall.sh
```

**Remove links and restore files** — Paste the backup path when Zsh prompts you.

```zsh
read -r 'backup?Installer backup path > ' && ~/dotfiles-sh/uninstall.sh --restore "$backup"
```
