local M = {}
local map = require('util').map

-- Module-local state
local cached_pr_number = ''
local cached_comments = {}

-- Forward declaration (defined after signs layer)
local refresh_comments_and_signs

--------------------------------------------------------------------------------
-- Data layer
--------------------------------------------------------------------------------

local function trim(s)
  return (s or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

local function get_current_branch()
  return trim(vim.fn.system('git branch --show-current'))
end

local function get_pr_number(branch)
  local pr = trim(vim.fn.system(
    'gh pr list --search "head:' .. branch .. '" --json number --jq ".[0].number"'))
  if vim.v.shell_error ~= 0 or pr == '' or pr == 'null' then
    pr = trim(vim.fn.system('gh pr status --json currentBranch --jq ".currentBranch.number"'))
  end
  if vim.v.shell_error ~= 0 or pr == '' or pr == 'null' then
    pr = trim(vim.fn.system('gh pr view --json number --jq ".number" 2>/dev/null'))
  end
  if vim.v.shell_error ~= 0 or pr == '' or pr == 'null' then
    return ''
  end
  return pr
end

local function get_repo_info()
  return trim(vim.fn.system('gh repo view --json nameWithOwner -q .nameWithOwner'))
end

local function git_root()
  return trim(vim.fn.system('git rev-parse --show-toplevel'))
end

-- Convert an absolute buffer path to a path relative to the git root,
-- so it matches comment.path from the GitHub API regardless of cwd.
local function buf_to_git_path(bufname)
  local root = git_root()
  if root == '' or vim.v.shell_error ~= 0 then
    return vim.fn.fnamemodify(bufname, ':.')
  end
  local abs = vim.fn.fnamemodify(bufname, ':p')
  if abs:sub(1, #root) == root then
    return abs:sub(#root + 2) -- +2 to skip the trailing /
  end
  return vim.fn.fnamemodify(bufname, ':.')
end

local function parse_diff_hunk(diff_hunk, comment)
  if not diff_hunk or diff_hunk == '' then return 0 end

  local new_start = diff_hunk:match('@@ %-%d+,?%d* %+(%d+),?%d* @@')
  if not new_start then return 0 end
  local hunk_start = tonumber(new_start)

  local lines = vim.split(diff_hunk, '\n')
  local line_offset = 0
  local found_comment = false

  for i = 2, #lines do
    local line = lines[i]
    if line:sub(1, 2) == '@@' then goto continue end
    if line:sub(1, 1) ~= '-' then
      line_offset = line_offset + 1
    end
    if comment.original_position and i - 1 == comment.original_position then
      found_comment = true
      break
    end
    ::continue::
  end

  if found_comment and line_offset > 0 then
    return hunk_start + line_offset - 1
  end
  return hunk_start
end

local function get_comment_line(comment)
  if comment.line and comment.line ~= vim.NIL then
    return comment.line
  end
  if comment.diff_hunk and comment.diff_hunk ~= '' then
    local parsed = parse_diff_hunk(comment.diff_hunk, comment)
    if parsed > 0 then return parsed end
  end
  if comment.original_line and comment.original_line ~= vim.NIL then
    return comment.original_line
  end
  if comment.start_line and comment.start_line ~= vim.NIL then
    return comment.start_line
  end
  return 1
end

local function is_comment_resolved(comment)
  if comment.resolved_at ~= nil and comment.resolved_at ~= vim.NIL then return true end
  if comment.resolved == true then return true end
  if comment.is_resolved == true then return true end
  return false
end

local function fetch_pr_comments(pr_number, force_refresh)
  if not force_refresh and cached_pr_number == pr_number and #cached_comments > 0 then
    vim.api.nvim_echo(
      { { 'Using cached comments for PR #' .. pr_number .. ' (use :PRCommentsReload to refresh)', 'None' } }, false, {})
    return cached_comments
  end

  local repo_info = get_repo_info()
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_err_writeln('Failed to get repository info')
    return {}
  end

  local json_output = vim.fn.system('gh api repos/' .. repo_info .. '/pulls/' .. pr_number .. '/comments')
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_err_writeln('Failed to fetch PR comments')
    return {}
  end

  local ok, all_comments = pcall(vim.fn.json_decode, json_output)
  if not ok or type(all_comments) ~= 'table' then
    vim.api.nvim_err_writeln('Failed to parse JSON response')
    return {}
  end

  local comments = {}

  -- Enrich with GraphQL thread/reply/resolved data
  local parts = vim.split(repo_info, '/')
  local owner, repo = parts[1], parts[2]
  local query = string.format(
    'query { repository(owner:"%s", name:"%s") { pullRequest(number:%d) { reviewThreads(first:100) { nodes { id isResolved comments(first:50) { nodes { id databaseId body author { login } createdAt } } } } } } }',
    owner, repo, tonumber(pr_number))

  local gql_result = vim.fn.system('gh api graphql --field query=' .. vim.fn.shellescape(query))

  if vim.v.shell_error == 0 then
    local gql_ok, data = pcall(vim.fn.json_decode, gql_result)
    if gql_ok and data and data.data then
      local threads = data.data.repository.pullRequest.reviewThreads.nodes
      local reply_ids = {}
      local thread_map = {}

      for _, thread in ipairs(threads) do
        if thread.comments and thread.comments.nodes and #thread.comments.nodes > 0 then
          local starter_id = thread.comments.nodes[1].databaseId
          thread_map[starter_id] = { isResolved = thread.isResolved, replies = {} }

          if #thread.comments.nodes > 1 then
            for i = 2, #thread.comments.nodes do
              local reply = thread.comments.nodes[i]
              reply_ids[reply.databaseId] = true
              table.insert(thread_map[starter_id].replies, {
                author = (reply.author and reply.author.login) or 'Unknown',
                body = reply.body or '',
                created_at = reply.createdAt or '',
              })
            end
          end
        end
      end

      for _, comment in ipairs(all_comments) do
        if not reply_ids[comment.id] then
          if thread_map[comment.id] then
            comment.is_resolved = thread_map[comment.id].isResolved
            comment.replies = thread_map[comment.id].replies
          else
            comment.is_resolved = false
            comment.replies = {}
          end
          table.insert(comments, comment)
        end
      end
    else
      vim.api.nvim_echo({ { 'Warning: Could not fetch thread data, showing all comments', 'WarningMsg' } }, false, {})
      for _, comment in ipairs(all_comments) do
        comment.is_resolved = false
        comment.replies = {}
      end
      comments = all_comments
    end
  else
    for _, comment in ipairs(all_comments) do
      comment.is_resolved = false
      comment.replies = {}
    end
    comments = all_comments
  end

  cached_pr_number = pr_number
  cached_comments = comments
  return comments
end

local function find_thread_for_comment(comment_id, pr_number)
  local repo_info = get_repo_info()
  local parts = vim.split(repo_info, '/')
  local owner, repo = parts[1], parts[2]

  local query = string.format(
    'query { repository(owner:"%s", name:"%s") { pullRequest(number:%d) { reviewThreads(first:100) { nodes { id isResolved comments(first:100) { nodes { id databaseId } } } } } } }',
    owner, repo, tonumber(pr_number))

  local result = vim.fn.system('gh api graphql --field query=' .. vim.fn.shellescape(query))
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_err_writeln('Failed to fetch thread information')
    return nil, nil
  end

  local ok, data = pcall(vim.fn.json_decode, result)
  if not ok or not data or not data.data then
    vim.api.nvim_err_writeln('Failed to parse GraphQL response')
    return nil, nil
  end

  local threads = data.data.repository.pullRequest.reviewThreads.nodes
  for _, thread in ipairs(threads) do
    for _, tc in ipairs(thread.comments.nodes) do
      if tc.databaseId == comment_id then
        return thread.id, thread.isResolved
      end
    end
  end

  vim.api.nvim_err_writeln('Could not find thread for this comment')
  return nil, nil
end

local function ensure_pr_number()
  local pr_number = cached_pr_number
  if pr_number == '' then
    local branch = get_current_branch()
    pr_number = get_pr_number(branch)
    if pr_number == '' then
      vim.api.nvim_err_writeln('Could not determine PR number')
      return nil
    end
  end
  return pr_number
end

local function post_immediate_reply(comment, reply_text)
  local pr_number = ensure_pr_number()
  if not pr_number then return end

  local repo_info = get_repo_info()
  local json_body = vim.fn.json_encode({ body = reply_text })

  local cmd = string.format('gh api -X POST repos/%s/pulls/%s/comments/%s/replies --input -',
    repo_info, pr_number, tostring(comment.id))
  vim.notify('Posting reply...', vim.log.levels.INFO)
  local result = vim.fn.system(cmd, json_body)

  if vim.v.shell_error ~= 0 then
    if result:match('pending review') or result:match('Unprocessable Entity') then
      vim.notify('Detected pending review, trying in_reply_to...', vim.log.levels.INFO)

      local line_val = (comment.line and comment.line ~= vim.NIL) and comment.line or comment.original_line
      local review_comment_json = vim.fn.json_encode({
        body = reply_text,
        path = comment.path,
        line = line_val,
        side = comment.side or 'RIGHT',
        in_reply_to = comment.id,
      })
      local add_cmd = string.format('gh api -X POST repos/%s/pulls/%s/comments --input -', repo_info, pr_number)
      result = vim.fn.system(add_cmd, review_comment_json)

      if vim.v.shell_error == 0 then
        vim.notify('Reply posted (added to pending review).', vim.log.levels.INFO)
      else
        vim.notify('Creating new review with comment...', vim.log.levels.INFO)
        local review_json = vim.fn.json_encode({
          body = '',
          event = 'PENDING',
          comments = { {
            path = comment.path,
            line = line_val,
            side = comment.side or 'RIGHT',
            body = reply_text,
          } },
        })
        local rev_cmd = string.format('gh api -X POST repos/%s/pulls/%s/reviews --input -', repo_info, pr_number)
        result = vim.fn.system(rev_cmd, review_json)

        if vim.v.shell_error == 0 then
          local rev_ok, review_data = pcall(vim.fn.json_decode, result)
          if rev_ok and review_data and review_data.id then
            local submit_json = vim.fn.json_encode({ body = '', event = 'COMMENT' })
            local submit_cmd = string.format('gh api -X POST repos/%s/pulls/%s/reviews/%s/events --input -',
              repo_info, pr_number, tostring(review_data.id))
            vim.fn.system(submit_cmd, submit_json)
          end
        end
      end
    else
      local line_val = (comment.line and comment.line ~= vim.NIL) and comment.line or comment.original_line
      local review_json = vim.fn.json_encode({
        body = '',
        event = 'COMMENT',
        comments = { {
          path = comment.path,
          line = line_val,
          side = comment.side or 'RIGHT',
          body = reply_text,
        } },
      })
      local rev_cmd = string.format('gh api -X POST repos/%s/pulls/%s/reviews --input -', repo_info, pr_number)
      vim.fn.system(rev_cmd, review_json)
    end
  end

  if vim.v.shell_error == 0 then
    vim.notify('Reply posted!', vim.log.levels.INFO)
  else
    vim.api.nvim_err_writeln('Failed to post reply: ' .. result)
  end
end

local function post_pending_reply(comment, reply_text)
  local pr_number = ensure_pr_number()
  if not pr_number then return end

  local repo_info = get_repo_info()
  local line_val = (comment.line and comment.line ~= vim.NIL) and comment.line or comment.original_line
  local review_json = vim.fn.json_encode({
    body = '',
    event = 'PENDING',
    comments = { {
      path = comment.path,
      line = line_val,
      side = comment.side or 'RIGHT',
      body = reply_text,
    } },
  })
  local cmd = string.format('gh api -X POST repos/%s/pulls/%s/reviews --input -', repo_info, pr_number)
  vim.notify('Creating pending reply...', vim.log.levels.INFO)
  vim.fn.system(cmd, review_json)

  if vim.v.shell_error == 0 then
    vim.notify('Pending reply created. Use :PRSubmitReview to submit.', vim.log.levels.INFO)
  else
    vim.api.nvim_err_writeln('Failed to create pending reply')
  end
end

local function resolve_comment_api(comment)
  local pr_number = ensure_pr_number()
  if not pr_number then return end

  local thread_id, is_already_resolved = find_thread_for_comment(comment.id, pr_number)
  if not thread_id then return end

  if is_already_resolved then
    vim.notify('Thread is already resolved', vim.log.levels.INFO)
    return
  end

  local mutation = vim.fn.json_encode({
    query = 'mutation($threadId: ID!) { resolveReviewThread(input: {threadId: $threadId}) { thread { isResolved } } }',
    variables = { threadId = thread_id },
  })

  vim.notify('Resolving thread...', vim.log.levels.INFO)
  vim.fn.system('gh api graphql --input -', mutation)

  if vim.v.shell_error == 0 then
    vim.notify('Thread resolved', vim.log.levels.INFO)
    comment.is_resolved = true
  else
    vim.api.nvim_err_writeln('Failed to resolve thread')
  end
end

local function unresolve_comment_api(comment)
  local pr_number = ensure_pr_number()
  if not pr_number then return end

  local thread_id, is_resolved = find_thread_for_comment(comment.id, pr_number)
  if not thread_id then return end

  if not is_resolved then
    vim.notify('Thread is already unresolved', vim.log.levels.INFO)
    return
  end

  local mutation = vim.fn.json_encode({
    query = 'mutation($threadId: ID!) { unresolveReviewThread(input: {threadId: $threadId}) { thread { isResolved } } }',
    variables = { threadId = thread_id },
  })

  vim.notify('Unresolving thread...', vim.log.levels.INFO)
  vim.fn.system('gh api graphql --input -', mutation)

  if vim.v.shell_error == 0 then
    vim.notify('Thread unresolved', vim.log.levels.INFO)
    comment.is_resolved = false
  else
    vim.api.nvim_err_writeln('Failed to unresolve thread')
  end
end

local function submit_review()
  local pr_number = ensure_pr_number()
  if not pr_number then return end

  local repo_info = get_repo_info()
  local result = vim.fn.system('gh api repos/' .. repo_info .. '/pulls/' .. pr_number .. '/reviews')
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_err_writeln('Failed to fetch reviews')
    return
  end

  local ok, reviews = pcall(vim.fn.json_decode, result)
  if not ok or type(reviews) ~= 'table' then
    vim.api.nvim_err_writeln('Failed to parse reviews')
    return
  end

  local pending_review = nil
  for _, review in ipairs(reviews) do
    if review.state == 'PENDING' then
      pending_review = review
      break
    end
  end

  if not pending_review then
    vim.notify('No pending review found', vim.log.levels.WARN)
    return
  end

  vim.ui.select({ 'APPROVE', 'COMMENT', 'REQUEST_CHANGES' }, { prompt = 'Review type: ' }, function(choice)
    if not choice then return end
    vim.ui.input({ prompt = 'Review body (optional): ' }, function(body)
      local submit_json = vim.fn.json_encode({ event = choice, body = body or '' })
      local cmd = string.format('gh api -X POST repos/%s/pulls/%s/reviews/%s/events --input -',
        repo_info, pr_number, tostring(pending_review.id))
      vim.fn.system(cmd, submit_json)
      if vim.v.shell_error == 0 then
        vim.notify('Review submitted as ' .. choice, vim.log.levels.INFO)
        refresh_comments_and_signs()
      else
        vim.api.nvim_err_writeln('Failed to submit review')
      end
    end)
  end)
end

--------------------------------------------------------------------------------
-- Signs layer
--------------------------------------------------------------------------------

local sign_group = 'PRComments'
local sign_name = 'PRComment'

local function define_signs()
  vim.fn.sign_define(sign_name, { text = '󰅺', texthl = 'DiagnosticInfo' })
end

local function clear_signs(bufnr)
  if bufnr then
    vim.fn.sign_unplace(sign_group, { buffer = bufnr })
  else
    vim.fn.sign_unplace(sign_group)
  end
end

local function place_signs(bufnr)
  clear_signs(bufnr)
  if #cached_comments == 0 then return end

  local bufname = vim.api.nvim_buf_get_name(bufnr)
  if bufname == '' then return end
  local rel_path = buf_to_git_path(bufname)

  for _, comment in ipairs(cached_comments) do
    if comment.path == rel_path then
      local lnum = get_comment_line(comment)
      vim.fn.sign_place(0, sign_group, sign_name, bufnr, { lnum = lnum, priority = 20 })
    end
  end
end

local function update_all_signs()
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) and vim.api.nvim_buf_get_name(bufnr) ~= '' then
      place_signs(bufnr)
    end
  end
end

local function get_comments_at(file, line)
  local result = {}
  for _, comment in ipairs(cached_comments) do
    if comment.path == file and get_comment_line(comment) == line then
      table.insert(result, comment)
    end
  end
  return result
end

local function next_comment()
  local bufnr = vim.api.nvim_get_current_buf()
  local placed = vim.fn.sign_getplaced(bufnr, { group = sign_group })
  if not placed or #placed == 0 or not placed[1].signs or #placed[1].signs == 0 then
    vim.notify('No PR comments in this buffer', vim.log.levels.INFO)
    return
  end

  local signs = placed[1].signs
  table.sort(signs, function(a, b) return a.lnum < b.lnum end)

  local cursor_line = vim.api.nvim_win_get_cursor(0)[1]
  for _, s in ipairs(signs) do
    if s.lnum > cursor_line then
      vim.api.nvim_win_set_cursor(0, { s.lnum, 0 })
      return
    end
  end
  -- Wrap around
  vim.api.nvim_win_set_cursor(0, { signs[1].lnum, 0 })
end

local function prev_comment()
  local bufnr = vim.api.nvim_get_current_buf()
  local placed = vim.fn.sign_getplaced(bufnr, { group = sign_group })
  if not placed or #placed == 0 or not placed[1].signs or #placed[1].signs == 0 then
    vim.notify('No PR comments in this buffer', vim.log.levels.INFO)
    return
  end

  local signs = placed[1].signs
  table.sort(signs, function(a, b) return a.lnum < b.lnum end)

  local cursor_line = vim.api.nvim_win_get_cursor(0)[1]
  for i = #signs, 1, -1 do
    if signs[i].lnum < cursor_line then
      vim.api.nvim_win_set_cursor(0, { signs[i].lnum, 0 })
      return
    end
  end
  -- Wrap around
  vim.api.nvim_win_set_cursor(0, { signs[#signs].lnum, 0 })
end

--------------------------------------------------------------------------------
-- Floating comment pane
--------------------------------------------------------------------------------

refresh_comments_and_signs = function()
  cached_pr_number = ''
  cached_comments = {}
  local branch = get_current_branch()
  local pr = get_pr_number(branch)
  if pr ~= '' then
    fetch_pr_comments(pr, true)
    update_all_signs()
  end
end

local function open_comment_float(file, lnum)
  local comments = get_comments_at(file, lnum)
  if #comments == 0 then
    vim.notify('No PR comments on this line', vim.log.levels.INFO)
    return
  end

  local lines = {}
  for ci, comment in ipairs(comments) do
    local author = (comment.user and comment.user.login) or 'Unknown'
    local created = comment.created_at or ''
    table.insert(lines, '── @' .. author .. ' · ' .. created .. ' ──')
    table.insert(lines, '')
    for _, bl in ipairs(vim.split(comment.body or '', '\n')) do
      table.insert(lines, bl)
    end

    if comment.replies and #comment.replies > 0 then
      for _, reply in ipairs(comment.replies) do
        table.insert(lines, '')
        table.insert(lines, '  ↪ @' .. reply.author .. ' · ' .. (reply.created_at or ''))
        for _, rl in ipairs(vim.split(reply.body or '', '\n')) do
          table.insert(lines, '  ' .. rl)
        end
      end
    end

    if is_comment_resolved(comment) then
      table.insert(lines, '  ✓ Resolved')
    end

    if ci < #comments then
      table.insert(lines, '')
    end
  end

  table.insert(lines, '')
  table.insert(lines, '[r] Reply  [p] Pending  [R] Resolve  [U] Unresolve  [q] Close')

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = 'markdown'

  local editor_width = vim.o.columns
  local editor_height = vim.o.lines
  local w = math.min(80, editor_width - 4)
  local h = math.min(#lines, math.floor(editor_height * 0.6))

  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'cursor',
    row = 1,
    col = 0,
    width = w,
    height = h,
    border = 'rounded',
    title = ' PR Comments ',
    title_pos = 'center',
  })

  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
  vim.wo[win].cursorline = false
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = 'no'

  local first_comment = comments[1]

  local function close_float()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end

  local bopts = { buffer = buf, silent = true, nowait = true }
  vim.keymap.set('n', 'q', close_float, bopts)
  vim.keymap.set('n', '<Esc>', close_float, bopts)

  vim.keymap.set('n', 'r', function()
    close_float()
    vim.ui.input({ prompt = 'Reply: ' }, function(text)
      if text and text ~= '' then
        post_immediate_reply(first_comment, text)
        refresh_comments_and_signs()
      end
    end)
  end, bopts)

  vim.keymap.set('n', 'p', function()
    close_float()
    vim.ui.input({ prompt = 'Pending reply: ' }, function(text)
      if text and text ~= '' then
        post_pending_reply(first_comment, text)
        refresh_comments_and_signs()
      end
    end)
  end, bopts)

  vim.keymap.set('n', 'R', function()
    close_float()
    resolve_comment_api(first_comment)
    refresh_comments_and_signs()
  end, bopts)

  vim.keymap.set('n', 'U', function()
    close_float()
    unresolve_comment_api(first_comment)
    refresh_comments_and_signs()
  end, bopts)
end

local function show_comments_at_cursor()
  local bufname = vim.api.nvim_buf_get_name(0)
  if bufname == '' then
    vim.notify('Buffer has no file', vim.log.levels.WARN)
    return
  end
  local rel_path = buf_to_git_path(bufname)
  local lnum = vim.api.nvim_win_get_cursor(0)[1]
  open_comment_float(rel_path, lnum)
end

--------------------------------------------------------------------------------
-- Telescope picker
--------------------------------------------------------------------------------

local function open_telescope_picker(opts)
  opts = opts or {}
  local show_resolved = opts.show_resolved or false

  local branch = get_current_branch()
  local pr_number = get_pr_number(branch)
  if pr_number == '' then
    vim.notify('No PR found for branch: ' .. branch, vim.log.levels.ERROR)
    return
  end

  local comments = fetch_pr_comments(pr_number, false)
  if #comments == 0 then
    vim.notify('No comments on PR #' .. pr_number, vim.log.levels.INFO)
    return
  end

  local filtered = {}
  for _, c in ipairs(comments) do
    if show_resolved or not is_comment_resolved(c) then
      table.insert(filtered, c)
    end
  end

  if #filtered == 0 then
    vim.notify('All comments are resolved. Use :PRCommentsAll to show them.', vim.log.levels.INFO)
    return
  end

  update_all_signs()

  local dropdown_theme = require('plugins/telescope_dropdown_theme')
  local pickers = require('telescope.pickers')
  local finders = require('telescope.finders')
  local actions = require('telescope.actions')
  local action_state = require('telescope.actions.state')
  local conf = require('telescope.config').values
  local entry_display = require('telescope.pickers.entry_display')

  local picker_opts = dropdown_theme.get_dropdown_base({})

  local displayer = entry_display.create {
    separator = ' │ ',
    items = {
      { width = 30 },
      { width = 15 },
      { remaining = true },
    },
  }

  local make_display = function(entry)
    local c = entry.value
    local author = (c.user and c.user.login) or 'Unknown'
    local body_preview = (c.body or ''):gsub('\n', ' '):gsub('%s+', ' ')
    if #body_preview > 60 then body_preview = body_preview:sub(1, 57) .. '...' end
    local resolved_prefix = is_comment_resolved(c) and '[✓] ' or ''
    local file_line = c.path .. ':' .. tostring(get_comment_line(c))

    return displayer {
      { file_line, 'TelescopeResultsIdentifier' },
      { resolved_prefix .. '@' .. author, 'TelescopeResultsComment' },
      { body_preview },
    }
  end

  pickers.new(picker_opts, {
    prompt_title = 'PR #' .. pr_number .. ' Comments',
    finder = finders.new_table {
      results = filtered,
      entry_maker = function(c)
        local lnum = get_comment_line(c)
        local root = git_root()
        local abs_path = (root ~= '' and vim.v.shell_error == 0)
          and (root .. '/' .. c.path) or c.path
        return {
          value = c,
          display = make_display,
          ordinal = c.path .. ':' .. tostring(lnum) .. ' ' .. ((c.user and c.user.login) or '') .. ' ' .. (c.body or ''),
          filename = abs_path,
          lnum = lnum,
        }
      end,
    },
    sorter = conf.generic_sorter({}),
    previewer = conf.grep_previewer({}),
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        actions.close(prompt_bufnr)
        local selection = action_state.get_selected_entry()
        if selection then
          vim.cmd('edit ' .. vim.fn.fnameescape(selection.filename))
          vim.api.nvim_win_set_cursor(0, { selection.lnum, 0 })
          vim.defer_fn(function()
            local rel_path = buf_to_git_path(selection.filename)
            open_comment_float(rel_path, selection.lnum)
          end, 100)
        end
      end)
      return true
    end,
  }):find()
end

--------------------------------------------------------------------------------
-- Setup
--------------------------------------------------------------------------------

M.setup = function()
  define_signs()

  vim.api.nvim_create_user_command('PRComments', function(o)
    local arg = o.args or ''
    if arg == 'reload' or arg == 'refresh' then
      cached_pr_number = ''
      cached_comments = {}
      clear_signs()
      open_telescope_picker()
    elseif arg == 'all' then
      open_telescope_picker({ show_resolved = true })
    else
      open_telescope_picker()
    end
  end, { nargs = '?' })
  vim.api.nvim_create_user_command('PRCommentsReload', function()
    cached_pr_number = ''
    cached_comments = {}
    clear_signs()
    open_telescope_picker()
  end, {})
  vim.api.nvim_create_user_command('PRCommentsAll', function()
    open_telescope_picker({ show_resolved = true })
  end, {})
  vim.api.nvim_create_user_command('PRCommentFloat', show_comments_at_cursor, {})
  vim.api.nvim_create_user_command('PRSubmitReview', submit_review, {})

  map('n', '<leader>prc', '<cmd>PRComments<CR>', { desc = 'PR: Open comments (Telescope)' })
  map('n', '<leader>prr', '<cmd>PRCommentsReload<CR>', { desc = 'PR: Reload comments' })
  map('n', '<leader>pra', '<cmd>PRCommentsAll<CR>', { desc = 'PR: Show all comments' })
  map('n', '<leader>prd', '<cmd>PRCommentFloat<CR>', { desc = 'PR: Comment details at cursor' })
  map('n', '<leader>prs', '<cmd>PRSubmitReview<CR>', { desc = 'PR: Submit review' })
  map('n', ']p', next_comment, { desc = 'PR: Next comment' })
  map('n', '[p', prev_comment, { desc = 'PR: Previous comment' })

  vim.api.nvim_create_autocmd('BufEnter', {
    group = vim.api.nvim_create_augroup('PRCommentSigns', { clear = true }),
    callback = function(ev)
      if #cached_comments > 0 then
        place_signs(ev.buf)
      end
    end,
  })
end

return M
