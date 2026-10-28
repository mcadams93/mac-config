local map = require('util').map

-- Terminal window keybindings
map('t', '<C-w>j', '<C-\\><C-n><C-w>j', { desc = 'Go to the down window' })
map('t', '<C-w>k', '<C-\\><C-n><C-w>k', { desc = 'Go to the up window' })
map('t', '<C-w>l', '<C-\\><C-n><C-w>l', { desc = 'Go to the right window' })
map('t', '<C-w>h', '<C-\\><C-n><C-w>h', { desc = 'Go to the left window' })
map('t', '<C-w>c', '<C-\\><C-n><C-w>c', { desc = 'Close a window' })

-- Do not show line numbers and invisible characters in terminal
local augroup = vim.api.nvim_create_augroup('TerminalEmulator', { clear = true })
vim.api.nvim_create_autocmd({ 'TermOpen' }, {
  group = augroup,
  callback = function()
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
    vim.opt_local.listchars = {}
  end
})

