local M = {}

M.setup = function()
  -- Create a :Browse command that simply prints the url
  -- Necessay for :GBrowse to work
  vim.api.nvim_create_user_command(
    'Browse',
    function(opts)
      vim.fn.system { 'echo', opts.fargs[1] }
    end,
    { nargs = 1 })
end

return M
