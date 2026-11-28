-- Hooks. Need to run before any pack.add
require('plugins/telescope-fzf-native').register_hooks()
require('plugins/treesitter').register_hooks()

vim.pack.add({
  -- File Navigation
  'https://github.com/stevearc/oil.nvim',
  'https://github.com/nvim-telescope/telescope-fzf-native.nvim',
  'https://github.com/nvim-lua/plenary.nvim',
  --mjendruk/telescope-dap.nvim
  'https://github.com/nvim-telescope/telescope.nvim',

  -- Appearance
  { src = "https://github.com/catppuccin/nvim", name = "catppuccin" },
  'https://github.com/folke/which-key.nvim',
  'https://github.com/kyazdani42/nvim-web-devicons',
  'https://github.com/echasnovski/mini.icons',
  'https://github.com/lukas-reineke/indent-blankline.nvim',
  'https://github.com/nvim-lualine/lualine.nvim',
  'https://github.com/stevearc/dressing.nvim',
  { src = 'https://github.com/Bekaboo/dropbar.nvim', version = 'v14.2.1' },
  'https://github.com/j-hui/fidget.nvim',
  'https://github.com/MeanderingProgrammer/render-markdown.nvim',

  -- LSP, completion, formatting
  'https://github.com/hrsh7th/nvim-cmp',
  'https://github.com/hrsh7th/cmp-nvim-lsp',
  'https://github.com/hrsh7th/cmp-buffer',
  'https://github.com/saadparwaiz1/cmp_luasnip',
  'https://github.com/onsails/lspkind.nvim',
  'https://github.com/stevearc/conform.nvim',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/williamboman/mason-lspconfig.nvim',
  'https://github.com/jay-babu/mason-nvim-dap.nvim',
  'https://github.com/mfussenegger/nvim-dap',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/p00f/clangd_extensions.nvim',
  'https://github.com/folke/lazydev.nvim',
  'https://github.com/williamboman/mason-lspconfig.nvim',
  { src = 'https://github.com/L3MON4D3/LuaSnip', version = 'v2.4.0' },

  -- Syntax and editing
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
  'https://github.com/nvim-treesitter/nvim-treesitter-context',
  'https://github.com/nvim-treesitter/nvim-treesitter-textobjects',
  'https://github.com/CKolkey/ts-node-action',
  'https://github.com/ojroques/nvim-osc52',
  'https://github.com/tpope/vim-rsi',
  'https://github.com/tpope/vim-unimpaired',

  -- Git
  'https://github.com/lewis6991/gitsigns.nvim',
  'https://github.com/tpope/vim-fugitive',
  'https://github.com/tpope/vim-rhubarb',

})

-- File Navigation
require('plugins/oil').setup()
require('plugins/telescope').setup()

--Appearance
require('plugins/catppuccin').setup()
require('plugins/dropbar').setup()
require('plugins/fidget').setup()
require('mini.icons').setup()
require('plugins/which-key').setup()
require('plugins/lualine').setup()
require('plugins/dressing').setup()
require('plugins/render-markdown').setup()


-- LSP, completion, formatting
require('plugins/conform').setup()
require('plugins/luasnip').setup()
require('plugins/auto_completion').setup()
require('plugins/dap').setup()
require('plugins/lspconfig').setup()
require('plugins/clangd_extensions').setup()

-- Syntax and editing
require('plugins/treesitter').setup()
require('plugins/treesitter-textobjects').setup()
require('plugins/ts-node-action').setup()
require('plugins/osc52').setup()

-- Git
require('plugins/gitsigns').setup()
require('plugins/fugitive').setup()
require('plugins/pr-comments').setup()

-- Load platform overlay (mac or work)
local ok, overlay = pcall(require, 'plugins.overlay')
if ok then
  if overlay.plugins then
    vim.pack.add(overlay.plugins)
  end
  if overlay.setup then
    overlay.setup()
  end
end
