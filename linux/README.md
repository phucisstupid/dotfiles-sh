# Linux setup

Use a recent Hyprland with Lua configuration, the scrolling layout, and systemd user services. Install the following tools with your distribution’s package manager. Package names vary.

| Group | Tools |
| --- | --- |
| Shell | Zsh, Starship, Carapace, fzf, fd, ripgrep, eza, bat, btop, Fastfetch, zoxide, direnv, mise, pay-respects |
| Git and terminal | Git, GitHub CLI, git-delta, LazyGit, tmux, Ghostty, wl-clipboard |
| Editor | Neovim, C compiler, Node.js, npm, tree-sitter CLI, lua-language-server, Marksman, Pyright, Ruff, markdown-toc, markdownlint-cli2, Prettier, shfmt, StyLua |
| File manager | Yazi with `ya`, file, jq, 7-Zip, FFmpeg, ImageMagick, Poppler, resvg, Chafa |
| Desktop | Helium, Hyprland, XWayland, xdg-desktop-portal-hyprland, Ashell, Vicinae, hyprpolkitagent, Hyprlock, Hypridle, Hyprsunset |
| Services and shortcuts | D-Bus, xdg-utils, GSettings desktop schemas, brightnessctl, playerctl, grimblast, grim, slurp, libnotify, WirePlumber, PipeWire, udisks2, util-linux, udev, NetworkManager, power-profiles-daemon, UPower |
| Appearance | Maple Mono NF, Inter, Noto Color Emoji, Catppuccin Mocha Mauve cursors, Papirus-Dark icons |

## First session

1. Follow the [install steps](../README.md) from the repository root. If the path to Zsh appears in `/etc/shells`, use `chsh -s "$(command -v zsh)"` to make it the login shell.
2. Run `systemctl --user daemon-reload`. Check `systemctl --user cat hypridle.service hyprsunset.service hyprpolkitagent.service` for the units supplied by your packages. Ensure your distribution has configured PAM for Hyprlock.
3. Start a regular `start-hyprland` session. Hyprland imports the Wayland environment and starts `dotfiles-sh-hyprland.target`, including Ashell, Vicinae, and the removable-media automounter. Check `systemctl --user status dotfiles-sh-hyprland.target` and `hyprctl configerrors`.
4. Run `./linux/defaults.sh` inside the session to choose Helium for web links and set the dark appearance and cursor. If Helium’s desktop file has a different name, set `HELIUM_DESKTOP` to that filename first. The shortcut expects `helium` on `PATH`.
5. Run `./linux/extensions.sh` to fetch and build Hypr Keybinds, Power Profile, VScrot, and Wi-Fi Commander from a pinned [Vicinae extensions](https://github.com/vicinaehq/extensions) revision. This runs npm install and build scripts. The [Vicinae store](https://docs.vicinae.com/install-extensions) also offers extension installation.

`Super+Enter` opens Ghostty, `Super+Shift+Enter` opens Helium, and `Super+Space` opens Vicinae. `Super+1` through `Super+9` select occupied workspaces in order. Idle timers dim after 150 seconds, lock after 5 minutes, turn the display off after 330 seconds, and suspend after 30 minutes. Test unlocking before relying on idle lock.

## Optional machine settings

The [system/](system/) examples mirror paths under `/etc`. The installer leaves them alone. Merge only the settings you want into your distribution’s configuration.

- `greetd/config.toml` uses tuigreet. Check the greeter account and Wayland session path for your distribution.
- `interception/udevmon.d/caps2esc.yaml` needs interception-tools, caps2esc, uinput, and udevmon. The graphical session already uses US Colemak-DH.
- The systemd drop-ins select Cloudflare for systemd-resolved and suspend on the power key. The BlueZ example enables experimental features and keeps Bluetooth off at startup.

Manage boot, disks, hardware, authentication, zram, and system daemons through the OS. After uninstalling the links, run `systemctl --user daemon-reload` again.
