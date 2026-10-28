local M = {}

-- Highlight references of symbol under cursor if lsp has capability
local function maybe_highlight_references(client, bufnr)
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

local function show_inlay_hints(bufnr)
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

  -- Only bind key for this buffer
  local bufmap = function(mode, lhs, rhs, opts)
    opts.buffer = bufnr
    map(mode, lhs, rhs, opts)
  end

  -- Mappings.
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
  bufmap('n', '<leader>o', '<cmd>:ClangdSwitchSourceHeader<CR>', { desc = 'LSP: Switch between source and header file' })

  -- register telescope pickers
  local pickers = require 'plugins/telescope_pickers'
  bufmap('n', '<leader>fs', pickers.lsp_document_symbols, { desc = 'Telescope: Find document symbol' })
  bufmap('n', '<leader>fS', pickers.lsp_dynamic_workspace_symbols, { desc = 'Telescope: Find workspace symbol' })
  bufmap('n', '<leader>gr', pickers.lsp_references, { desc = 'Telescope: Go to reference of symbol under cursor' })
  bufmap('n', '<leader>gd', pickers.lsp_definitions, { desc = 'Telescope: Go to definition of symbol under cursor' })
  bufmap('n', '<leader>gt', pickers.lsp_type_definitions, { desc = 'Telescope: Go to definition of type of symbol under cursor' })
  bufmap('n', '<leader>gi', pickers.lsp_implementations, { desc = 'Telescope: Go to implementation of symbol under cursor' })
end

M.setup = function()
  require('mason').setup {}
  require('mason-lspconfig').setup {
    ensure_installed = { 'lua_ls@3.7.4' },
    automatic_enable = {
      -- Metals is started by nvim-metals on FileType java, not vim.lsp.enable().
      exclude = { 'metals' },
    },
  }


  local capabilities = require('cmp_nvim_lsp').default_capabilities()
  local lspconfig = require('lspconfig')

  require('lazydev').setup()
  vim.lsp.config('lua_ls', {
      on_attach = function(client, bufnr)
      M.bind_keys(bufnr)

      -- Highlight references of symbold under cursor
      maybe_highlight_references(client, bufnr)
    end,
    settings = {
      Lua = {
           completion = { callSnippet = 'Replace' }
      }
    },
    capabilities = capabilities
  })

  vim.lsp.config('pylsp', {
      on_attach = function(client, bufnr)
      M.bind_keys(bufnr)

      -- Highlight references of symbold under cursor
      maybe_highlight_references(client, bufnr)
    end,
    root_dir = lspconfig.util.root_pattern('pyproject.toml', 'setup.cfg'),
    settings = {
      pylsp = {
        plugins = {
          jedi_completion = {
            enabled = true,
          },
          jedi_definition = {
            enabled = true,
            follow_imports = true,
            follow_builtin_imports = true,
          },
          rope_completion = {
            enabled = false,
          },
          rope_autoimport = {
            enabled = false,
          },
          pycodestyle = {
            enabled = false,  -- replaced by ruff
          },
          pyflakes = {
            enabled = false,  -- replaced by ruff
          },
          ruff = {
            enabled = false,  -- replaced by ruff
          },
          isort = {
            enabled = false,  -- replaced by ruff
          },
          mccabe = {
            enabled = false,  -- replaced by ruff
          }
        }
      }
    },
    capabilities = capabilities
  })

  vim.lsp.config('ruff', {
    init_options = {
      settings = {
        configurationPreference = 'editorFirst',
        organizeImports = true,
        showSyntaxErrors = true,
        lint = {
          enable = true,
          select = {
            'E',    -- pycodestyle
            'W',    -- pycodestyle
            'F',    -- pyflakes
            'I',    -- isort
            'FIX',  -- flake8-fixme
            'C90',  -- mccabe
          },
          ignore = {
            'E501',  -- line-too-long
          },
        },
      }
    },
    root_dir = lspconfig.util.root_pattern('pyproject.toml', 'setup.cfg'),
  })


  vim.lsp.config('clangd', {
      on_attach = function(client, bufnr)
      show_inlay_hints(bufnr)
      M.bind_keys(bufnr)

      -- Highlight references of symbold under cursor
      maybe_highlight_references(client, bufnr)
    end,
    cmd = {
      'clangd',
      '--background-index',
      '--pch-storage=memory',
      '--clang-tidy',
      '--suggest-missing-includes',
      '--all-scopes-completion',
      '--pretty',
      '--header-insertion=never',
      '--completion-style=detailed',
      '-j=4',
      '--header-insertion-decorators',
    },
    filetypes = { 'c', 'cpp', 'objc', 'objcpp' },
    root_dir = lspconfig.util.root_pattern('compile_commands.json'),
    single_file_support = false,
    init_option = { fallbackFlags = { '-std=c++17' } },
    capabilities = capabilities
  })
end

return M
