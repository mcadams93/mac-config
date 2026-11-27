local M = {}

M.setup = function()
  require('obsidian').setup({
    workspaces = {
      {
        name = "work",
        path = "~/obsidian/work",
      },
      {
        name = "private",
        path = "~/obsidian/private",
      },

    },
    ui = { enable = false },
    note_id_func = function(title)
      if title ~= nil and title ~= "" then
        return title
      end
      return tostring(os.time())
    end,
    completion = {
      -- Set to false to disable completion.
      nvim_cmp = true,
      -- Trigger completion at 2 chars.
      min_chars = 2,
    },
    picker = {
      name = "telescope.nvim",
      -- Optional, configure key mappings for the picker. These are the defaults.
      -- Not all pickers support all mappings.
      note_mappings = {
        -- Create a new note from your query.
        new = "<C-x>",
        -- Insert a link to the selected note.
        insert_link = "<C-l>",
      },
      tag_mappings = {
        -- Add tag(s) to current note.
        tag_note = "<C-x>",
        -- Insert a tag at the current location.
        insert_tag = "<C-l>",
      },
    },
    mappings = {
      ["<leader>nf"] = {
        action = function()
          return require("obsidian").util.gf_passthrough()
        end,
        opts = { noremap = false, expr = true, buffer = true, desc = 'Follow Link' },
      },
      ["<leader>nc"] = {
        action = function()
          return require("obsidian").util.toggle_checkbox()
        end,
        opts = { buffer = true, desc = 'Check Box' },
      },
      -- Smart action depending on context, either follow link or toggle checkbox.
      ["<leader>na"] = {
        action = function()
          return require("obsidian").util.smart_action()
        end,
        opts = { buffer = true, expr = true, desc = 'Smart Action' },
      }
    },
    follow_url_func = function(url)
      vim.fn.jobstart({ "open", url })
    end,
  })

  local map = require('util').map

  map('n', '<leader>nb', function() vim.cmd [[ObsidianBacklinks]] end, { expr = false, desc = 'Backlinks' })
  map('n', '<leader>nl', function() vim.cmd [[ObsidianLinks]] end, { expr = false, desc = 'Links' })
  map('n', '<leader>nr', function() vim.cmd [[ObsidianRename]] end, { expr = false, desc = 'Rename' })
  map('n', '<leader>ns', function() vim.cmd [[ObsidianSearch]] end, { expr = false, desc = 'Search' })
  map('n', '<leader>nn', function() vim.cmd [[ObsidianNew]] end, { expr = false, desc = 'New' })
  map('n', '<leader>nN', function() vim.cmd [[ObsidianNewFromTemplate]] end,
    { expr = false, desc = 'New From Template' })
  map('n', '<leader>nt', function() vim.cmd [[ObsidianTemplate]] end, { expr = false, desc = 'Insert Template' })
  map('n', '<leader>nT', function() vim.cmd [[ObsidianTags]] end, { expr = false, desc = 'Tags' })
  map('n', '<leader>nC', function() vim.cmd [[ObsidianTOC]] end, { expr = false, desc = 'Table Of Contents' })
  map('n', '<leader>nw', function() vim.cmd [[ObsidianWorkspace]] end, { expr = false, desc = 'Workspace' })
end

return M
