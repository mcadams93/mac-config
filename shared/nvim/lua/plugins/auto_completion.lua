local M = {}

M.setup = function()
  -- Setup nvim-cmp.
  local cmp = require('cmp')
  local cmp_buffer = require('cmp_buffer')

  -- Used to display icons for symbol types
  local lspkind = require('lspkind')

  -- Only used for snippet expansion
  local luasnip = require('luasnip')

  cmp.setup {
    enabled = function()
      local disabled = false
      disabled = disabled or (vim.api.nvim_get_option_value('buftype', { buf = 0 }) == 'prompt')
      disabled = disabled or (vim.api.nvim_get_option_value('filetype', { buf = 0 }) == 'dropbar_menu_fzf')
      disabled = disabled or (vim.api.nvim_get_option_value('filetype', { buf = 0 }) == 'dropbar_menu')
      disabled = disabled or (vim.fn.reg_recording() ~= '')
      disabled = disabled or (vim.fn.reg_executing() ~= '')
      return not disabled
    end,
    snippet = {
      expand = function(args)
        luasnip.lsp_expand(args.body)
      end
    },
    mapping = cmp.mapping.preset.insert {
      ['<C-f>'] = cmp.mapping(function(fallback)
        if cmp.visible() then
          cmp.confirm({ behavior = cmp.ConfirmBehavior.Insert, select = true })
        elseif luasnip.expand_or_jumpable() then
          luasnip.expand_or_jump()
        else
          fallback()
        end
      end, { 'i', 's' }),
      ['<Tab>'] = cmp.mapping(function(fallback)
        if luasnip.expand_or_jumpable() then
          luasnip.expand_or_jump()
        elseif cmp.visible() then
          cmp.confirm({ behavior = cmp.ConfirmBehavior.Insert, select = true })
        else
          fallback()
        end
      end, { 'i', 's' }),
      ['<S-Tab>'] = cmp.mapping(function(fallback)
        if luasnip.jumpable(-1) then
          luasnip.jump(-1)
        else
          fallback()
        end
      end, { 'i', 's' }),
      ['<CR>'] = cmp.mapping({
        i = function(fallback)
          if cmp.visible() and cmp.get_active_entry() then
            cmp.confirm({ behavior = cmp.ConfirmBehavior.Replace, select = false })
          else
            fallback()
          end
        end,
        s = cmp.mapping.confirm({ select = true }),
      }),
      ['<C-n>'] = cmp.mapping(function(fallback)
        if luasnip.choice_active() then
          luasnip.change_choice(1)
        elseif cmp.visible() then
          cmp.select_next_item()
        else
          fallback()
        end
      end, { 'i', 's' }),
      ['<C-p>'] = cmp.mapping(function(fallback)
        if luasnip.choice_active() then
          luasnip.change_choice(-1)
        elseif cmp.visible() then
          cmp.select_prev_item()
        else
          fallback()
        end
      end, { 'i', 's' }),
      ['<C-e>'] = cmp.mapping.abort(),
      ['<Esc>'] = cmp.mapping.close(),
      ['<C-u>'] = cmp.mapping.scroll_docs(-4),
      ['<C-d>'] = cmp.mapping.scroll_docs(4),
    },
    sources = {
      { name = 'luasnip' },
      { name = 'nvim_lsp', keyword_length = 2 },  -- For nvim-lsp
      {
        name = 'buffer',                          -- for buffer word completion
        keyword_length = 2,
        option = {
          -- Use all open buffers for completion
          get_bufnrs = function() return vim.api.nvim_list_bufs() end
        }
      },
    },
    sorting = {
      comparators = {
        cmp.config.compare.score,  -- based on :  score = score + ((#sources - (source_index - 1)) * sorting.priority_weight)
        function(...) return cmp_buffer:compare_locality(...) end,
        cmp.config.compare.locality,
        cmp.config.compare.recently_used,
        cmp.config.compare.offset,
        cmp.config.compare.order,
      }
    },
    window = {
      documentation = cmp.config.window.bordered(),
      completion = cmp.config.window.bordered(),
    },
    completion = {
      keyword_length = 2,
      completeopt = 'menu,preview,menuone,noselect',
      disallow_fuzzy_matching = false,
      disallow_partial_matching = false,
    },
    view = {
      entries = 'custom',
    },
    formatting = {
      fields = { 'abbr', 'kind', 'menu' },
      format = lspkind.cmp_format {
        mode = 'symbol_text',
        maxwidth = 80,
        ellipsis_char = '...',
        menu = {
          nvim_lsp = '[LSP]',
          buffer = '[Buffer]',
        },
        before = function(entry, vim_item)
          -- Remove leading whitespace; clangd returns symbols with whitespace
          local abbr = vim_item.abbr
          vim_item.abbr = abbr:find('^ ') and abbr:sub(2) or abbr
          return vim_item
        end
      },
    },
  }
end

return M
