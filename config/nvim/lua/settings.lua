-- Open the docs for any of these options by typing `:help <option_name><Enter>`
-- For example, `:help cursorline<Enter>`

-- Display
vim.o.background = 'dark'      -- Tell vim what the background color looks like
vim.o.cursorline = true        -- Enable highlighting of the current line
vim.o.laststatus = 0           -- Always display the status line
vim.o.number = true            -- Enable absolute line numbers
vim.o.relativenumber = true    -- Enable relative line numbers
vim.o.ruler = true             -- Show the cursor position all the time
vim.o.showmode = false         -- We don't need to see things like -- INSERT -- anymore
vim.o.wrap = false             -- Display long lines as just one line
vim.o.scrolloff = 3            -- Keep atleast 3 lines above and below cursor
vim.o.signcolumn = 'auto:4'    -- Display at most 4 sign columns
vim.o.showcmd = false          -- Remove the selection count from the command line; this is shown in the status bar
vim.opt.shortmess:append('S')  -- Remove search count from command line; this is shown in the status bar

vim.opt.guicursor = {
  'n-v-sm:block',                                       -- Set cursor to block for normal-like modes
  'i-ci-ve:ver25-blinkwait700-blinkoff400-blinkon250',  -- Set cursor to vertical line for insert-like modes
  'r-c-cr-o:hor20'                                      -- Set cursor to underline for replace-like modes
}

-- Encoding
vim.o.encoding = 'utf-8'      -- The encoding displayed
vim.o.fileencoding = 'utf-8'  -- The encoding written to file

-- Indentation
vim.o.autoindent = true                    -- Good auto indent
vim.o.expandtab = true                     -- Converts tabs to spaces
vim.o.shiftwidth = 2                       -- Change the number of space characters inserted for indentation
vim.o.smartindent = true                   -- Makes indenting smart
vim.opt.cinoptions:append { 'g1', 'N-s' }  -- C++ specific indentation options
vim.o.smarttab = true                      -- Makes tabbing smarter will; realize you have 2 vs 4
vim.o.tabstop = 2                          -- Insert 2 spaces for a tab

-- Buffers, windows and tabs
vim.o.hidden = true      -- Required to keep multiple buffers open
vim.o.showtabline = 1    -- Always show tabs
vim.o.splitbelow = true  -- Horizontal splits will automatically be below
vim.o.splitright = true  -- Vertical splits will automatically be to the right

-- Netrw
vim.g.netrw_banner = 0     -- Disable banner
vim.g.netrw_liststyle = 0  -- Enable tree-style view

-- Search
vim.o.ignorecase = true          -- Case-insensitive search
vim.o.smartcase = true           -- Cse-sensitive search if any capital letter used

if vim.fn.executable('rg') then  -- Use ripgrep as the grep command if available
  vim.o.grepprg = 'rg --vimgrep --smart-case'
  vim.o.grepformat = '%f:%l:%c:%m'
end

-- Miscellaneous
vim.o.conceallevel = 0                                              -- So that I can see `` in markdown files
vim.o.timeoutlen = 600                                              -- By default timeoutlen is 1000 ms
vim.o.updatetime = 300                                              -- Faster completion
vim.o.swapfile = false                                              -- Disable the swap file
vim.opt.completeopt = { 'menu', 'menuone', 'preview', 'noselect' }  -- Show more detailed completion options
vim.o.updatetime = 300                                              -- Fix delay when closing Telescope windows

vim.cmd [[ packadd cfilter ]]                                       -- Enable the cfilter plugin

-- Filetype extensions

--- Set the filetype of file extensions
---@param pattern string[]
---@param filetype string
local function set_filetype(pattern, filetype)
  vim.api.nvim_create_autocmd({ 'BufReadPost' }, {
    pattern = pattern,
    callback = function()
      vim.o.filetype = filetype
    end
  })
end

set_filetype({ '*.gitconfig' }, 'gitconfig')
set_filetype({ '*.ssql' }, 'sql')
