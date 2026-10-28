local M = {}

M.setup = function()
  require('gitsigns').setup {
    on_attach = function(bufnr)
      -- convenience function for setting keybindings
      local function map(mode, lhs, rhs, opts)
        local options = { noremap = true, silent = true }
        if opts then
          options = vim.tbl_extend('force', options, opts)
        end
        vim.keymap.set(mode, lhs, rhs, options)
      end

      local gs = package.loaded.gitsigns

      -- Navigation
      map('n', ']h', function()
        if vim.wo.diff then return ']h' end
        vim.schedule(function() gs.next_hunk() end)
        return '<Ignore>'
      end, { expr = true, desc = 'Git: Go to next hunk' })

      map('n', '[h', function()
        if vim.wo.diff then return '[h' end
        vim.schedule(function() gs.prev_hunk() end)
        return '<Ignore>'
      end, { expr = true, desc = 'Git: Go to previous hunk' })

      -- Actions an altered comment
      map({ 'n', 'v' }, '<leader>hs', ':Gitsigns stage_hunk<CR>', { desc = 'Git: Stage hunk' })
      map({ 'n', 'v' }, '<leader>hr', ':Gitsigns reset_hunk<CR>', { desc = 'Git: Reset hunk' })
      map('n', '<leader>hu', gs.undo_stage_hunk, { desc = 'Git: Undo stage hunk' })
      map('n', '<leader>hp', gs.preview_hunk, { desc = 'Git: Preview hunk' })
      map('n', '<leader>hS', gs.stage_buffer, { desc = 'Git: Stage buffer' })
      map('n', '<leader>hR', gs.reset_buffer, { desc = 'Git: Reset buffer' })
      map('n', '<leader>hb', function() gs.blame_line { full = true } end, { desc = 'Git: Blame line' })
      map('n', '<leader>htb', gs.toggle_current_line_blame, { desc = 'Git: Toggle current line blame' })
      map('n', '<leader>hd', gs.diffthis, { desc = 'Git: Diff this' })
      map('n', '<leader>hD', function() gs.diffthis('~') end, { desc = 'Git: Diff against HEAD' })
      map('n', '<leader>htd', gs.toggle_deleted, { desc = 'Git: Toggle deleted' })

      -- Text object
      map({ 'o', 'x' }, 'ih', ':<C-U>Gitsigns select_hunk<CR>')
    end
  }
end

return M
