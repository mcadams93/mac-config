local common = require('plugins.lsp.common')
local M = {}

function M.setup()
  local capabilities = require('cmp_nvim_lsp').default_capabilities()

  vim.lsp.config('pylsp', {
      on_attach = function(client, bufnr)
      common.bind_keys(bufnr)
      common.maybe_highlight_references(client, bufnr)
    end,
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
  })

  -- Coursier installs metals to ~/Library/Application Support/Coursier/bin/ on macOS
  -- Metals requires Java 17+; use coursier-managed JDK if system JDK is too old
  local cs_bin = vim.fn.expand('~/Library/Application Support/Coursier/bin')
  local metals_env = nil
  local cs_java_home = vim.fn.system('"' .. cs_bin .. '/cs" java-home --jvm 17 2>/dev/null'):gsub('%s+$', '')
  if vim.v.shell_error == 0 and cs_java_home ~= '' then
    metals_env = { JAVA_HOME = cs_java_home }
  end

  vim.lsp.config('metals', {
    cmd = { cs_bin .. '/metals' },
    cmd_env = metals_env,
  })

  vim.lsp.enable({'pylsp', 'ruff', 'metals'})
end

return M
