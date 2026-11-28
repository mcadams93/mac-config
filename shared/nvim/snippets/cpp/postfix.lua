local ls = require('luasnip')
local s = ls.snippet
local sn = ls.snippet_node
local t = ls.text_node
local i = ls.insert_node
local f = ls.function_node
local fmt = require('luasnip.extras.fmt').fmt
local c = ls.choice_node
local d = ls.dynamic_node
local extras = require('luasnip.extras')
local l = extras.lambda
local postfix = require('luasnip.extras.postfix').postfix

local match_call_chain = '[%w%.%_%-%*%->%(%)%::]+$'
local match_class = '[%w%.%_%-%<%>%::]+$'

---Split string at the first unmatched parenthesis
---@param str string
---@return string, string
local split_at_open_parenthesis = function(str)
  local open_brackets = 0
  for pos = #str, 1, -1 do
    local char = str:sub(pos, pos)
    if char == ')' then
      open_brackets = open_brackets + 1
    elseif char == '(' then
      open_brackets = open_brackets - 1
    end

    if open_brackets < 0 then
      return str:sub(1, pos), str:sub(pos + 1)
    end
  end

  return '', str
end

return {
  postfix('.mv', {
    l('std::move(' .. l.POSTFIX_MATCH .. ')')
  }),
  postfix({ trig = '.foreach', match_pattern = match_call_chain }, {
    t 'for (', i(1, 'auto'), t ' ', i(2, 'var'), t ' : ', l(l.POSTFIX_MATCH), t { ') {',
    '\t' }, i(0, ''), t { '',
    '}' }
  }),
  postfix({ trig = '.ref', match_pattern = match_call_chain }, {
    f(function(_, parent)
      local before_paren, word = split_at_open_parenthesis(parent.snippet.env.POSTFIX_MATCH)
      return before_paren .. '*' .. word
    end, {})
  }),
  postfix({ trig = '.paren', match_pattern = match_call_chain }, {
    f(function(_, parent)
      local before_paren, word = split_at_open_parenthesis(parent.snippet.env.POSTFIX_MATCH)
      return before_paren .. '(' .. word .. ')'
    end, {})
  }),
  postfix({ trig = '.ptr', match_pattern = match_call_chain }, {
    f(function(_, parent)
      local before_paren, word = split_at_open_parenthesis(parent.snippet.env.POSTFIX_MATCH)
      return before_paren .. '&' .. word
    end, {})
  }),
  postfix({ trig = '.not', match_pattern = match_call_chain }, {
    f(function(_, parent)
      local before_paren, word = split_at_open_parenthesis(parent.snippet.env.POSTFIX_MATCH)
      return before_paren .. '!' .. word
    end, {})
  }),
  postfix({ trig = '.map', match_pattern = match_call_chain }, {
    f(function(_, parent)
      local before_paren, word = split_at_open_parenthesis(parent.snippet.env.POSTFIX_MATCH)
      return before_paren .. word .. ' ? *' .. word .. ' : '
    end, {}), i(1, '/* else */')
  }),
  postfix({ trig = '.make_unique', match_pattern = match_class }, {
    l('std::make_unique<' .. l.POSTFIX_MATCH .. '>('), i(1, 'args'), t ')'
  }),
  postfix({ trig = '.make_shared', match_pattern = match_class }, {
    l('std::make_shared<' .. l.POSTFIX_MATCH .. '>('), i(1, 'args'), t ')'
  })
}
