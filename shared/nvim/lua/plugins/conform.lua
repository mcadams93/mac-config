local M = {}

M.setup = function()
  local conform = require('conform')
  -- Use brew's llvm clang-format on macOS (not on PATH by default)
  if vim.fn.has('mac') == 1 then
    local brew_prefix = vim.fn.trim(vim.fn.system('brew --prefix llvm 2>/dev/null'))
    local brew_clang_format = brew_prefix .. '/bin/clang-format'
    if vim.fn.executable(brew_clang_format) == 1 then
      conform.formatters.clang_format = { command = brew_clang_format }
    end
  end

  conform.setup {
    log_level = vim.log.levels.DEBUG,
    formatters_by_ft = {
      cpp = { 'clang_format' },
      python = { 'ruff_format', lsp_format = 'fallback' },
    },
    default_format_opts = {
      lsp_format = 'fallback',
    },
  }

  local map = require('util').map

  map('n', '<leader>cf', function() require('conform').format({ bufnr = 0, async = true }) end, { desc = 'Conform: Format code' })
end

return M
