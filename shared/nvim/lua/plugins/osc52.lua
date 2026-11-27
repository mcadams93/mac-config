local M = {}

M.setup = function()
  require('osc52').setup {
    max_length = 0,           -- Maximum length of selection (0 for no limit)
    silent = false,           -- Disable message on successful copy
    trim = false,             -- Trim surrounding whitespaces before copy
    tmux_passthrough = true,  -- Use tmux passthrough (requires tmux: set -g allow-passthrough on)
  }

  local map = require('util').map

  map('n', '<leader>y', require('osc52').copy_operator, { expr = true, desc = 'Yank into system clipboard (osc52)' })
  map('n', '<leader>yy', '<leader>y_', { remap = true, desc = 'Yank line into system clipboard (osc52)' })
  map('n', '<leader>Y', '<leader>y$', { remap = true, desc = 'Yank to end of line into system clipboard (osc52)' })
  map('v', '<leader>y', require('osc52').copy_visual, { desc = 'Yank into system clipboard (osc52)' })
end

return M
