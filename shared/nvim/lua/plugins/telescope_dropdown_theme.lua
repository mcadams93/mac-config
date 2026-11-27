local truncate = require('plenary.strings').truncate
local Path = require('plenary.path')

local M = {}

M.get_dropdown_base = function(opts)
  local base_theme = require('telescope/themes').get_dropdown({
    results_height = 20,
    symbol_width = 80,
    layout_config = {
      width = function(_, max_columns, _)
        return math.min(max_columns, 120)
      end
    },
  })

  return vim.tbl_deep_extend('force', base_theme, opts or {})
end

M.display_relative_truncated_path = function(opts, path)
  local cwd = vim.loop.cwd()
  local relative_path = Path:new(path):make_relative(cwd)
  local suffix = vim.F.if_nil(opts.path_truncate_suffix, 2)
  vim.notify(vim.inspect(opts.fname_width))
  local length = vim.F.if_nil(opts.fname_width, 30) - suffix
  return truncate(relative_path, length, nil, -1)
end

return M
