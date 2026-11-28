local ls = require('luasnip')
local s = ls.snippet
local sn = ls.snippet_node
local t = ls.text_node
local i = ls.insert_node
local f = ls.function_node
local fmt = require('luasnip.extras.fmt').fmt
local fmta = require('luasnip.extras.fmt').fmta
local c = ls.choice_node
local d = ls.dynamic_node
local extras = require('luasnip.extras')
local l = extras.lambda

return {
  s({ trig = 'lmbd', desc = 'Multi-line lambda' }, {
    t '[', c(1, { t '', t '&', t '=' }), t ']', c(2, { sn(nil, { t '(', i(1, 'auto arg'), t ')' }), t '' }), t { ' {',
    '\t' }, i(3, '// code goes here'), t { '',
    '}' }
  }),
  s({ trig = 'lmbdi', desc = 'Inline lambda' }, {
    t '[', c(1, { t '', t '&', t '=' }), t ']', c(2, { sn(nil, { t '(', i(1, 'auto arg'), t ')' }), t '' }),
    t ' { ', i(3, '// code goes here'), t '; }'
  }),
  s({ trig = 'linit', desc = 'Initialize using lambda'}, fmt([=[
  [&]{return_type} {{
    {selected_text}{end_node}
  }}();
  ]=], {
    return_type = c(1, { sn(nil, { t '() -> ', i(1, 'type') }), t '' }),
    selected_text = d(2, function(_, snip)
      if next(snip.env.TM_SELECTED_TEXT) == nil then
        return sn(nil, { i(1, '// code') })
      else
        return sn(nil, { t 'return ', i(1, snip.env.TM_SELECTED_TEXT) })
      end
    end, {}),
    end_node = i(0)
  })),
}
