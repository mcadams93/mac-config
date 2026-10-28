local M = {}

M.setup = function()
  local conform = require('conform')
  conform.setup {
    log_level = vim.log.levels.DEBUG,
    --formatters_by_ft = {
    --  java = { 'jfmt', lsp_format = 'never' },
    --  python = { 'ruff_format', lsp_format = 'fallback' },
    --  cpp = { 'clang_format' },
    --},
    default_format_opts = {
      lsp_format = 'fallback',
    },
    --formatters = {
    --  jfmt = {
    --    command = function()
    --      local fname = vim.api.nvim_buf_get_name(0)
    --      local root = require('util').bazel_workspace(fname)
    --      if root then
    --        local tool = vim.fs.joinpath(root, 'tools', 'jfmt')
    --        if vim.fn.executable(tool) == 1 then
    --          return tool
    --        end
    --      end
    --      return 'jfmt'
    --    end,
    --    args = { '--assume-filename', '$FILENAME', '-' },
    --    stdin = true,
    --  },
    --}
  }

  local map = require('util').map

  map('n', '<leader>cf', function() require('conform').format({ bufnr = 0, async = true }) end, { desc = 'Conform: Format code' })
end

return M
