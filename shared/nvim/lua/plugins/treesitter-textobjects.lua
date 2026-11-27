local M = {}

M.setup = function()
  -- Setup nvim-treesitter-textobjects with new API
  require("nvim-treesitter-textobjects").setup {
    select = {
      lookahead = false,
      selection_modes = {
        ['@function.outer'] = 'V',   -- linewise
        ['@class.outer'] = 'V',      -- linewise
        ['@statement.outer'] = 'V',  -- linewise
      },
      include_surrounding_whitespace = true,
    },
    move = {
      set_jumps = true,
    },
  }

  local function select_textobject(key, capture, description)
    vim.keymap.set({ "x", "o" }, key, function()
      require("nvim-treesitter-textobjects.select").select_textobject(capture, "textobjects")
    end, { desc = description })
  end

  local function goto_next_start(key, capture, description)
    vim.keymap.set({ "n", "x", "o" }, key, function()
      require("nvim-treesitter-textobjects.move").goto_next_start(capture, "textobjects")
    end, { desc = description })
  end

  local function goto_previous_start(key, capture, description)
    vim.keymap.set({ "n", "x", "o" }, key, function()
      require("nvim-treesitter-textobjects.move").goto_previous_start(capture, "textobjects")
    end, { desc = description })
  end

  local function swap_next(key, capture, description)
    vim.keymap.set("n", key, function()
      require("nvim-treesitter-textobjects.swap").swap_next(capture)
    end, { desc = description })
  end

  local function swap_previous(key, capture, description)
    vim.keymap.set("n", key, function()
      require("nvim-treesitter-textobjects.swap").swap_previous(capture)
    end, { desc = description })
  end

  -- Text object selection keymaps
  select_textobject("af", "@function.outer", "function")
  select_textobject("if", "@function.inner", "function")
  select_textobject("aco", "@conditional.outer", "conditional")
  select_textobject("ico", "@conditional.inner", "conditional")
  select_textobject("acl", "@class.outer", "class")
  select_textobject("icl", "@class.inner", "class")
  select_textobject("aa", "@parameter.outer", "parameter")
  select_textobject("ia", "@parameter.inner", "parameter")
  select_textobject("alo", "@loop.outer", "loop")
  select_textobject("ilo", "@loop.inner", "loop")
  select_textobject("aca", "@call.outer", "call")
  select_textobject("ica", "@call.inner", "call")
  select_textobject("ae", "@statement.outer", "statement")
  select_textobject("acm", "@comment.outer", "comment")

  -- Movement keymaps - goto_next_start
  goto_next_start("]f", "@function.outer", "function")
  goto_next_start("]ca", "@call.outer", "call")
  goto_next_start("]co", "@conditional.outer", "conditional")
  goto_next_start("]lo", "@loop.outer", "loop")
  goto_next_start("]e", "@statement.outer", "statement")
  goto_next_start("]a", "@parameter.outer", "parameter")
  goto_next_start("]cm", "@comment.outer", "comment")
  goto_next_start("]cl", "@class.outer", "class")
  goto_next_start("]]f", "@function.inner", "function")
  goto_next_start("]]ca", "@call.inner", "call")
  goto_next_start("]]co", "@conditional.inner", "conditional")
  goto_next_start("]]lo", "@loop.inner", "loop")
  goto_next_start("]]a", "@parameter.inner", "parameter")
  goto_next_start("]]cl", "@class.inner", "class")

  -- Movement keymaps - goto_previous_start
  goto_previous_start("[f", "@function.outer", "function")
  goto_previous_start("[ca", "@call.outer", "call")
  goto_previous_start("[co", "@conditional.outer", "conditional")
  goto_previous_start("[lo", "@loop.outer", "loop")
  goto_previous_start("[e", "@statement.outer", "statement")
  goto_previous_start("[a", "@parameter.outer", "parameter")
  goto_previous_start("[cm", "@comment.outer", "comment")
  goto_previous_start("[cl", "@class.outer", "class")
  goto_previous_start("[[f", "@function.inner", "function")
  goto_previous_start("[[ca", "@call.inner", "call")
  goto_previous_start("[[co", "@conditional.inner", "conditional")
  goto_previous_start("[[lo", "@loop.inner", "loop")
  goto_previous_start("[[a", "@parameter.inner", "parameter")
  goto_previous_start("[[cl", "@class.inner", "class")

  -- Swap keymaps
  swap_next(")f", "@function.outer", "function")
  swap_next(")cm", "@comment.outer", "comment")
  swap_next(")a", "@parameter.inner", "parameter")
  swap_next(")e", "@statement.outer", "statement")
  swap_previous("(f", "@function.outer", "function")
  swap_previous("(cm", "@comment.outer", "comment")
  swap_previous("(a", "@parameter.inner", "parameter")
  swap_previous("(e", "@statement.outer", "statement")

  local ts_repeat_move = require "nvim-treesitter-textobjects.repeatable_move"

  -- Repeat movement with ; and ,
  -- ensure ; goes forward and , goes backward regardless of the last direction
  -- vim.keymap.set({ "n", "x", "o" }, ";", ts_repeat_move.repeat_last_move_next)
  -- vim.keymap.set({ "n", "x", "o" }, ",", ts_repeat_move.repeat_last_move_previous)

  -- vim way: ; goes to the direction you were moving.
  vim.keymap.set({ 'n', 'x', 'o' }, ';', ts_repeat_move.repeat_last_move)
  vim.keymap.set({ 'n', 'x', 'o' }, ',', ts_repeat_move.repeat_last_move_opposite)

  -- Optionally, make builtin f, F, t, T also repeatable with ; and ,
  vim.keymap.set({ 'n', 'x', 'o' }, 'f', ts_repeat_move.builtin_f_expr, { expr = true })
  vim.keymap.set({ 'n', 'x', 'o' }, 'F', ts_repeat_move.builtin_F_expr, { expr = true })
  vim.keymap.set({ 'n', 'x', 'o' }, 't', ts_repeat_move.builtin_t_expr, { expr = true })
  vim.keymap.set({ 'n', 'x', 'o' }, 'T', ts_repeat_move.builtin_T_expr, { expr = true })

  -- Treesitter config ideas for text objects
  -- https://tkg.codes/guide-to-modern-neovim-setup-2021/
end

return M
