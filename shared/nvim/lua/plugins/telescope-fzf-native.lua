local M = {}

M.register_hooks = function()
  vim.api.nvim_create_autocmd('PackChanged', { callback = function(ev)
    vim.notify(vim.inspect(ev.data), vim.log.levels.INFO)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == 'telescope-fzf-native.nvim' and (kind == 'update' or kind == 'install') then
      if not ev.data.active then vim.cmd.packadd('telescope-fzf-native.nvim') end
      vim.system({ "make", "-C", ev.data.path }):wait()
    end
  end })
end

return M
