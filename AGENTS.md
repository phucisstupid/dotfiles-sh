# Repository guidelines

Keep the root README focused on installation, theme selection, plugin updates and removal. Put maintenance and migration notes here. Use POSIX `sh` for the setup scripts and keep them independent of Nix and GNU Stow.

## Where changes belong

- Put shared app settings in `config/` and command-line helpers in `bin/`. Keep platform differences in the matching trees under `macos/` and `linux/`. Fastfetch uses system conditions for the disk and OS labels. Fastfetch and Ghostty retain their platform-specific backup keys so older backups still restore.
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

Run `./install.sh` once after upgrading. New checkouts use Mocha and Mauve. `./themes.sh` opens the main picker and `./themes.sh --accent` opens the accent picker. Keep `--current` and `--list` flavor-only for scripts. Use `--current-accent` and `--list-accents` for colors. Preview both with `./themes.sh --dry-run latte --accent blue`. Both setup scripts support `--platform macos` and `--platform linux`.

The installer links generated files through `.themes/current`. Each checkout remembers its selection. Mauve uses the existing `.themes/<flavor>/` directory. Other accents use `.themes/<flavor>-<accent>/`. Switching back restores local edits. To regenerate one file, move it out of the selected directory and rerun the switcher. Raw downloads in `.themes/assets/` are verified again before reuse. Access to GitHub is needed for uncached assets and missing Yazi packages. Dry runs and uninstall stay offline.

- `lib/themes.lock` maps assets to pinned GitHub URLs and output paths. Update `lib/themes.sha256` when changing revisions. Check all four flavors and the colors in `lib/accents` for eza, LazyGit, Yazi and cursors. `lib/themes.sh` verifies downloads before extracting them or changing the selection.
- Starship combines its Nerd Font preset and the settings in `lib/starship.sh` with the chosen palette. Zsh, Neovim and tmux use their installed plugins. Git includes the selected Delta section. LazyGit reads two files through `LG_CONFIG_FILE`. Only flavor changes add missing Yazi flavors with `ya` and rebuild bat’s cache. Accent changes use the matching GitHub variants and palette colors. Apps that only support flavors keep their current theme.
- On Linux, edit `linux/templates/` to change Ashell, Hyprlock and Hyprtoolkit. Hyprland imports the downloaded Lua theme. Vicinae, cursors and Papirus folders use `${XDG_DATA_HOME:-$HOME/.local/share}`. Rerun the optional Linux defaults script if desktop preferences still refer to the old Mauve icon and cursor names.

## Shell

`zsh/.zshenv` sets paths and environment variables for all Zsh invocations. Keep completion, plugins and key bindings in `zsh/.zshrc`. The installer links both files directly into `$HOME`. Keep plugin downloads in `plugins.sh` and load them from `$XDG_DATA_HOME/zsh/plugins`. Load fzf-tab after compinit and before autosuggestions. Load syntax highlighting last.

Before upgrading an existing shell installation, run `./uninstall.sh` from the old revision to remove links to files that will disappear. Save old Stow-linked startup files separately before updating the checkout.

## Plugin updates

Interactive Zsh runs `./plugins.sh --update` in the background every seven days and retries failures after 24 hours. A file lock prevents parallel automatic checks. Set `export DOTFILES_ZSH_AUTO_UPDATE=0` before starting Zsh to opt out. Read the shared log with `cat "${XDG_STATE_HOME:-$HOME/.local/state}/zsh/plugins.log"`. The manual flags `--update-zsh`, `--update-tmux` and `--update-yazi` bypass the timer and select one group.

Use the same plugin lists for installation and updates. Only fast-forward clean Zsh and tmux clones on the original default branch with the expected origin. Update installed Yazi packages, including the selected Catppuccin flavor, by ID with `ya pkg upgrade`. Honor `YAZI_CONFIG_HOME` and skip symlinks. Avoid `--discard` and bulk upgrades. Continue after individual failures and return a nonzero status so the scheduler retries. Run `sh tests/plugins.sh` to test with local Git remotes and a stub `ya`.

## First run and shortcuts

Open Zsh and run `nvim` once to bootstrap LazyVim. Review [config/git/config](config/git/config) before committing. Authenticate GitHub and Copilot locally.

In Zsh, `s` picks a session, `y` opens Yazi and `lg` opens LazyGit. In tmux, prefix + `s` opens the session picker and prefix + `Tab` extracts text from the pane.

## Verification

Run `./test.sh` from the repo root. It uses a temporary home for both platforms and covers conflict handling, repeated installs, backup restoration and files replaced after installation. The tests need Zsh, Starship, `curl` with parallel transfers, `tar`, `unzip` and access to GitHub. Install Lua and tmux to exercise their config checks.

[CI](.github/workflows/check.yml) runs the tests on macOS and Ubuntu. To reproduce the Ubuntu lint step, run

```sh
shellcheck -s sh ./*.sh tests/*.sh lib/*.sh macos/*.sh linux/*.sh bin/* macos/bin/* linux/bin/*
```
