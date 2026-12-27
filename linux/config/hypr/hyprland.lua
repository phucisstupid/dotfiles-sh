local colors = require("themes.catppuccin-mocha")
local cursor = "catppuccin-mocha-mauve-cursors"
hl.env("XCURSOR_THEME", cursor)
hl.env("HYPRCURSOR_THEME", cursor)
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("TERMINAL", "ghostty")
hl.env("BROWSER", "helium")
hl.env("EDITOR", "nvim")
hl.env("VISUAL", "nvim")
hl.env("PATH", os.getenv("HOME") .. "/.local/bin:" .. os.getenv("PATH"))

hl.config({
  general = {
    layout = "scrolling",
    gaps_in = 0,
    gaps_out = 0,
    ["col.active_border"] = colors.mauve,
    ["col.inactive_border"] = colors.surface0,
  },
  decoration = { shadow = { enabled = false } },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    focus_on_activate = true,
    background_color = colors.base,
  },
  input = {
    kb_layout = "us",
    kb_variant = "colemak_dh",
    touchpad = { natural_scroll = true },
  },
  xwayland = { force_zero_scaling = true },
  scrolling = {
    focus_fit_method = 1,
    explicit_column_widths = "0.33333, 0.5, 0.66667",
    wrap_focus = false,
    wrap_swapcol = false,
  },
})

hl.window_rule({
  match = { class = [[(Alacritty|kitty|com.mitchellh.ghostty|foot|org\.codeberg\.dnkl\.foot|wezterm)]] },
  tag = "+terminal",
})
hl.window_rule({
  name = "suppress-maximize-events",
  match = { class = ".*" },
  suppress_event = "maximize",
})
hl.window_rule({
  name = "fix-xwayland-drags",
  match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
  no_focus = true,
})
hl.window_rule({
  name = "picture-in-picture",
  match = { title = "^Picture[- ]in[- ][Pp]icture$" },
  float = true,
  pin = true,
})

hl.on("hyprland.start", function()
  hl.exec_cmd("dbus-update-activation-environment --systemd DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE"
    .. " XDG_CURRENT_DESKTOP XDG_SESSION_TYPE PATH BROWSER TERMINAL EDITOR VISUAL"
    .. " HYPRCURSOR_THEME HYPRCURSOR_SIZE XCURSOR_THEME XCURSOR_SIZE"
    .. " && systemctl --user start dotfiles-sh-hyprland.target")
end)
hl.on("hyprland.shutdown", function()
  os.execute("systemctl --user stop dotfiles-sh-hyprland.target")
end)

require("bindings")
