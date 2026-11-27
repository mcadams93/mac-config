local M = {}

M.register_hooks = function()
    vim.api.nvim_create_autocmd('PackChanged', { callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == 'nvim-treesitter' and kind == 'update' then
      if not ev.data.active then vim.cmd.packadd('nvim-treesitter') end
      vim.cmd('TSUpdate')
    end
  end })
end

M.setup = function()
  local installed_languages = {
    'cmake', 'vim', 'c', 'cpp', 'lua', 'java', 'python', 'json', 'markdown', 'markdown_inline'
  }

  require('nvim-treesitter').install(installed_languages)

  require('treesitter-context').setup {
    enable = true,             -- Enable this plugin (Can be enabled/disabled later via commands)
    max_lines = 3,             -- How many lines the window should span. Values <= 0 mean no limit.
    min_window_height = 12,    -- Minimum editor window height to enable context. Values <= 0 mean no limit.
    line_numbers = true,
    multiline_threshold = 20,  -- Maximum number of lines to collapse for a single context line
    trim_scope = 'inner',      -- Which context lines to discard if `max_lines` is exceeded. Choices: 'inner', 'outer'
    mode = 'topline',          -- Line used to calculate context. Choices: 'cursor', 'topline'
    -- Separator between context and content. Should be a single character string, like '-'.
    -- When separator is set, the context will only show up when there are at least 2 lines above cursorline.
    separator = nil,
    zindex = 20,  -- The Z-index of the context window
  }

  vim.api.nvim_create_autocmd('FileType', {
    pattern = installed_languages,
    callback = function() vim.treesitter.start() end,
  })

end

return M
