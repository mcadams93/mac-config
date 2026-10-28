vim.g.cpp_attributes_highlight = 1  -- Highlight C++11 attributes

vim.opt.list = true
vim.opt.listchars = {}
vim.opt.listchars:append { tab = '→ ' }  -- Display tab as right arrow
vim.opt.listchars:append { multispace = '⋅' }  -- Display multiple inner spaces as dots
vim.opt.listchars:append { leadmultispace = ' ' }  -- Display multiple inner spaces as dots
vim.opt.listchars:append { trail = '⋅' }  -- Display trailing spaces as dots
vim.opt.listchars:append { nbsp = '␣' }  -- Display non-breaking space as ␣
vim.opt.listchars:append { precedes = '←' }  -- Display left arrow if there is text preceding the first visible character
vim.opt.listchars:append { extends = '→' }  -- Display right arrow if line continues beyond the right of screen

local indent_blankline_present, indent_blankline = pcall(require, 'ibl')
if indent_blankline_present then
  indent_blankline.setup {
    indent = {
      char = '│',
    },
    scope = {
      enabled = true,
      char = '┃',
      show_start = false,
      show_end = false,
    }
  }
end

vim.api.nvim_create_autocmd('TextYankPost', {  -- Shortly highlight yanked text
  callback = function()
    local highlight_group =
        vim.fn['hlexists']('HighlightedyankRegion') > 0
        and 'HighlightedyankRegion'  -- use this group if it exists
        or 'Visual'                  -- else this

    vim.hl.on_yank {
      higroup = highlight_group,
      timeout = 400
    }
  end,
  desc = 'Highlight yanked text',
})

require('plugins/catppuccin')
vim.cmd.colorscheme "catppuccin-nvim"
