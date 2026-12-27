-- Exercise the bindings without starting a compositor or running commands.
local bindings, timers, actions = {}, {}, {}
local windows = {
  { layout = { column = { index = 4 } } },
  { layout = { column = { index = 2 } } },
  { layout = { column = { index = 1 } }, hidden = true },
}
local function action(arg)
  return arg or {}
end
local dsp = setmetatable({ window = setmetatable({}, { __index = function() return action end }) },
  { __index = function() return action end })

hl = {
  env = function() end,
  on = function() end,
  config = function(c)
    assert(c.input.kb_variant == "colemak_dh")
    assert(c.general.layout == "scrolling")
    assert(c.general["col.active_border"] == "rgb(cba6f7)")
    assert(c.general["col.inactive_border"] == "rgb(313244)")
    assert(c.misc.background_color == "rgb(1e1e2e)")
  end,
  window_rule = function() end,
  bind = function(key, fn)
    assert(not bindings[key], "Duplicate binding " .. key)
    bindings[key] = fn
  end,
  dsp = dsp,
  dispatch = function(a) table.insert(actions, a) end,
  timer = function(fn) table.insert(timers, fn) end,
  get_active_window = function() return windows[1] end,
  get_active_special_workspace = function() return nil end,
  get_active_workspace = function() return { id = 2 } end,
  get_workspaces = function() return { { id = 7 }, { id = -1 }, { id = 2 }, { id = 5 } } end,
  get_workspace_windows = function(ws) return ws.id == 5 and {} or windows end,
}

local hypr = assert(os.getenv("XDG_CONFIG_HOME")) .. "/hypr/"
package.path = hypr .. "?.lua;" .. package.path
dofile(hypr .. "hyprland.lua")
local count = 0
for _ in pairs(bindings) do count = count + 1 end
assert(count == 85, count)
assert(bindings["SUPER + Return"] == "ghostty")
assert(bindings["SUPER + SHIFT + Return"] == "helium")

local function press(key)
  bindings["SUPER + " .. key]()
  return actions[#actions]
end

assert(press("1").workspace == 2)
assert(press("2").workspace == 7)
assert(press("SHIFT + 9").workspace == 8)
assert(press("Home").window == windows[2])
assert(press("End").window == windows[1])
assert(press("C").mods == "CTRL")
windows[1].tags = { "terminal*" }
assert(press("C").mods == "CTRL SHIFT")
assert(actions[#actions].state == "down")
timers[#timers]()
assert(actions[#actions].state == "up")
