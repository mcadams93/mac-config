local M = {}

---@param node TSNode
---@param ancestor_type string
---@param max_depth integer
---@return TSNode?
local find_ancestor_node = function(node, ancestor_type, max_depth)
  local ancestor = node
  local depth = 0
  while ancestor:type() ~= ancestor_type and depth <= max_depth do
    local parent = ancestor:parent()
    if parent == nil then
      return
    end

    ancestor = parent
    depth = depth + 1
  end

  return ancestor
end

local destructure_node = function(node)
  local ts = vim.treesitter

  local structure = {}
  for child, id in node:iter_children() do
    structure[id or child:type()] = ts.get_node_text(child, vim.api.nvim_get_current_buf())
  end

  return structure
end

local split_lines = function(lines)
  local result = {}
  for _, line in ipairs(lines) do
    for new_line in line:gmatch('[^\r\n]+') do
      table.insert(result, new_line)
    end
  end

  return result
end

local extract_captures = function(bufnr, node, query_text)
  local ts = vim.treesitter
  local query = ts.query.parse('cpp', query_text)

  local captures = {}

  for id, capture_node, metadata, match in query:iter_captures(node, bufnr) do
    local capture_name = query.captures[id]  -- e.g., "function.name"
    local text = ts.get_node_text(capture_node, bufnr)
    print('' .. match:info() .. ' text=' .. text)
    captures[capture_name] = text
  end

  if next(captures) ~= nil then
    return captures
  end
end

local extract_captures_rev = function(bufnr, node, query_text)
  local ts = vim.treesitter
  local query = ts.query.parse('cpp', query_text)

  local captures = nil

  for _, match, _ in query:iter_matches(node, bufnr, 0, -1, { all = true }) do
    ---@type TSNode?
    local root_node = nil
    local match_captures = {}
    for id, capture_nodes in pairs(match) do
      local capture_name = query.captures[id]
      for _, capture_node in ipairs(capture_nodes) do
        local text = ts.get_node_text(capture_node, bufnr)
        match_captures[capture_name] = text

        if capture_name == 'root_node' then
          root_node = capture_node
        end
      end
    end

    if root_node == nil then
      error('query does not capture @root_node')
    end

    if root_node == node then
      captures = vim.tbl_deep_extend('keep', match_captures, captures or {})
    end
  end

  if captures == nil then
    return
  end

  return captures
end


