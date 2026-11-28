local M = {}

M.setup = function()
  require('mason').setup()

  local create_launch_cpp_with_args_handler = function(name, type)
    return {
      name = name,
      type = type,
      request = 'launch',
      program = function()
        return vim.fn.input('Executable> ', vim.fn.getcwd() .. '/', 'file')
      end,
      args = function()
        return vim.split(vim.fn.input('Arguments> ', '', 'history'), ' ')
      end,
      stopAtEntry = true,
      cwd = function()
        return vim.fn.input('Cwd> ', vim.fn.getcwd() .. '/', 'file')
      end,
      setupCommands = {
        {
          description = 'Enable pretty-printing for gdb',
          text = '-enable-pretty-printing',
          ignoreFailures = true,
        },
        {
          description = 'Skip std:: internals',
          text = 'skip -rfunction ^std::.*',
          ignoreFailures = false,
        },
      },
      externalConsole = function()
        return vim.env.TMUX_PANE ~= nil
      end,
    }
  end

  local python_use_external_terminal_if_tmux = function()
    if vim.env.TMUX_PANE then
      return 'externalTerminal'
    else
      return 'integratedTerminal'
    end
  end

  require('mason-nvim-dap').setup({
    ensure_installed = { 'debugpy', 'cppdbg', 'javadbg' },
    handlers = {
      function(config)
        -- all sources with no handler get passed here

        -- Keep original functionality
        require('mason-nvim-dap').default_setup(config)
      end,
      codelldb = function(config)
        table.insert(config.configurations, create_launch_cpp_with_args_handler('LLDB: Launch with arguments', 'codelldb'))
        require('mason-nvim-dap').default_setup(config)
      end,
      cppdbg = function(config)
        table.insert(config.configurations, create_launch_cpp_with_args_handler('Launch with arguments', 'cppdbg'))
        require('mason-nvim-dap').default_setup(config)
      end,
      python = function(config)
        local venv_path = os.getenv('VIRTUAL_ENV') or os.getenv('CONDA_PREFIX')
        local python_path = venv_path and venv_path .. '/bin/python' or nil

        table.insert(config.configurations, {
          type = 'python',
          request = 'launch',
          name = 'Python: Launch file with arguments',
          program = function()
            return vim.fn.input('File> ', vim.fn.getcwd() .. '/', 'file')
          end,
          args = function()
            return vim.split(vim.fn.input('Arguments> ', '', 'history'), '%s')
          end,
          pythonPath = python_path,
          console = python_use_external_terminal_if_tmux,
          waitOnNormalExit = true,
          waitOnAbnormalExit = true,
        })

        table.insert(config.configurations, {
          type = 'python',
          request = 'launch',
          name = 'Pytest: Launch tests in current file',
          module = 'pytest',
          args = function()
            local extra_args = vim.split(vim.fn.input('Arguments> ', '', 'history'), '%s+')
            local file_path = vim.api.nvim_buf_get_name(0)
            table.insert(extra_args, file_path)
            return extra_args
          end,
          pythonPath = python_path,
          console = python_use_external_terminal_if_tmux,
          waitOnNormalExit = true,
          waitOnAbnormalExit = true,
        })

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

  -- Scala/Java debug via metals LSP
  dap.adapters.scala = function(cb, config)
    local clients = vim.lsp.get_clients({ name = 'metals' })
    if #clients == 0 then
      vim.notify('metals not running â cannot start debug session', vim.log.levels.ERROR)
      return
    end
    clients[1]:request('metals/debugSession', config.metals or {}, function(err, result)
      if err then
        vim.notify('metals debug: ' .. tostring(err.message), vim.log.levels.ERROR)
        return
      end
      local host, port = (result.uri or ''):match('tcp://([^:]+):(%d+)')
      cb({ type = 'server', host = host or '127.0.0.1', port = tonumber(port) })
    end)
  end

  dap.configurations.scala = {
    {
      type = 'scala',
      request = 'launch',
      name = 'Run or Test',
      metals = { runType = 'runOrTestFile' },
    },
    {
      type = 'scala',
      request = 'launch',
      name = 'Test Target',
      metals = { runType = 'testTarget' },
    },
  }
  dap.configurations.java = dap.configurations.scala

  vim.fn.sign_define('DapBreakpoint', { text = '', texthl = 'DapSign', linehl = '', numhl = '' })
  vim.fn.sign_define('DapBreakpointCondition', { text = '', texthl = 'DapSign', linehl = '', numhl = '' })
  vim.fn.sign_define('DapBreakpointRejected', { text = '', texthl = 'DapSign', linehl = '', numhl = '' })
  vim.fn.sign_define('DapStopped', { text = '', texthl = 'DapSign', linehl = 'DapStoppedLine', numhl = 'DapStoppedLineNumber' })
  vim.fn.sign_define('DapLogPoint', { text = '', texthl = 'DapSign', linehl = '', numhl = '' })
end

return M
