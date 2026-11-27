local M = {}

M.setup = function()
  require('render-markdown').setup({
    opts = {
      render_modes = true,
      checkbox = {
        enabled = true,
      },
    },
  })
end

return M
