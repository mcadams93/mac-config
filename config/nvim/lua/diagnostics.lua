-- global diagnostic options
vim.diagnostic.config {
  virtual_text = false,  -- disable inline diagnostics
  signs = true,
  underline = true,
  update_in_insert = false,
  severity_sort = false,
}

-- Change diagnostic symbols in sign column
vim.diagnostic.config({
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = ' ',
      [vim.diagnostic.severity.WARN] = ' ',
      [vim.diagnostic.severity.HINT] = ' ',
      [vim.diagnostic.severity.INFO] = ' ',
    }
  }
})

local float_opts = {
  focusable = false,
  close_events = { 'BufLeave', 'CursorMoved', 'InsertEnter', 'FocusLost' },
  border = 'rounded',
  source = 'always',
  prefix = ' ',
  scope = 'cursor',
}

-- Show diagnostics in floating window on hover
vim.api.nvim_create_autocmd('CursorHold', {
  -- buffer = bufnr,
  callback = function()
    vim.diagnostic.open_float(nil, float_opts)
  end
})

-- Convenience function for setting keybindings
local function map(mode, lhs, rhs, opts)
  local options = { noremap = true, silent = true }
  if opts then
    options = vim.tbl_extend('force', options, opts)
  end
  vim.keymap.set(mode, lhs, rhs, options)
end

-- Keybindings
map('n', '[d', function() vim.diagnostic.jump { count = -1, float = float_opts } end, { desc = 'Go to next diagnostic' })
map('n', ']d', function() vim.diagnostic.jump { count = 1, float = float_opts } end, { desc = 'Go to previous diagnostic' })
