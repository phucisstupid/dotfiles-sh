# dotfiles-sh

My Zsh, Ghostty, tmux and LazyVim setup for macOS (AeroSpace) and Linux (Hyprland).

The first install downloads Catppuccin Mocha from GitHub. To switch, run `./themes.sh` in the checkout and pick a flavor, or use `./themes.sh latte`. Choose `latte`, `frappe`, `macchiato` or `mocha`.

Reopen your apps and shell after switching. In tmux, press `Ctrl+b` then `r`. Each flavor keeps its own edits.

## Install

Run one block at a time as your normal user. Stop if a command fails.

### 1. Clone the repo

Install Git first. On a new Mac, run `xcode-select --install` and finish the installer.

```sh
git clone https://github.com/phucisstupid/dotfiles-sh.git "$HOME/dotfiles-sh"
```

Keep this folder in place. Your configs will link to it.

### 2. Install tools

**macOS** — Install [Homebrew](https://brew.sh/) and review the [Brewfile](macos/Brewfile). This installs desktop apps and fonts as well as terminal tools.

```sh
brew bundle --file="$HOME/dotfiles-sh/macos/Brewfile"
```

**Linux** — Install the [Linux packages](linux/README.md) for your distribution. Check that Zsh, Yazi’s package manager and bat are available.

```sh
zsh --version && ya --version && bat --version
```

### 3. Preview the changes

See which files would be backed up and linked. This step changes nothing.

```sh
cd "$HOME/dotfiles-sh" && ./install.sh --dry-run --backup
```

### 4. Install the configs and plugins

`./install.sh --backup` moves conflicting files aside and links the configs for your OS. **Save the backup path** if one is printed.

`./plugins.sh --backup` saves old Yazi plugin links separately, installs missing Zsh, tmux and Yazi plugins, and rebuilds bat’s syntax cache.

```sh
cd "$HOME/dotfiles-sh" &&
  ./install.sh --backup &&
  ./plugins.sh --backup
```

Open a new Zsh session with `zsh -l`. Check the [Git identity](config/git/config) before committing. On Linux, finish the [Hyprland setup](linux/README.md#first-session).

Zsh checks for plugin updates in the background once a week. Updates take effect in the next shell.

## Uninstall

Log out of Hyprland first if you use it. Choose **one** option. Both leave packages and plugins installed.

**Remove the links only**

```sh
"$HOME/dotfiles-sh/uninstall.sh"
```

**Remove the links and restore your old files**

Run this in Zsh and paste the backup path from step 4 when prompted.

```zsh
read -r 'backup?Installer backup path > ' &&
  "$HOME/dotfiles-sh/uninstall.sh" --restore "$backup"
```
