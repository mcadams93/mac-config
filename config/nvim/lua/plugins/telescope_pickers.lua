local dropdown_theme = require('plugins/telescope_dropdown_theme')

local M = {}

-- Invoke a picker with a specified theme
local invoke_with_theme = function(picker, theme)
  return function(opts)
    opts = vim.tbl_deep_extend('keep', theme, opts or {})
    picker(opts)
  end
end

local builtin = require('telescope/builtin')

M.lsp_document_symbols = invoke_with_theme(builtin.lsp_document_symbols, dropdown_theme.get_dropdown_base { path_display = 'hidden' })
M.lsp_dynamic_workspace_symbols = invoke_with_theme(builtin.lsp_dynamic_workspace_symbols, dropdown_theme.get_dropdown_base {
  symbol_width = 50,
  fname_width = 50,
  path_display = dropdown_theme.display_relative_truncated_path
})

M.lsp_references = invoke_with_theme(builtin.lsp_references,
  dropdown_theme.get_dropdown_base { show_line = false, include_declaration = false, include_current_line = true, jump_type = 'never' })
M.lsp_definitions = invoke_with_theme(builtin.lsp_definitions, dropdown_theme.get_dropdown_base { show_line = false, reuse_win = true })
M.lsp_type_definitions = invoke_with_theme(builtin.lsp_type_definitions,
  dropdown_theme.get_dropdown_base { show_line = false, reuse_win = true })
M.lsp_implementations = invoke_with_theme(builtin.lsp_implementations,
  dropdown_theme.get_dropdown_base { show_line = false, reuse_win = true })
M.diagnostics = invoke_with_theme(builtin.diagnostics, dropdown_theme.get_dropdown_base {})
M.treesitter = invoke_with_theme(builtin.treesitter, dropdown_theme.get_dropdown_base {
  show_line = false,
  ignore_symbols = { 'var', 'parameter', },
})

return M
