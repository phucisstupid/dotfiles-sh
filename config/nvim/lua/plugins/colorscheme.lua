local path = (vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")) .. "/catppuccin/flavor"
local flavor = vim.fn.filereadable(path) == 1 and vim.fn.readfile(path)[1] or "mocha"

return {
  { "catppuccin/nvim", name = "catppuccin", opts = { flavour = flavor } },
  { "LazyVim/LazyVim", opts = { colorscheme = "catppuccin" } },
}
