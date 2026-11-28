local M = {}

-- Convenience function for setting keybindings
M.map = function(mode, lhs, rhs, opts)
  local options = { noremap = true, silent = true }
  if opts then
    options = vim.tbl_extend('force', options, opts)
  end
  vim.keymap.set(mode, lhs, rhs, options)
end

function M.bazel_workspace(source)
  source = source or vim.api.nvim_buf_get_name(0)
  if source == '' then
    source = 0
  end
  return vim.fs.root(source, { 'WORKSPACE', 'WORKSPACE.bazel', 'MODULE.bazel' })
end

function M.java_exe(bin)
  bin = bin or 'java'
  if vim.env.JAVA_HOME and vim.env.JAVA_HOME ~= '' then
    local path = vim.fs.joinpath(vim.env.JAVA_HOME, 'bin', bin)
    if vim.fn.executable(path) == 1 then
      return path
    end
  end
  return bin
end

return M
