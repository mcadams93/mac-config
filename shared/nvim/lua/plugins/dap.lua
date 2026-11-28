local M = {}

M.setup = function()
  require('mason').setup()

  require('mason-nvim-dap').setup({
    ensure_installed = { 'debugpy', 'cppdbg', 'javadbg' },
    handlers = {
      function(config)
        -- all sources with no handler get passed here

        -- Keep original functionality
        require('mason-nvim-dap').default_setup(config)
      end,
    }
  })
  local wk = require('which-key')
  local dap = require('dap')
  local dap_widgets = require('dap.ui.widgets')

  -- Open a new console window to the right for program output
  dap.defaults.fallback.terminal_win_cmd = 'belowright new'

  -- We use a new tmux pane as a terminal if inside Tmux.
  dap.defaults.fallback.external_terminal = {
    command = 'tmux',
    args = { 'split-pane', '-d', '-f' },
  }

  local telescope = require('telescope')
  local dropdown_theme = require('plugins/telescope_dropdown_theme')

  wk.add({
    mode = 'n',
    silent = true,
    noremap = true,
    nowait = false,
    buffer = nil,
    { '<leader>d', group = 'debug' },
    { '<leader>dc', dap.continue, desc = 'Continue (or launch debugger)', icon = '' },
    { '<leader>dX', dap.terminate, desc = 'Terminate', icon = '' },
    { '<leader>dl', dap.step_over, desc = 'Step over', icon = '' },
    { '<leader>dj', dap.step_into, desc = 'Step into', icon = '' },
    { '<leader>dk', dap.step_out, desc = 'Step out', icon = '' },
    { '<leader>dh', dap.step_back, desc = 'Step back', icon = '' },
    { '<leader>dr', dap.repl.toggle, desc = 'Toggle repl', icon = '' },
    {
      icon = '',
      { '<leader>db', dap.toggle_breakpoint,                                          desc = 'Toggle breakpoint' },
      { '<leader>dn', function() dap.set_breakpoint(vim.fn.input('Condition> ')) end, desc = 'Conditional breakpoint' },
      {
        '<leader>dB',
        function() telescope.extensions.dap.list_breakpoints(dropdown_theme.get_dropdown_base { show_line = false }) end,
        desc = 'View breakpoints',
      },
      { '<leader>dN', dap.clear_breakpoints, desc = 'Clear breakpoints' },
    },
    { '<leader>dR', dap.run_to_cursor, desc = 'Run to cursor', icon = '' },
    { '<leader>dv', dap_widgets.hover, desc = 'Hover variable', icon = '󰫧' },
    { '<leader>ds', function() dap_widgets.sidebar(dap_widgets.scopes).open() end, desc = 'View scopes', icon = '󱃼' },
    { '<leader>de', function() dap_widgets.hover(vim.fn.input('Expression> ')) end, desc = 'Evaluate expression', icon = '󰡱' },
    { '<leader>df', function() telescope.extensions.dap.frames(dropdown_theme.get_dropdown_base {}) end, desc = 'View frames', icon = '' },
    { '<leader>dt', function() dap_widgets.sidebar(dap_widgets.threads).open() end, desc = 'View threads', icon = '󱡌' },
  })

  vim.fn.sign_define('DapBreakpoint', { text = '', texthl = 'DapSign', linehl = '', numhl = '' })
  vim.fn.sign_define('DapBreakpointCondition', { text = '', texthl = 'DapSign', linehl = '', numhl = '' })
  vim.fn.sign_define('DapBreakpointRejected', { text = '', texthl = 'DapSign', linehl = '', numhl = '' })
  vim.fn.sign_define('DapStopped', { text = '', texthl = 'DapSign', linehl = 'DapStoppedLine', numhl = 'DapStoppedLineNumber' })
  vim.fn.sign_define('DapLogPoint', { text = '', texthl = 'DapSign', linehl = '', numhl = '' })
end

return M
