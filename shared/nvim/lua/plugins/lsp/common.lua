local M = {}

-- Highlight references of symbol under cursor if lsp has capability
function M.maybe_highlight_references(client, bufnr)
  -- Server capabilities spec:
  -- https://microsoft.github.io/language-server-protocol/specifications/lsp/3.17/specification/#serverCapabilities
  if client.server_capabilities.documentHighlightProvider then
    vim.api.nvim_create_augroup('lsp_document_highlight', { clear = false })
    vim.api.nvim_clear_autocmds { buffer = bufnr, group = 'lsp_document_highlight' }
    vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
      callback = vim.lsp.buf.document_highlight,
      buffer = bufnr,
      group = 'lsp_document_highlight',
      desc = 'Highlight LSP references',
    })
    vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
      callback = vim.lsp.buf.clear_references,
      buffer = bufnr,
      group = 'lsp_document_highlight',
      desc = 'Clear All the References',
    })
  end
end

function M.show_inlay_hints(bufnr)
  local augroup = vim.api.nvim_create_augroup('ClangdInlayHints', { clear = false })
  vim.api.nvim_clear_autocmds({ buffer = bufnr, group = augroup })
  vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWinEnter', 'TabEnter', 'BufWritePost', 'TextChanged', 'InsertLeave' }, {
    buffer = bufnr,
    group = augroup,
    callback = function()
      vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
    end
  })
  vim.api.nvim_create_autocmd({ 'InsertEnter' }, {
    buffer = bufnr,
    group = augroup,
    callback = function()
      vim.lsp.inlay_hint.enable(false, { bufnr = bufnr })
    end
  })
end

function M.bind_keys(bufnr, opts)
  opts = opts or {}
  local map = require('util').map

  local bufmap = function(mode, lhs, rhs, opts)
    opts.buffer = bufnr
    map(mode, lhs, rhs, opts)
  end

  -- See `:help vim.lsp.*` for documentation on any of the below functions
  bufmap('n', '<leader>K', function() vim.lsp.buf.hover { border = 'rounded' } end, { desc = 'LSP: Display information about symbol under cursor' })
  bufmap({ 'n', 'i' }, '<C-k>', vim.lsp.buf.signature_help, { desc = 'LSP: Display signature information about symbol under cursor' })
  bufmap('n', '<leader>wa', vim.lsp.buf.add_workspace_folder, { desc = 'LSP: Add folder to workspace' })
  bufmap('n', '<leader>wr', vim.lsp.buf.remove_workspace_folder, { desc = 'LSP: Remove folder from workspace' })
  vim.keymap.set('n', '<leader>wl', function() print(vim.inspect(vim.lsp.buf.list_workspace_folders())) end,
    { desc = 'LSP: List folders in workspace' })
  bufmap('n', '<leader>cr', vim.lsp.buf.rename, { desc = 'LSP: Rename symbol under cursor' })
  -- Metals binds <leader>cF to jfmt; skip LSP format on those buffers.
  if not opts.skip_format then
    vim.keymap.set('n', '<leader>cF', function() vim.lsp.buf.format { async = true } end, { desc = 'LSP: Format code' })
  end
  bufmap('n', '<leader>ca', vim.lsp.buf.code_action, { desc = 'LSP: Display and execute code actions' })
  -- Only add ClangdSwitchSourceHeader for C/C++ files where clangd is active
  local ft = vim.bo[bufnr].filetype
  if ft == 'c' or ft == 'cpp' or ft == 'objc' or ft == 'objcpp' then
    bufmap('n', '<leader>o', '<cmd>ClangdSwitchSourceHeader<cr>', { desc = 'LSP: Switch between source and header file' })
  end

  -- register telescope pickers
  local pickers = require 'plugins/telescope_pickers'
  bufmap('n', '<leader>fs', pickers.lsp_document_symbols, { desc = 'Telescope: Find document symbol' })
  bufmap('n', '<leader>fS', pickers.lsp_dynamic_workspace_symbols, { desc = 'Telescope: Find workspace symbol' })
  bufmap('n', '<leader>gr', pickers.lsp_references, { desc = 'Telescope: Go to reference of symbol under cursor' })
  bufmap('n', '<leader>gd', pickers.lsp_definitions, { desc = 'Telescope: Go to definition of symbol under cursor' })
  bufmap('n', '<leader>gt', pickers.lsp_type_definitions, { desc = 'Telescope: Go to definition of type of symbol under cursor' })
  bufmap('n', '<leader>gi', pickers.lsp_implementations, { desc = 'Telescope: Go to implementation of symbol under cursor' })
end

function M.setup()
  require('mason').setup {}
  require('mason-lspconfig').setup {
    ensure_installed = { 'lua_ls@3.7.4' },
    automatic_enable = {
      -- Metals is started by nvim-metals on FileType java, not vim.lsp.enable().
      exclude = { 'metals' },
    },
  }

  local capabilities = require('cmp_nvim_lsp').default_capabilities()

  require('lazydev').setup()

  vim.lsp.config('clangd', {
    cmd = { 'clangd',
      '--background-index',
      '--clang-tidy',
      '--header-insertion=iwyu',
      '--completion-style=detailed',
      '--function-arg-placeholders=1',
    },
    on_attach = function(client, bufnr)
      M.bind_keys(bufnr)
      M.maybe_highlight_references(client, bufnr)
    end,
    capabilities = capabilities,
  })

  vim.lsp.config('metals', {
    filetypes = { 'scala', 'sbt', 'java' },
    on_attach = function(client, bufnr)
      M.bind_keys(bufnr, { skip_format = true })
      M.maybe_highlight_references(client, bufnr)
    end,
    capabilities = capabilities,
  })

  vim.lsp.config('lua_ls', {
      on_attach = function(client, bufnr)
      M.bind_keys(bufnr)
      M.maybe_highlight_references(client, bufnr)
    end,
    settings = {
      Lua = {
           completion = { callSnippet = 'Replace' }
      }
    },
    capabilities = capabilities
  })

  -- Enable non-mason servers (mason-lspconfig's automatic_enable handles mason-installed ones)
  -- pylsp and ruff are enabled by platform overlays (mac.lua / work.lua)
  vim.lsp.enable({'clangd', 'metals'})
end

return M
