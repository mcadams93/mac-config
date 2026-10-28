local M = {}

M.setup = function()
  require('luasnip.loaders.from_vscode').lazy_load {}
  require('luasnip.loaders.from_lua').load({ paths = vim.fn.stdpath('config') .. '/snippets' })

  local luasnip = require('luasnip')
  local types = require('luasnip.util.types')

  luasnip.config.set_config {
    update_events = { 'TextChanged', 'TextChangedI', 'InsertLeave', },
    region_check_events = { 'InsertLeave', },
    delete_check_events = { 'InsertLeave', 'TextChanged' },

    -- Select code in visual mode; hint Ctrl+s to store selection as TM_SELECTED_TEXT
    store_selection_keys = '<Tab>',
    ext_opts = {
      [types.choiceNode] = {
        unvisited = {
          virt_text = { { ' ', 'Comment' } },
          virt_text_pos = 'inline',
        },
      },
      [types.exitNode] = {
        unvisited = {
          virt_text = { { ' ', 'Comment' } },
          virt_text_pos = 'inline',
        },
      }
    }
  }

  vim.keymap.set({ 'i', 's' }, '<C-l>', function()
    if luasnip.choice_active() then
      require('luasnip.extras.select_choice')()
    end
  end)
end

return M
