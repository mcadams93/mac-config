local M = {}

M.setup = function()
  local dropbar_api = require('dropbar.api')
  vim.keymap.set('n', '<Leader>;', dropbar_api.pick, { desc = 'Pick symbols in winbar' })
  vim.keymap.set('n', '[;', dropbar_api.goto_context_start, { desc = 'Go to start of current context' })
  vim.keymap.set('n', '];', dropbar_api.select_next_context, { desc = 'Select next context' })

  local config = require('dropbar.configs')
  local utils = require('dropbar.utils')

  config.set {
    bar = {
      enable = function(buf, win, _)
        if
            not vim.api.nvim_buf_is_valid(buf)
            or not vim.api.nvim_win_is_valid(win)
            or vim.fn.win_gettype(win) ~= ''
            or vim.wo[win].winbar ~= ''
            or vim.bo[buf].ft == 'help'
        then
          return false
        end

        return true
      end,
      sources = function(buf, _)
        local sources = require('dropbar.sources')
        if vim.bo[buf].ft == 'markdown' then
          return {
            sources.path,
            sources.markdown,
          }
        end
        if vim.bo[buf].buftype == 'terminal' then
          return {
            sources.terminal,
          }
        end
        return {
          sources.path,
          utils.source.fallback({
            sources.lsp,
          }),
        }
      end,
    },
    icons = {
      kinds = {
        dir_icon = '',  -- disable directory icons
      },
    },
    sources = {
      path = {
        preview = false,
        max_depth = 10,
        relative_to = function(buf, win)
          -- Show full path in oil or fugitive buffers
          local bufname = vim.api.nvim_buf_get_name(buf)
          if vim.startswith(bufname, 'oil://')
              or vim.startswith(bufname, 'fugitive://')
          then
            local root = bufname:gsub('^%S+://', '', 1)
            while root and root ~= vim.fs.dirname(root) do
              root = vim.fs.dirname(root)
            end
            return root
          end

          -- Workaround for Vim:E5002: Cannot find window number
          local ok, cwd = pcall(vim.fn.getcwd, win)
          return ok and cwd or vim.fn.getcwd()
        end,
      },
      lsp = {
        valid_symbols = {
          'File',
          'Module',
          'Namespace',
          'Package',
          'Class',
          'Method',
          'Property',
          'Field',
          'Constructor',
          'Enum',
          'Interface',
          'Function',
          'Constant',
          'Array',
          'Object',
          'EnumMember',
          'Struct',
          'Event',
          'Operator',
          'TypeParameter',
        },
      },
    }
  };
end

return M
