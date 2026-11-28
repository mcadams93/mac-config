-- Bazel Java test runner with JDWP debug attach for nvim-dap.
-- Generic core: overlay-specific behavior is injected via setup(opts).
--
-- DAP evaluates config fields in a coroutine. vim.wait / vim.system():wait()
-- there deadlocks Neovim, so adapter build and JDWP wait run on vim.schedule.

local M = {}

local util = require('util')

local _this_file = debug.getinfo(1, 'S').source:sub(2)
local _nvim_root = vim.fn.fnamemodify(_this_file, ':h:h')

local cfg = {
  jdwp_port = 5005,
  jdwp_timeout_ms = 600000,
  extra_bazel_flags = {},
  extra_debug_flags = {},
  java_exe = nil,           -- function(bin) -> path; default: util.java_exe
  extra_source_roots = nil, -- function(fname, workspace) -> list of paths
  target_fallback = nil,    -- function(java_file, workspace, pkg_rel) -> label or nil
  extra_dap_configs = nil,  -- function(source_paths_fn) -> list of dap config tables
  launcher_source = nil,    -- path to JdwpDapLauncher.java; default: shared scripts/
}

local target_cache = {}
local previous_job ---@type integer|nil
local started_jdwp = false

local function default_launcher_source()
  return vim.fs.joinpath(_nvim_root, 'scripts', 'java-debug-launcher', 'JdwpDapLauncher.java')
end

local function java_exe(bin)
  if cfg.java_exe then
    return cfg.java_exe(bin)
  end
  return util.java_exe(bin)
end

local function is_test_path(path)
  if path == '' then
    return false
  end
  if path:find('/src/test/java/', 1, true) or path:find('/src/it/java/', 1, true) then
    return true
  end
  local base = vim.fn.fnamemodify(path, ':t')
  return base:match('Test%.java$')
    or base:match('Tests%.java$')
    or base:match('IT%.java$')
    or base:match('TestCase%.java$')
end

local function package_fqn_and_class(bufnr)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local pkg, class
  for _, line in ipairs(lines) do
    pkg = pkg or line:match('^%s*package%s+([%w%.]+)%s*;')
    class = class or line:match('class%s+([%w_]+)')
    if pkg and class then
      break
    end
  end
  if not class then
    return nil, nil
  end
  if pkg then
    return pkg .. '.' .. class, class
  end
  return class, class
end

local TEST_ANNOT = {
  '@Test',
  '@ParameterizedTest',
  '@RepeatedTest',
  '@TestFactory',
  '@TestTemplate',
}

local function is_test_annotation(line)
  for _, prefix in ipairs(TEST_ANNOT) do
    if line:find(prefix, 1, true) then
      return true
    end
  end
  return false
end

local function method_name(line)
  return line:match('void%s+([%w_]+)%s*%(')
end

local function is_skippable_prefix(line)
  return line:match('^%s*$')
    or line:match('^%s*//')
    or line:match('^%s*%*')
    or line:match('^%s*/%*')
    or line:match('^%s*@')
end

local function nearest_test_method(bufnr, lnum)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, lnum, false)
  for i = #lines, 1, -1 do
    local name = method_name(lines[i])
    if name then
      for j = i - 1, 1, -1 do
        if is_test_annotation(lines[j]) then
          return name
        end
        if not is_skippable_prefix(lines[j]) then
          break
        end
      end
    end
  end
  return nil
end

local function find_build_file(java_file)
  for ancestor in vim.fs.parents(java_file) do
    for _, name in ipairs({ 'BUILD.bazel', 'BUILD' }) do
      local candidate = vim.fs.joinpath(ancestor, name)
      if vim.fn.filereadable(candidate) == 1 then
        return candidate, ancestor
      end
    end
    if vim.fn.filereadable(vim.fs.joinpath(ancestor, 'WORKSPACE')) == 1
        or vim.fn.filereadable(vim.fs.joinpath(ancestor, 'WORKSPACE.bazel')) == 1
        or vim.fn.filereadable(vim.fs.joinpath(ancestor, 'MODULE.bazel')) == 1 then
      return nil, nil
    end
  end
  return nil, nil
end

local function pick_test_label(labels)
  for _, label in ipairs(labels) do
    if label:find('test%-group%-') then
      return label
    end
  end
  for _, label in ipairs(labels) do
    local name = label:match(':([^:]+)$') or ''
    if name:find('[Tt]est') or name:find('_test') or name:find('ut%-') then
      return label
    end
  end
  return labels[1]