---@param call_expression_node TSNode
---@return TSNode?
local extract_body_from_immediately_invoked_lambda_expression = function(call_expression_node)
  local query_text = [[
    (call_expression
    function: (lambda_expression
      body: (compound_statement) @body)
    arguments: (argument_list) @arguments (#eq? @arguments "()"))
  ]]

  local ts = vim.treesitter
  local query = ts.query.parse('cpp', query_text)

  for _, match, _ in query:iter_matches(call_expression_node, vim.api.nvim_get_current_buf()) do
    for id, capture_node in ipairs(match) do
      local capture_name = query.captures[id]  -- e.g., "function.name"
      if capture_name == 'body' then
        return capture_node
      end
    end
  end
end

---@param if_statement_node TSNode?
local capture_single_return_if_statement = function(if_statement_node)
  local query = [[
    (if_statement
      condition: (condition_clause
        value: (_) @condition)
      consequence: (compound_statement
        . (return_statement
          (_) @consequence) . )
      alternative: (else_clause
        (compound_statement
          . (return_statement
            (_) @alternative) . ))) @root_node
  ]]

  return extract_captures(vim.api.nvim_get_current_buf(), if_statement_node, query);
end

---@param return_node TSNode?
local replace_return_conditional_expression = function(return_node)
  if return_node == nil then
    return
  end

  local conditional_expression_node = return_node:named_child(0)
  if conditional_expression_node == nil or
      conditional_expression_node:type() ~= 'conditional_expression' then
    return
  end

  local structure = destructure_node(conditional_expression_node);

  local replacement = {
    '\tif (' .. structure.condition .. ') {',
    '\t\t return ' .. structure.consequence .. ';',
    '\t} else {',
    '\t\t return ' .. structure.alternative .. ';',
    '\t}',
  }

  return split_lines(replacement), { target = return_node, format = true }
end

---@param expression_statement_node TSNode?
local replace_conditional_expression_statement = function(expression_statement_node)
  if expression_statement_node == nil then
    return
  end

  local conditional_expression_node = expression_statement_node:named_child(0)
  if conditional_expression_node == nil or
      conditional_expression_node:type() ~= 'conditional_expression' then
    return
  end

  local structure = destructure_node(conditional_expression_node);

  local replacement = {
    'if (' .. structure.condition .. ') {',
    '\t' .. structure.consequence .. ';',
    '} else {',
    '\t' .. structure.alternative .. ';',
    '}',
  }

  return split_lines(replacement), { target = conditional_expression_node, format = true }
end

local replace_conditional_assignment_expression_with_snippet = function(conditional_expression)
  if conditional_expression == nil then
    return
  end

  local structure = destructure_node(conditional_expression)

  local ls = require('luasnip')
  local s = ls.snippet
  local sn = ls.snippet_node
  local t = ls.text_node
  local i = ls.insert_node
  local fmt = require('luasnip.extras.fmt').fmt
  local c = ls.choice_node

  local snippet = s('lambda_initialization', fmt([[
  [&]{return_type}{end_node} {{
    if ({condition}) {{
      return {consequence};
    }} else {{
      return {alternative};
    }}
  }}()
  ]], {
    return_type = c(1, { sn(nil, { t '() -> ', i(1, vim.split('decltype(' .. structure.consequence .. ')', '\n')) }), t '' }),
    end_node = i(0),
    condition = t(vim.split(structure.condition, '\n', { trimempty = true })),
    consequence = t(vim.split(structure.consequence, '\n', { trimempty = true })),
    alternative = t(vim.split(structure.alternative, '\n', { trimempty = true })),
  }))

  return '', {
    format = false,
    target = conditional_expression,
    callback = function()
      ls.snip_expand(snippet)
    end,
  }
end

---@param call_expression TSNode
local replace_immediately_invoked_lambda_expression = function(call_expression)
  local body = extract_body_from_immediately_invoked_lambda_expression(call_expression)

  if not body then
    return
  end

  if body:type() ~= 'compound_statement' and body:named_child_count() > 1 then
    return
  end

  local body_child_node = body:named_child(0)
  if body_child_node == nil then
    return
  end

  if body_child_node:type() == 'if_statement' then
    local if_statement_node = body:named_child(0)
    local if_statement_captures = capture_single_return_if_statement(if_statement_node)

    if not if_statement_captures then
      return
    end

    local replacement = {
      if_statement_captures.condition,
      '? ' .. if_statement_captures.consequence,
      ': ' .. if_statement_captures.alternative
    }

    return split_lines(replacement), {
      format = true,
      target = call_expression,
    }
  end

  if body_child_node:type() == 'return_statement' then
    local return_content_node = body_child_node:named_child(0)
    if return_content_node == nil then
      return
    end

    local return_content = vim.treesitter.get_node_text(return_content_node, vim.api.nvim_get_current_buf())

    return split_lines({ return_content }), {
      target = call_expression,
      format = true,
    }
  end
end

---@param declaration_node TSNode
local modernize_init_declaration = function(declaration_node)
  if (declaration_node:type() ~= 'declaration') then
    return nil
  end

  local query_text = [[
    (declaration
      (storage_class_specifier)? @storage_class
      (type_qualifier)? @qualifier
      type: (_) @type
      (type_qualifier)? @qualifier
      declarator: [
        ; With arguments: Class var{arg0, arg1};
        (init_declarator
          declarator: (identifier) @varname
          value: [
            (argument_list)
            (initializer_list)] @arguments)
        ; Most fexing parse: Class var(arg0);
        (function_declarator
          declarator: (identifier) @varname
          parameters: (parameter_list) @arguments)
        ; Default constructor: Class var;
        (identifier) @varname ])
  ]]

  local captures = extract_captures(vim.api.nvim_get_current_buf(), declaration_node, query_text)

  if captures == nil then
    return
  end

  if captures.arguments == nil then
    captures.arguments = '{}'
  end

  local modernized_declaration_str = string.format('auto %s = %s%s;',
    captures.varname,
    captures.type,
    captures.arguments)

  if captures.qualifier then
    modernized_declaration_str = captures.qualifier .. ' ' .. modernized_declaration_str
  end

  if captures.storage_class then
    modernized_declaration_str = captures.storage_class .. ' ' .. modernized_declaration_str
  end

  return split_lines({ modernized_declaration_str }), {
    target = declaration_node,
    format = true,
  }
end

---@param if_statement_node TSNode
local swap_if_statement_branches = function(if_statement_node)
  if if_statement_node:type() ~= 'if_statement' then
    return
  end

  local query_text = [[
    (if_statement
      .
      "if"
      .
      "constexpr"? @constexpr
      condition: (_) @condition
      consequence: (_) @consequence
      alternative: (else_clause
        (_) @alternative (#not-match? @alternative "^if"))) @root_node
  ]]

  local captures = extract_captures_rev(vim.api.nvim_get_current_buf(), if_statement_node, query_text)

  if captures == nil then
    return
  end

  local constexpr = captures.constexpr
  if constexpr then
    constexpr = ' ' .. constexpr
  else
    constexpr = ''
  end

  return split_lines {
    'if' .. constexpr .. ' ' .. captures.condition .. ' ' .. captures.alternative .. ' else ' .. captures.consequence
  }, {
    target = if_statement_node,
    format = false
  }
end

M.setup = function()
  local ts_node_action = require('ts-node-action')

  ts_node_action.setup {
    cpp = {
      ---@param node TSNode
      ['else_clause'] = function(node)
        local if_statement_node = find_ancestor_node(node, 'if_statement', 1)
        if if_statement_node ~= nil then
          return swap_if_statement_branches(if_statement_node)
        end
      end,
      ---@param node TSNode
      ['lambda_expression'] = function(node)
        if node:parent():type() == 'call_expression' then
          return replace_immediately_invoked_lambda_expression(node:parent())
        end
      end,
      ---@param node TSNode
      ['lambda_capture_specifier'] = function(node)
        if node:parent():type() == 'lambda_expression' then
          local lambda_expression_node = node:parent()
          if lambda_expression_node ~= nil and lambda_expression_node:parent():type() == 'call_expression' then
            return replace_immediately_invoked_lambda_expression(lambda_expression_node:parent())
          end
        end
      end,
      ---@param node TSNode
      ['return_statement'] = function(node)
        return replace_return_conditional_expression(node)
      end,
      ---@param node TSNode
      ['conditional_expression'] = function(node)
        if node:parent():type() == 'return_statement' then
          return replace_return_conditional_expression(node:parent())
        elseif node:parent():type() == 'expression_statement' then
          return replace_conditional_expression_statement(node:parent())
        else
          return replace_conditional_assignment_expression_with_snippet(node);
        end
      end,
      ---@param node TSNode
      ['identifier'] = function(node)
        local declaration_node = find_ancestor_node(node, 'declaration', 2)
        if declaration_node ~= nil then
          return modernize_init_declaration(declaration_node)
        end
      end,
      ['if_statement'] = function(node)
        local convertible_if_query = [[
        (if_statement
          condition: (condition_clause
            value: (_) @condition)
          consequence: (compound_statement
            . (return_statement
              (_) @consequence) . )
          alternative: (else_clause
            (compound_statement
              . (return_statement
                (_) @alternative) . )))
        ]]

        local captures = extract_captures(vim.api.nvim_get_current_buf(), node, convertible_if_query);

        if captures == nil then
          return nil
        end

        local replacement = {
          'return ' .. captures.condition,
          '? ' .. captures.consequence,
          ': ' .. captures.alternative .. ';'
        }

        return split_lines(replacement), {
          format = true,
        }
      end
    },

  }

  local map = require('util').map

  -- Mappings.
  map('n', '<leader>t', ts_node_action.node_action, { desc = 'Treesitter: Trigger node action' })
end

return M
