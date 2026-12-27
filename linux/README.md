# Linux setup

Use a recent Hyprland with Lua configuration, the scrolling layout, and systemd user services. Install the following tools with your distribution’s package manager. Package names vary.

| Group | Tools |
| --- | --- |
| Shell | Zsh, Starship, curl, tar, unzip, Carapace, fzf, fd, ripgrep, eza, bat, btop, Fastfetch, zoxide, direnv, mise, pay-respects |
| Git and terminal | Git, GitHub CLI, git-delta, LazyGit, tmux, Ghostty, wl-clipboard |
| Editor | Neovim, C compiler, Node.js, npm, tree-sitter CLI, lua-language-server, Marksman, Pyright, Ruff, markdown-toc, markdownlint-cli2, Prettier, shfmt, StyLua |
| File manager | Yazi with `ya`, file, jq, 7-Zip, FFmpeg, ImageMagick, Poppler, resvg, Chafa |
| Desktop | Helium, Hyprland, XWayland, xdg-desktop-portal-hyprland, Ashell, Vicinae, hyprpolkitagent, Hyprlock, Hypridle, Hyprsunset |
| Services and shortcuts | D-Bus, xdg-utils, GSettings desktop schemas, brightnessctl, playerctl, grimblast, grim, slurp, libnotify, WirePlumber, PipeWire, udisks2, util-linux, udev, NetworkManager, power-profiles-daemon, UPower |
| Appearance | Maple Mono NF, Inter, Noto Color Emoji, Papirus-Dark icons |

The installer downloads the chosen Catppuccin themes, Mauve cursors and folder icons from GitHub. The folder icons use Papirus-Dark for the rest of the set.

## First session

Finish the [install steps](../README.md#install) first. If you want Zsh as your login shell, this checks that its path is listed in `/etc/shells` before switching.

```sh
grep -Fx "$(command -v zsh)" /etc/shells && chsh -s "$(command -v zsh)"
```

Reload the user services and check that your packages supplied all three units. If a unit is missing, install it before continuing. Check your distribution’s PAM setup for Hyprlock.

```sh
systemctl --user daemon-reload &&
  systemctl --user --no-pager cat hypridle.service hyprsunset.service hyprpolkitagent.service
```

Start Hyprland from your login screen, or run `start-hyprland` from a TTY. In a new terminal inside Hyprland, check the session and look for configuration errors.

```sh
systemctl --user --no-pager status dotfiles-sh-hyprland.target
hyprctl configerrors
```

The session starts Ashell, Vicinae and the removable-media automounter. To make Helium the default browser and apply the light or dark preference, icons and cursor, run the following command inside Hyprland. If your package uses a different desktop filename, set `HELIUM_DESKTOP` first. The keyboard shortcut needs `helium` on `PATH`.

```sh
"$HOME/dotfiles-sh/linux/defaults.sh"
```

To add Hypr Keybinds, Power Profile, VScrot and Wi-Fi Commander, run the following script. It uses npm to install and build a pinned revision of the [Vicinae extensions](https://github.com/vicinaehq/extensions). You can also use the [Vicinae store](https://docs.vicinae.com/install-extensions).

```sh
"$HOME/dotfiles-sh/linux/extensions.sh"
```

`Super+Enter` opens Ghostty, `Super+Shift+Enter` opens Helium, and `Super+Space` opens Vicinae. `Super+1` through `Super+9` select occupied workspaces in order. Idle timers dim after 150 seconds, lock after 5 minutes, turn the display off after 330 seconds, and suspend after 30 minutes. Test unlocking before relying on idle lock.

## Optional machine settings

The [system/](system/) examples mirror paths under `/etc`. The installer leaves them alone. Merge only the settings you want into your distribution’s configuration.

- `greetd/config.toml` uses tuigreet. Check the greeter account and Wayland session path for your distribution.
- `interception/udevmon.d/caps2esc.yaml` needs interception-tools, caps2esc, uinput, and udevmon. The graphical session already uses US Colemak-DH.
- The systemd drop-ins select Cloudflare for systemd-resolved and suspend on the power key. The BlueZ example enables experimental features and keeps Bluetooth off at startup.

Manage boot, disks, hardware, authentication, zram, and system daemons through the OS. After uninstalling the links, run `systemctl --user daemon-reload` again.
