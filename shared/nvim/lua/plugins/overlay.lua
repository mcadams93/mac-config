-- Platform overlay dispatcher
-- Mac: install script creates ~/.config/nvim-overlay/lua/plugins/mac_overlay.lua
-- Work: setup.d script creates ~/.config/nvim-overlay/lua/plugins/work_overlay.lua
local overlay_path = vim.fn.expand('~/.config/nvim-overlay')
if vim.uv.fs_stat(overlay_path) then
  vim.opt.runtimepath:prepend(overlay_path)
end

local function try(mod)
  local ok, m = pcall(require, mod)
  if ok then return m end
end

return try('plugins.mac_overlay') or try('plugins.work_overlay') or {}
