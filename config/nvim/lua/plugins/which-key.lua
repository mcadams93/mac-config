local M = {}

M.setup = function()
  local wk = require('which-key')

  wk.setup {
    layout = {
      height = { min = 4, max = 25 },  -- min and max height of the columns
      width = { min = 40, max = 100 },
    },
    preset = 'helix',
    win = {
      width = 80,
    },
    plugins = {
      marks = false,      -- disable list of marks on ' and `
      registers = false,  -- disable list of registers on " in normal mode and <C-r> in insert mode
    },
    icons = {
      rules = false,
    },
    sort = { 'group', 'order', 'alphanum', 'manual' },
  }

  wk.add {
    { '<leader>h',  group = 'git' },
    { '<leader>ht', group = 'toggle' },
    { '<leader>f',  group = 'find' },
    { '<leader>w',  group = 'lsp workspace' },
    { '<leader>c',  group = 'lsp action' },
    { '<leader>g',  group = 'goto' },
    { '<leader>p',  group = 'PR' },
    { '<leader>pr', group = 'PR Comments' },
    { '<leader>n', group = 'Notes/Obsidian' },
  }
end

return M
