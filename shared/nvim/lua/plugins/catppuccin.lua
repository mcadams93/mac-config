local M = {}

M.setup = function()
  require('catppuccin').setup({
    styles = {
      types = { 'italic' },
      functions = { 'italic' }
    },
    transparent_background = true,
    float = {
      transparent = true,
      solid = false,
    },
    integrations = {
      indent_blankline = {
        enabled = true,
        scope_color = "surface2"
      },
      native_lsp = {
        underlines = {
          warnings = { 'undercurl' },
          hints = { 'undercurl' },
          errors = { 'undercurl' },
        }
      }
    },
    custom_highlights = function(colors)
      return {
        FloatBorder = { fg = colors.overlay0 },
        NormalFloat = { bg = "none" },
        TelescopeNormal = { bg = "none" },
        TreesitterContext = { bg = colors.base },
        -- highlight for yank region
        HighlightedyankRegion = { bg = colors.overlay0 },
        -- highlight for breakpoint signs
        DapSign = { fg = colors.red },
        -- highlight for current line when debugging
        DapStoppedLine = { bg = colors.overlay0 },
        DapStoppedLineNumber = { fg = colors.red, style = { 'bold' } },
        InlayHints = { fg = colors.subtext1, style = { 'italic' } },
        LuasnipChoiceNodeActive = { style = { 'underline' } },
        LuasnipInsertNodeUnvisited = { bg = colors.overlay1 },
        LuasnipChoiceNodeUnvisited = { bg = colors.overlay1 },
        TelescopePreviewMatch = { bg = colors.overlay0 },
      }
    end,
  })
end

return M
