local map = require('util').map

-- Change leader key to space
vim.g.mapleader = ' '

-- Map <Esc> to jk
map('n', '<leader><BS>', ':nohl<CR>', { desc = 'Clear search highlghting' })

map('n', '<C-e>', '3<C-e>', { desc = 'Scroll down by 3 lines' })
map('n', '<C-y>', '3<C-y>', { desc = 'Scroll up by 3 lines' })

