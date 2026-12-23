local function send_shortcut_once(mods, key)
  return function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))

    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

local function active_window_is_terminal()
  local window = hl.get_active_window()
  for _, tag in ipairs(window and window.tags or {}) do
    if tag:gsub("%*$", "") == "terminal" then
      return true
    end
  end

  return false
end

local function terminal_aware_shortcut(key)
  return function()
    local mods = active_window_is_terminal() and "CTRL SHIFT" or "CTRL"
    send_shortcut_once(mods, key)()
  end
end

local function niri_workspace_target(n)
  local ids = {}
  for _, ws in ipairs(hl.get_workspaces() or {}) do
    if ws.id and ws.id > 0 then
      local wins = hl.get_workspace_windows(ws)
      if wins and #wins > 0 then
        table.insert(ids, ws.id)
      end
    end
  end
  table.sort(ids)
  if n <= #ids then
    return ids[n]
  end
  return (ids[#ids] or 0) + 1
end

local function focus_niri_workspace(n)
  return function()
    hl.dispatch(hl.dsp.focus({ workspace = niri_workspace_target(n) }))
  end
end

local function move_to_niri_workspace(n)
  return function()
    hl.dispatch(hl.dsp.window.move({ workspace = niri_workspace_target(n), follow = true }))
  end
end

local function focus_edge_column(direction)
  return function()
    local workspace = hl.get_active_special_workspace() or hl.get_active_workspace()
    if not workspace then
      return
    end

    local target, edge
    for _, window in ipairs(hl.get_workspace_windows(workspace)) do
      local layout = window.layout
      local column = layout and layout.column
      if column and not window.hidden then
        local index = direction * column.index
        if not edge or index > edge or (index == edge and window.active) then
          target, edge = window, index
        end
      end
    end

    if target then
      hl.dispatch(hl.dsp.focus({ window = target }))
    end
  end
end

local dsp = hl.dsp
local locked = { locked = true }
local repeating = { repeating = true }
local locked_repeating = { locked = true, repeating = true }

local function super(key, action, flags)
  hl.bind("SUPER + " .. key, action, flags or {})
end

super("Return", dsp.exec_cmd("ghostty"))
super("SHIFT + Return", dsp.exec_cmd("helium"))
super("Space", dsp.exec_cmd("vicinae toggle"))
super("CTRL + V", dsp.exec_cmd("vicinae deeplink vicinae://launch/clipboard/history"))
hl.bind("Print", dsp.exec_cmd("grimblast --notify copy area"))
hl.bind("SHIFT + Print", dsp.exec_cmd("grimblast --notify copy output"))

-- Ghostty needs Ctrl+Shift for the same actions that take Ctrl elsewhere.
for _, key in ipairs({ "C", "V", "T", "N", "W" }) do
  super(key, terminal_aware_shortcut(key))
end
for _, key in ipairs({ "A", "X", "Z" }) do
  super(key, send_shortcut_once("CTRL", key))
end
super("SHIFT + Z", send_shortcut_once("CTRL SHIFT", "Z"))
super("Q", dsp.window.close())

hl.bind("XF86AudioRaiseVolume", dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+ -l 1.0"), locked_repeating)
hl.bind("XF86AudioLowerVolume", dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), locked_repeating)
hl.bind("XF86AudioMute", dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), locked)
hl.bind("XF86AudioMicMute", dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), locked)
hl.bind("XF86AudioPlay", dsp.exec_cmd("playerctl play-pause"), locked)
hl.bind("XF86AudioStop", dsp.exec_cmd("playerctl stop"), locked)
hl.bind("XF86AudioPrev", dsp.exec_cmd("playerctl previous"), locked)
hl.bind("XF86AudioNext", dsp.exec_cmd("playerctl next"), locked)
super("XF86AudioNext", dsp.exec_cmd("playerctl position 5+"))
hl.bind("XF86MonBrightnessUp", dsp.exec_cmd("brightnessctl --class=backlight set +5%"), locked_repeating)
hl.bind("XF86MonBrightnessDown", dsp.exec_cmd("brightnessctl --class=backlight set 5%-"), locked_repeating)

for key, dir in pairs({ H = "l", J = "d", K = "u", L = "r" }) do
  super(key, dsp.layout("focus " .. dir))
  super("CTRL + " .. key, dsp.focus({ monitor = dir }))
  super("SHIFT + CTRL + " .. key, dsp.window.move({ monitor = dir, follow = true }))
end
super("SHIFT + H", dsp.layout("swapcol l"))
super("SHIFT + J", dsp.window.move({ direction = "down" }))
super("SHIFT + K", dsp.window.move({ direction = "up" }))
super("SHIFT + L", dsp.layout("swapcol r"))
super("Home", focus_edge_column(-1))
super("End", focus_edge_column(1))

for i = 1, 9 do
  super(tostring(i), focus_niri_workspace(i))
  super("SHIFT + " .. i, move_to_niri_workspace(i))
end
super("U", dsp.focus({ workspace = "e+1" }))
super("I", dsp.focus({ workspace = "e-1" }))
super("SHIFT + U", dsp.window.move({ workspace = "e+1", follow = true }))
super("SHIFT + I", dsp.window.move({ workspace = "e-1", follow = true }))
super("Tab", dsp.focus({ workspace = "previous" }))

super("BracketLeft", dsp.layout("consume_or_expel prev"))
super("BracketRight", dsp.layout("consume_or_expel next"))
super("Comma", dsp.layout("consume"))
super("Period", dsp.layout("promote"))
super("R", dsp.layout("colresize +conf"))
super("SHIFT + R", dsp.layout("colresize -conf"))
super("F", dsp.layout("colresize 1.0"))
super("SHIFT + F", dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
super("CTRL + C", dsp.layout("fit active"))
super("SHIFT + C", dsp.layout("fit visible"))
super("Minus", dsp.layout("colresize -0.1"), repeating)
super("Equal", dsp.layout("colresize +0.1"), repeating)
super("SHIFT + Minus", dsp.window.resize({ x = 0, y = -100, relative = true }), repeating)
super("SHIFT + Equal", dsp.window.resize({ x = 0, y = 100, relative = true }), repeating)

super("SHIFT + E", dsp.exit())
hl.bind("CTRL + ALT + Delete", dsp.exit())
super("SHIFT + P", dsp.dpms({ action = "toggle" }), locked)
