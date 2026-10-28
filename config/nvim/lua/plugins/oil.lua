local M = {}

local find_files_in_dir = function()
  local Path = require('plenary.path')
  local oil = require('oil')
  local current_dir = oil.get_current_dir()
  local relative_current_dir = Path:new(current_dir):make_relative(vim.fn.getcwd())

  require('telescope.builtin').find_files { cwd = current_dir, prompt_title = 'Find Files (' .. relative_current_dir .. ')' }
end

local live_grep_in_dir = function()
  local Path = require('plenary.path')
  local oil = require('oil')
  local current_dir = oil.get_current_dir()
  local relative_current_dir = Path:new(current_dir):make_relative(vim.fn.getcwd())

  require('telescope.builtin').live_grep { cwd = current_dir, prompt_title = 'Live Grep (' .. relative_current_dir .. ')' }
end

M.setup = function()
  require('oil').setup({
    keymaps = {
      ['<leader>fF'] = { callback = find_files_in_dir, desc = 'Telescope: Find files in current directory' },
      ['<leader>fG'] = { callback = live_grep_in_dir, desc = 'Telescope: Regex search (grep) in current directory' },
    },
    use_default_keymaps = true,
    view_options = {
      show_hidden = true,
      is_always_hidden = function(name, _)
        return name == "node_modules" or name == ".git"
      end,
    },
  })

  vim.keymap.set('n', '-', '<CMD>Oil<CR>', { desc = 'Open parent directory' })
end

return M
