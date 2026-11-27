local M = {
  plugins = {
    'https://github.com/epwalsh/obsidian.nvim',
  },
}

function M.setup()
  require('plugins.lsp.mac').setup()
  require('plugins.obsidian').setup()
end

return M
