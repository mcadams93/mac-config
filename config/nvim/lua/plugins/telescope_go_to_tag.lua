local dropdown_theme = require('plugins/telescope_dropdown_theme')
local pickers = require('telescope.pickers')
local finders = require('telescope.finders')
local actions = require('telescope.actions')
local action_state = require('telescope.actions.state')
local conf = require('telescope.config').values
local previewers = require 'telescope.previewers'
local entry_display = require 'telescope.pickers.entry_display'
local utils = require 'telescope.utils'

local M = {}

M.goto_tag_picker = function(opts)
  opts = vim.tbl_deep_extend('keep', dropdown_theme.get_dropdown_base {}, opts or {})

  -- Get the word under the cursor
  local word = vim.fn.expand('<cword>')

  print(word)

  -- Find all matching tags
  local tags = vim.fn.taglist('\\<' .. word .. '\\>')
  if not tags or #tags == 0 then
    vim.notify('No tags found for: ' .. word, vim.log.levels.INFO)
    return
  end

  local display_items = {
    { remaining = true },  -- filename
  }

  local displayer = entry_display.create {
    separator = ' │ ',
    items = display_items,
  }

  local make_display = function(entry)
    local display_path, path_style = utils.transform_path(opts, entry.filename)

    return displayer {
      {
        display_path,
        function()
          return path_style
        end,
      },
    }
  end

  local jump_to_tag = function()
    local selection = action_state.get_selected_entry()
    if selection and selection.value then
      if string.find(selection.value.cmd, '^/') then
        -- w: wrap at end of file
        vim.fn.search(selection.value.cmd:sub(2, -2), 'w')
      else
        vim.cmd(selection.value.cmd)
      end

      -- c: accept match at cursor position
      vim.fn.search(word, 'c', vim.api.nvim_get_current_line())
    end
  end

  pickers.new(opts, {
    prompt_title = 'Go To Definition (Tags)',
    finder = finders.new_table {
      results = tags,
      entry_maker = function(entry)
        local scode = nil
        -- Is search command
        if string.find(entry.cmd, '^/.*/$') then
          scode = entry.cmd:sub(2, -2)
        end
        return {
          value = entry,
          display = make_display,
          ordinal = entry.name .. ' ' .. entry.filename,
          filename = entry.filename,
          scode = scode
        }
      end,
    },
    sorter = conf.generic_sorter({}),
    previewer = previewers.ctags.new({}),
    attach_mappings = function()
      actions.select_default:enhance({
        post = jump_to_tag
      })
      actions.select_horizontal:enhance({
        post = jump_to_tag
      })
      actions.select_vertical:enhance({
        post = jump_to_tag
      })
      actions.select_tab:enhance({
        post = jump_to_tag
      })
      actions.select_drop:enhance({
        post = jump_to_tag
      })
      actions.select_tab_drop:enhance({
        post = jump_to_tag
      })
      return true
    end,
  }):find()
end

return M
