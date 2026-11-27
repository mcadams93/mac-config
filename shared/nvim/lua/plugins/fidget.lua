local M = {}

M.setup = function()
  require('fidget').setup {
    notification = {
      override_vim_notify = true
    },
  }
end

return M
