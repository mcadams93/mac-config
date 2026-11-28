local common = require('plugins.lsp.common')
local M = {}

function M.setup()
  local lspconfig = require('lspconfig')
  local capabilities = require('cmp_nvim_lsp').default_capabilities()

  vim.lsp.config('pylsp', {
      on_attach = function(client, bufnr)
      common.bind_keys(bufnr)
      common.maybe_highlight_references(client, bufnr)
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

  vim.lsp.enable({'pylsp', 'ruff'})
end

return M