end

local function bazel_query_test_label(ws, pkg_rel, java_file)
  local base = vim.fn.fnamemodify(java_file, ':t'):gsub("'", '')
  local query = string.format("attr('srcs', '%s', //%s:*)", base, pkg_rel)
  local result = vim.system({
    'bazel',
    'query',
    '--noshow_progress',
    '--noshow_loading_progress',
    '--ui_event_filters=-info,-debug,-warning',
    '--output=label',
    query,
  }, { cwd = ws, text = true }):wait()
  if result.code ~= 0 then
    return nil
  end
  local labels = {}
  for line in (result.stdout or ''):gmatch('[^\n]+') do
    line = vim.trim(line)
    if line:match('^//') then
      labels[#labels + 1] = line
    end
  end
  if #labels == 0 then
    return nil
  end
  return pick_test_label(labels)
end

local function test_target_for(java_file)
  local ws = util.bazel_workspace(java_file)
  if not ws then
    return nil
  end
  local build_file, pkg_dir = find_build_file(java_file)
  if not build_file then
    return nil
  end
  local build_mtime = vim.fn.getftime(build_file)
  local java_mtime = vim.fn.getftime(java_file)
  local cached = target_cache[java_file]
  if cached and cached.build_mtime == build_mtime and cached.java_mtime == java_mtime then
    return cached
  end

  local pkg_rel = pkg_dir:sub(#ws + 2)
  local label = bazel_query_test_label(ws, pkg_rel, java_file)
  if not label and cfg.target_fallback then
    label = cfg.target_fallback(java_file, ws, pkg_rel)
  end
  if not label or label == '' then
    return nil
  end
  local entry = {
    workspace = ws,
    label = label,
    build_mtime = build_mtime,
    java_mtime = java_mtime,
  }
  target_cache[java_file] = entry
  return entry
end

local function test_filter(bufnr, lnum, want_method)
  local fqn = package_fqn_and_class(bufnr)
  if not fqn then
    return nil
  end
  if not want_method then
    return fqn
  end
  local method = nearest_test_method(bufnr, lnum)
  if not method then
    return nil
  end
  return fqn .. '#' .. method
end

local function listening_for_jdwp(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return false
  end
  local ok, lines = pcall(vim.api.nvim_buf_get_lines, buf, -80, -1, false)
  if not ok then
    return false
  end
  for _, line in ipairs(lines) do
    if line:find('Listening for transport dt_socket', 1, true)
        or line:find('dt_socket at address', 1, true) then
      return true
    end
  end
  return false
end

local function resume_dap(dap_co, value)
  vim.schedule(function()
    if coroutine.status(dap_co) == 'suspended' then
      coroutine.resume(dap_co, value)
    end
  end)
end

local function kill_jdwp_on_port(port)
  vim.fn.system({ 'pkill', '-f', 'jdwp=transport=dt_socket.*address=' .. port })
end

local function stop_previous_test(opts)
  opts = opts or {}
  if previous_job and previous_job > 0 then
    pcall(vim.fn.jobstop, previous_job)
    previous_job = nil
  end
  if opts.kill_jdwp or started_jdwp then
    kill_jdwp_on_port(cfg.jdwp_port)
    started_jdwp = false
  end
end

local function resolve_launch(opts, bufnr, win)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  win = win or vim.api.nvim_get_current_win()
  local path = vim.api.nvim_buf_get_name(bufnr)
  local target = test_target_for(path)
  if not target then
    vim.notify('java-test: no Bazel test target for ' .. path, vim.log.levels.ERROR)
    return nil
  end
  local lnum = 1
  if vim.api.nvim_win_is_valid(win) then
    lnum = vim.api.nvim_win_get_cursor(win)[1]
  end
  local filter = test_filter(bufnr, lnum, opts.nearest)
  if opts.nearest and not filter then
    vim.notify('java-test: no @Test method at or above the cursor', vim.log.levels.WARN)
    return nil
  end
  if not filter then
    filter = select(1, package_fqn_and_class(bufnr))
  end
  return {
    target = target,
    filter = filter,
    origin = win,
    debug = opts.debug,
  }
end

local function start_bazel_term(launch, on_port)
  local dap = require('dap')
  stop_previous_test({ kill_jdwp = true })

  local cmd = {
    'bazel', 'test', launch.target.label,
    '--test_output=streamed',
    '--test_filter=' .. launch.filter,
  }
  vim.list_extend(cmd, cfg.extra_bazel_flags)
  if launch.debug then
    vim.list_extend(cmd, {
      '--java_debug',
      '--strategy=TestRunner=standalone',
      '--nocache_test_results',
      '--test_timeout=9999',
    })
    vim.list_extend(cmd, cfg.extra_debug_flags)
  end

  vim.notify(
    string.format(
      'java-test: %s %s --test_filter=%s',
      launch.debug and 'debug' or 'run',
      launch.target.label,
      launch.filter
    ),
    vim.log.levels.INFO
  )

  vim.cmd('belowright 12split')
  local term_buf = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_set_option_value('bufhidden', 'hide', { buf = term_buf })
  vim.api.nvim_win_set_buf(0, term_buf)

  local timer
  local finished = false
  local port = cfg.jdwp_port
  local function finish(value)
    if finished then
      return
    end
    finished = true
    if timer then
      timer:stop()
      timer:close()
      timer = nil
    end
    on_port(value)
  end

  local displayed = table.concat(cmd, ' ')
  local script = string.format(
    'printf "+ cd %%s\\n+ %%s\\n\\n" %s %s; exec "$@"',
    vim.fn.shellescape(launch.target.workspace),
    vim.fn.shellescape(displayed)
  )
  local job = vim.fn.termopen(vim.list_extend({ 'bash', '-c', script, 'java-test' }, cmd), {
    cwd = launch.target.workspace,
    on_exit = function(_, code)
      vim.schedule(function()
        if previous_job == job then
          previous_job = nil
        end
        if not finished then
          vim.notify('java-test: bazel exited ' .. tostring(code) .. ' before JDWP', vim.log.levels.ERROR)
          finish(dap.ABORT)
        end
      end)
    end,
  })
  previous_job = job
  started_jdwp = launch.debug == true
  pcall(vim.api.nvim_buf_set_name, term_buf, 'java-test: ' .. launch.target.label)

  if launch.origin and vim.api.nvim_win_is_valid(launch.origin) then
    vim.api.nvim_set_current_win(launch.origin)
  end

  if not launch.debug then
    vim.notify('java-test: running in split (no debug session)', vim.log.levels.INFO)
    finish(dap.ABORT)
    return
  end

  if job <= 0 then
    vim.notify('java-test: failed to start bazel', vim.log.levels.ERROR)
    previous_job = nil
    started_jdwp = false
    finish(dap.ABORT)
    return
  end

  timer = vim.uv.new_timer()
  local started = vim.uv.now()
  local timeout = cfg.jdwp_timeout_ms
  timer:start(250, 250, vim.schedule_wrap(function()
    if finished then
      return
    end
    if listening_for_jdwp(term_buf) then
      finish(port)
      return
    end
    if vim.uv.now() - started > timeout then
      vim.notify('java-test: timed out waiting for JDWP on :' .. port, vim.log.levels.ERROR)
      finish(dap.ABORT)
    end
  end))
end

local function java_source_roots(fname)
  local roots = {}
  local seen = {}
  local function add(p)
    if p and p ~= '' and not seen[p] and vim.fn.isdirectory(p) == 1 then
      seen[p] = true
      roots[#roots + 1] = p
    end
  end

  fname = fname ~= '' and fname or vim.api.nvim_buf_get_name(0)
  if fname ~= '' then
    for dir in vim.fs.parents(fname) do
      add(vim.fs.joinpath(dir, 'src', 'main', 'java'))
      add(vim.fs.joinpath(dir, 'src', 'test', 'java'))
      add(vim.fs.joinpath(dir, 'src', 'it', 'java'))
    end
  end

  local ws = util.bazel_workspace(fname)
  if ws then
    if cfg.extra_source_roots then
      for _, p in ipairs(cfg.extra_source_roots(fname, ws)) do
        add(p)
      end
    end
    for _, kind in ipairs({ 'main', 'test', 'it' }) do
      for _, p in ipairs(vim.fn.glob(vim.fs.joinpath(ws, '*', 'src', kind, 'java'), true, true)) do
        add(p)
      end
    end
    add(ws)
  else
    add(vim.fn.getcwd())
  end
  return roots
end

local function source_paths()
  return java_source_roots(vim.api.nvim_buf_get_name(0))
end

local function plugin_jar()
  local patterns = {
    vim.fs.joinpath(
      vim.fn.stdpath('data'),
      'mason',
      'packages',
      'java-debug-adapter',
      'extension',
      'server',
      'com.microsoft.java.debug.plugin-*.jar'
    ),
    vim.fs.joinpath(vim.fn.stdpath('data'), 'mason', 'share', 'java-debug-adapter', 'com.microsoft.java.debug.plugin-*.jar'),
  }
  for _, pattern in ipairs(patterns) do
    local found = vim.fn.glob(pattern, true, true)
    if #found > 0 then
      return found[1]
    end
  end
end

local function java_adapter_spec()
  local jar = plugin_jar()
  if not jar then
    vim.notify(
      'java-test: mason java-debug-adapter is not installed; :MasonInstall java-debug-adapter',
      vim.log.levels.ERROR
    )
    return nil
  end

  local cache = vim.fs.joinpath(vim.fn.stdpath('cache'), 'java-debug-launcher')
  local libdir = vim.fs.joinpath(cache, 'lib')
  local classes = vim.fs.joinpath(cache, 'classes')
  vim.fn.mkdir(cache, 'p')

  local marker = vim.fs.joinpath(libdir, '.from')
  if vim.fn.filereadable(marker) == 0 or vim.fn.readfile(marker)[1] ~= jar then
    vim.fn.mkdir(libdir, 'p')
    vim.fn.system({ 'unzip', '-qo', jar, 'lib/*', '-d', cache })
    if vim.v.shell_error ~= 0 then
      vim.notify(
        'java-test: unzip of java-debug-adapter failed (is `unzip` installed?)',
        vim.log.levels.ERROR
      )
      return nil
    end
    vim.fn.writefile({ jar }, marker)
  end

  local extra_file = vim.fs.joinpath(cache, 'extra.classpath')
  if vim.fn.filereadable(extra_file) == 0 then
    local cs
    if vim.fn.executable('cs') == 1 then
      cs = vim.fn.exepath('cs')
    elseif vim.fn.executable(vim.fn.expand('~/.local/bin/cs')) == 1 then
      cs = vim.fn.expand('~/.local/bin/cs')
    else
      vim.notify('java-test: coursier (`cs`) is required to fetch java-debug deps (gson, commons-lang3)', vim.log.levels.ERROR)
      return nil
    end
    local result = vim.system({
      cs,
      'fetch',
      '--classpath',
      'com.google.code.gson:gson:2.11.0',
      'org.apache.commons:commons-lang3:3.17.0',
    }, { text = true }):wait()
    if result.code ~= 0 then
      vim.notify('java-test: cs fetch failed: ' .. (result.stderr or result.stdout or ''), vim.log.levels.ERROR)
      return nil
    end
    local fetched = vim.trim(result.stdout or '')
    local cp_line
    for line in fetched:gmatch('[^\n]+') do
      if line:find('.jar', 1, true) then
        cp_line = line
      end
    end
    if not cp_line then
      vim.notify('java-test: cs fetch returned no jars', vim.log.levels.ERROR)
      return nil
    end
    vim.fn.writefile({ cp_line }, extra_file)
  end
  local extra = vim.trim(table.concat(vim.fn.readfile(extra_file), ''))

  local libs = vim.fn.glob(vim.fs.joinpath(libdir, '*.jar'), true, true)
  if #libs == 0 then
    vim.notify('java-test: failed to extract java-debug core jars from ' .. jar, vim.log.levels.ERROR)
    return nil
  end

  local src = cfg.launcher_source or default_launcher_source()
  local classfile = vim.fs.joinpath(classes, 'mj', 'jdwp', 'JdwpDapLauncher.class')
  local compile_cp = table.concat(libs, ':') .. ':' .. extra
  if vim.fn.filereadable(classfile) == 0 or vim.fn.getftime(src) > vim.fn.getftime(classfile) then
    vim.fn.mkdir(classes, 'p')
    local javac = java_exe('javac')
    local out = vim.fn.system({ javac, '--release', '21', '-cp', compile_cp, '-d', classes, src })
    if vim.v.shell_error ~= 0 then
      vim.notify('java-test: javac JdwpDapLauncher failed: ' .. out, vim.log.levels.ERROR)
      return nil
    end
  end

  return {
    type = 'executable',
    command = java_exe('java'),
    args = {
      '--add-modules',
      'jdk.jdi',
      '-cp',
      classes .. ':' .. compile_cp,
      'mj.jdwp.JdwpDapLauncher',
    },
  }
end

local function ensure_java_adapter()
  return type(java_adapter_spec()) == 'table'
end

local function attach_config(name, opts)
  local bufnr = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()
  return {
    type = 'java',
    request = 'attach',
    name = name,
    hostName = '127.0.0.1',
    sourcePaths = java_source_roots(vim.api.nvim_buf_get_name(bufnr)),
    port = function()
      local dap = require('dap')
      return coroutine.create(function(dap_co)
        vim.schedule(function()
          if opts.debug and not ensure_java_adapter() then
            resume_dap(dap_co, dap.ABORT)
            return
          end
          local launch = resolve_launch(opts, bufnr, win)
          if not launch then
            resume_dap(dap_co, dap.ABORT)
            return
          end
          local ok, err = pcall(start_bazel_term, launch, function(port)
            resume_dap(dap_co, port)
          end)
          if not ok then
            vim.notify('java-test: ' .. tostring(err), vim.log.levels.ERROR)
            resume_dap(dap_co, dap.ABORT)
          end
        end)
      end)
    end,
  }
end

local setup_done = false

function M.setup(opts)
  if setup_done then
    return M
  end
  setup_done = true

  if opts then
    for k, v in pairs(opts) do
      cfg[k] = v
    end
  end

  local dap = require('dap')
  dap.adapters.java = function(callback)
    vim.schedule(function()
      local spec = java_adapter_spec()
      if spec then
        callback(spec)
      else
        vim.notify('java-test: java debug adapter is not ready', vim.log.levels.ERROR)
      end
    end)
  end
  dap.configurations.java = dap.configurations.java or {}
  local existing = {}
  for _, config in ipairs(dap.configurations.java) do
    existing[config.name] = true
  end
  local port = cfg.jdwp_port
  if not existing['Attach to JDWP :' .. port] then
    table.insert(dap.configurations.java, {
      type = 'java',
      request = 'attach',
      name = 'Attach to JDWP :' .. port,
      hostName = '127.0.0.1',
      port = port,
      sourcePaths = source_paths,
    })
  end

  if cfg.extra_dap_configs then
    for _, dap_cfg in ipairs(cfg.extra_dap_configs(source_paths)) do
      if not existing[dap_cfg.name] then
        table.insert(dap.configurations.java, dap_cfg)
      end
    end
  end

  local function on_java_session_end(session)
    if session and session.config and session.config.type == 'java' and started_jdwp then
      stop_previous_test({ kill_jdwp = true })
    end
  end
  dap.listeners.after.event_terminated['java_test'] = on_java_session_end
  dap.listeners.after.event_exited['java_test'] = on_java_session_end

  dap.providers.configs['dap.0.java_tests'] = function(bufnr)
    if vim.bo[bufnr].filetype ~= 'java' then
      return {}
    end
    if not is_test_path(vim.api.nvim_buf_get_name(bufnr)) then
      return {}
    end
    return {
      attach_config('Debug nearest test', { debug = true, nearest = true }),
      attach_config('Debug test class', { debug = true, nearest = false }),
      attach_config('Run nearest test', { debug = false, nearest = true }),
    }
  end

  return M
end

function M.get_test_at_cursor()
  local bufnr = vim.api.nvim_get_current_buf()
  local lnum = vim.api.nvim_win_get_cursor(0)[1]
  local path = vim.api.nvim_buf_get_name(bufnr)
  local fqn, class = package_fqn_and_class(bufnr)
  local method = nearest_test_method(bufnr, lnum)
  local target = test_target_for(path)
  return {
    fqn = fqn,
    class = class,
    method = method,
    filter = method and (fqn and fqn .. '#' .. method) or nil,
    target = target and target.label or nil,
    workspace = target and target.workspace or nil,
  }
end

function M.run_test()
  local launch = resolve_launch({ nearest = true, debug = false })
  if not launch then return end
  start_bazel_term(launch, function() end)
end

function M.debug_test()
  local launch = resolve_launch({ nearest = true, debug = true })
  if not launch then return end
  start_bazel_term(launch, function(port)
    if port and type(port) == 'number' then
      local dap = require('dap')
      dap.run({
        type = 'java',
        request = 'attach',
        name = 'Debug test',
        hostName = '127.0.0.1',
        port = port,
        sourcePaths = java_source_roots(vim.api.nvim_buf_get_name(0)),
      })
    end
  end)
end

function M.run_class()
  local launch = resolve_launch({ nearest = false, debug = false })
  if not launch then return end
  start_bazel_term(launch, function() end)
end

M.is_test_path = is_test_path
M.test_target_for = test_target_for
M.java_source_roots = java_source_roots

return M
