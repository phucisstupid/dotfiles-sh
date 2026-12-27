# Repository guidelines

Keep the root README focused on installation and removal. Put maintenance and migration notes here. Use POSIX `sh` for the setup scripts and keep them independent of Nix and GNU Stow.

## Where changes belong

- Put shared app settings in `config/` and command-line helpers in `bin/`. Keep platform differences in the matching trees under `macos/` and `linux/`.
- `lib/links.sh` maps individual files into `${XDG_CONFIG_HOME:-$HOME/.config}` and `~/.local/bin`. It also links the Bitwarden, Refined GitHub, SponsorBlock and Vimium manifests from `helium/` into Helium's external extensions directory.

## Installation and migration

Keep the checkout path stable when updating an old clone. To use the renamed repository, run `git remote set-url origin https://github.com/phucisstupid/dotfiles-sh.git`. Unlink Stow-managed app directories with the old setup and retire overlapping Home Manager settings first. The installer requires real directories. Backing up a symlink saves the link, so keep its target available.

Preserve these behaviors when changing `lib/links.sh`.

- Both commands detect the OS and accept `--platform macos` or `--platform linux`. Check all destinations before writing. A dry run must leave the filesystem untouched.
- Skip links already pointing to this checkout. Stop on conflicting files or foreign links unless `--backup` is set. Move conflicts under `${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles-sh/backup.*` and print the directory.
- Uninstall from the same checkout with the same home, XDG paths and platform. Preview a restore with `./uninstall.sh --dry-run --restore /path/to/backup`. Remove only links to this checkout. Keep replacement files and their backups. Edits made through links remain in the repo.
- Leave packages, plugins, caches, the login shell and OS preferences alone during uninstall.

`plugins.sh` downloads missing Zsh, tmux and Yazi plugins and builds bat's syntax cache. It preserves existing checkouts. Its separate `--backup` moves old Yazi plugin links to `yazi/plugins-backup.*` under the config directory. To undo that step, move the new plugin directories aside and return the saved links to `yazi/plugins/`.

## Platform notes

On macOS, install the Xcode Command Line Tools and Homebrew. Review the apps and third-party taps in [macos/Brewfile](macos/Brewfile). Select Colemak-DH, set Helium as the default browser, then open AeroSpace and grant Accessibility access. The launcher compiles on first use. `Alt+Enter` opens Ghostty and `Alt+Shift+Enter` opens the browser.

macOS includes Zsh. If switching login shells, check that `/bin/zsh` is in `/etc/shells` and run `chsh -s /bin/zsh` before removing the old shell.

Review optional macOS scripts before running them.

- [macos/defaults.sh](macos/defaults.sh) changes Finder, Dock, input and accessibility preferences. It hides desktop icons and sets Trash to remove items after 30 days. Log out and back in to reload preferences.
- [macos/system.sh](macos/system.sh) uses administrator access to change guest and console login, firewall rules and DNS servers (Cloudflare).

For Linux packages, Hyprland session setup and optional system settings, see [linux/README.md](linux/README.md). Log out of Hyprland before uninstalling and run `systemctl --user daemon-reload` afterwards.

## Themes

Run `./install.sh` once after upgrading from the bundled themes. The installer downloads missing files before making backups or links. Dry runs, uninstall and repeat installs with all files present work offline. To regenerate a theme, move its generated file aside and rerun `./install.sh`. Keep local edits outside the linked trees when saving a copy.

Each line in `lib/themes.lock` lists a SHA-256 checksum, a pinned GitHub URL and the output path. Lines starting with `- palette` reuse the Starship palette. Review the source and checksum together when updating a pin. Add new output paths to `.gitignore` and keep existing paths stable so older links and backups still work. Never commit generated files.

- `lib/themes.sh` verifies downloads before using them. Starship combines the Nerd Font preset and custom settings from `lib/starship.sh` with Mocha. Zsh reads the autosuggestion color from the same palette.
- Git includes the Mocha section for Delta. LazyGit reads both files through `LG_CONFIG_FILE`. Yazi keeps the installed flavor for previews and file icons. Run `./plugins.sh` to install that flavor and the Zsh and tmux themes and to refresh bat’s cache. LazyVim installs its own Catppuccin plugin.
- On Linux, edit `linux/templates/` to change the Ashell, Hyprlock and Hyprtoolkit settings. Hyprland imports Catppuccin’s Lua theme. Vicinae uses its own GitHub theme. Its files, the cursor theme and the Papirus folder icons link under `${XDG_DATA_HOME:-$HOME/.local/share}`. The folder theme inherits the system Papirus-Dark icons.

## Shell

`zsh/.zshenv` sets paths and environment variables for all Zsh invocations. Keep completion, plugins and key bindings in `zsh/.zshrc`. The installer links both files directly into `$HOME`. Keep plugin downloads in `plugins.sh` and load them from `$XDG_DATA_HOME/zsh/plugins`. Load fzf-tab after compinit and before autosuggestions. Load syntax highlighting last.

Interactive Zsh checks for updates after loading plugins. The check runs in the background every seven days and retries failed checks after 24 hours. A file lock prevents parallel automatic checks. See `$XDG_STATE_HOME/zsh/plugins.log` for the latest attempt. Set `DOTFILES_ZSH_AUTO_UPDATE=0` before starting Zsh to opt out, or run `./plugins.sh --update-zsh` to check now.

Only fast-forward clean default branches with the expected origin. Keep the list in `plugins.sh` shared between installation and updates. Run `sh tests/plugins.sh` to test with local remotes and no network access.

Before upgrading an existing shell installation, run `./uninstall.sh` from the old revision to remove links to files that will disappear. Save old Stow-linked startup files separately before updating the checkout.

## First run and shortcuts

Open Zsh and run `nvim` once to bootstrap LazyVim. Review [config/git/config](config/git/config) before committing. Authenticate GitHub and Copilot locally.

In Zsh, `s` picks a session, `y` opens Yazi and `lg` opens LazyGit. In tmux, prefix + `s` opens the session picker and prefix + `Tab` extracts text from the pane.

## Verification

Run `./test.sh` from the repo root. It uses a temporary home for both platforms and covers conflict handling, repeated installs, backup restoration and files replaced after installation. The tests need Zsh, Starship, `curl` with parallel transfers, `tar`, `unzip` and access to GitHub. Install Lua and tmux to exercise their config checks.

[CI](.github/workflows/check.yml) runs the tests on macOS and Ubuntu. To reproduce the Ubuntu lint step, run

```sh
shellcheck -s sh ./*.sh tests/*.sh lib/*.sh macos/*.sh linux/*.sh bin/* macos/bin/* linux/bin/*
```
