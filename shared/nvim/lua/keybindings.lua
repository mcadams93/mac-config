local map = require('util').map

-- Change leader key to space
vim.g.mapleader = ' '

-- Map <Esc> to jk
vim.keymap.set('i', 'jk', '<Esc>', { desc = 'Exit insert mode' })
vim.keymap.set('n', '<C-c>', '<Esc>', { desc = 'Cancel' })
vim.keymap.set('n', '<leader><leader>', '<C-^>', { desc = 'Alternate file' })

map('n', '<leader><BS>', ':nohl<CR>', { desc = 'Clear search highlghting' })

map('n', '<C-e>', '3<C-e>', { desc = 'Scroll down by 3 lines' })
map('n', '<C-y>', '3<C-y>', { desc = 'Scroll up by 3 lines' })

