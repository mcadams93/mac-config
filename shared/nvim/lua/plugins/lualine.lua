local M = {}

M.setup = function()
  -- Use gitsigns as a diff source to circumvent issue if too many files open
  -- https://github.com/nvim-lualine/lualine.nvim/issues/699
  local function diff_source()
    local gitsigns = vim.b.gitsigns_status_dict
    if gitsigns then
      return {
        added = gitsigns.added,
        modified = gitsigns.changed,
        removed = gitsigns.removed
      }
    end
  end

  require('lualine').setup {
    options = {
      icons_enabled = true,
      theme = 'auto',
      component_separators = {},
      section_separators = {},
      disabled_filetypes = {
        statusline = {},
        winbar = {},
      },
      ignore_focus = {},
      always_divide_middle = true,
      globalstatus = true,
      refresh = {
        statusline = 100,
      }
    },
    sections = {
      lualine_a = { { 'mode', icon = '' } },
      lualine_b = {
        { 'branch', icon = '' },
        { 'diff', source = diff_source },
      },
      lualine_c = {
        { 'diagnostics', symbols = { error = ' ', warn = ' ', info = ' ', hint = '' }, },
        'filename'
      },
      lualine_y = {},
      lualine_x = { 'fileformat', 'encoding', 'filetype' },
      lualine_z = { { 'selectioncount', separator = '│' }, { 'searchcount', separator = '│' }, 'location' }
    },
    inactive_sections = {
      lualine_a = { 'mode' },
      lualine_b = {},
      lualine_c = { 'filename' },
      lualine_x = { { 'location' } },
      lualine_y = {},
      lualine_z = {}
    },
    tabline = {},
  }
end

return M
