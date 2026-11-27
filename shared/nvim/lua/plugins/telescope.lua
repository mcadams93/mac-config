local M = {}

local bind_keys = function()
  local map = require('util').map
  local builtin = require('telescope/builtin')

  map('n', '<leader>ff', builtin.find_files, { desc = 'Telescope: Find files in working directory' })
  map('n', '<leader>fg', builtin.live_grep, { desc = 'Telescope: Regex search (grep) in working directory' })
  map('n', '<leader>fb', builtin.buffers, { desc = 'Telescope: Go to buffer' })
  map('n', '<leader>fr', builtin.registers, { desc = 'Telescope: Paste registers' })
  map('n', '<leader>fc', function() builtin.quickfix { show_line = false } end, { desc = 'Telescope: Go to element in quickfix list' })

  local pickers = require('plugins/telescope_pickers')
  map('n', '<leader>fD', pickers.diagnostics, { desc = 'Telescope: Go to diagnostics (all buffers)' })
  map('n', '<leader>fd', function() pickers.diagnostics { bufnr = 0 } end, { desc = 'Telescope: Go to diagnostics (current buffer)' })
  map('n', '<leader>ft', pickers.treesitter, { desc = 'Telescope: Find document symbol (Treesitter)' })

  local goto_tag_picker = require('plugins/telescope_go_to_tag').goto_tag_picker
  map('n', '<leader>g]', goto_tag_picker, { desc = 'Telescope: Go to definition (Tags)' })
end

-- clear prompt string if not empty, close picker otherwise
local clear_prompt_or_close = function(prompt_bufnr)
  -- for utility functions
  local action_state = require 'telescope.actions.state'
  local actions = require 'telescope.actions'

  local current_picker = action_state.get_current_picker(prompt_bufnr)
  if current_picker:_get_prompt() == '' then
    actions.close(prompt_bufnr)
  else
    current_picker:reset_prompt()
  end
end

M.setup = function()
  require('telescope').setup {
    extensions = {
      fzf = {
        fuzzy = true,                    -- false will only do exact matching
        override_generic_sorter = true,  -- override the generic sorter
        override_file_sorter = true,     -- override the file sorter
        case_mode = 'smart_case',        -- or "ignore_case" or "respect_case"
        -- the default case_mode is "smart_case"
      },
      dap = {
        overwrite_pick_one = false,
      }
    },
    defaults = {
      prompt_prefix = '   ',
      selection_caret = '▌ ',
      multi_icon = ' ┃',
      path_display = { 'filename_first', 'truncate' },
      mappings = {
        n = {
          ['%'] = 'toggle_all',
          ['<S-Cr>'] = 'select_drop',
        },
        i = {
          ['<C-s>'] = 'toggle_all',
          ['<C-c>'] = clear_prompt_or_close,
          -- In iTerm: Settings > Keys > + > Send Escape Sequence : [13;2u
          ['<S-Cr>'] = 'select_drop',
        },
      },
      vimgrep_arguments = {
        'rg',
        '--color=never',
        '--no-heading',
        '--with-filename',
        '--line-number',
        '--column',
        '--smart-case',
      },
    },
    pickers = {
      buffers = {
        mappings = {
          n = {
            ['d'] = 'delete_buffer',
          },
          i = {
            ['<C-d>'] = 'delete_buffer',
          }
        }
      },
      find_files = {
        find_command = {
          'rg',
          -- comment in if you want to ignore .gitignore
          -- '--no-ignore-vcs',
          '--files',
          '--iglob', '!.git',
        }
      }
    }
  }

  require('telescope').load_extension('fzf')
  --require('telescope').load_extension('dap')

  bind_keys()
end

return M
