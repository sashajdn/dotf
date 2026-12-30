local keymap = vim.keymap

local session_cmd = { "tmux", "display-message", "-p", "#{session_name}" }

local function get_claude_pane(session)
  if not session then
    if vim.fn.executable("tmux") == 0 then
      return
    end
    session = vim.fn.system(session_cmd):gsub("%s+", "")
  end
  local pane_file = "/tmp/tmux-claude-" .. session
  local ok, lines = pcall(vim.fn.readfile, pane_file)
  if ok and #lines > 0 then
    return lines[1]
  end
  return nil
end

local function open_claude_pane()
  local file = vim.fn.expand("%:p")
  vim.cmd("silent !tmux-claude-toggle " .. vim.fn.shellescape(file))
end

local function send_to_claude(text, ensure_open)
  if not get_claude_pane() then
    if not ensure_open then
      return
    end
    open_claude_pane()
    -- Delay paste to let Claude boot.
    vim.defer_fn(function()
      send_to_claude(text, false)
    end, 2000)
    return
  end
  local tmpfile = "/tmp/tmux-claude-send"
  local f = io.open(tmpfile, "w")
  f:write(text)
  f:close()
  vim.fn.system("tmux load-buffer " .. tmpfile)
  vim.fn.system("tmux paste-buffer -t " .. get_claude_pane())
end

-- Toggle.
keymap.set("n", "<leader>cc", open_claude_pane, { desc = "Toggle Claude Code" })

-- Send selection.
keymap.set("v", "<leader>cs", function()
  local start_line = vim.fn.line("v")
  local end_line = vim.fn.line(".")
  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end
  local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
  local file = vim.fn.expand("%:p")
  local ft = vim.bo.filetype
  local msg = string.format("`%s:%d-%d`:\n```%s\n%s\n```\n", file, start_line, end_line, ft, table.concat(lines, "\n"))
  send_to_claude(msg, true)
end, { desc = "Send selection to Claude" })

-- Auto buffer context (debounced, written to file for passive consumption).
local claude_context_timer = vim.uv.new_timer()
local claude_last_file
local pending

-- BufEnter runs synchronously inside an LSP jump. Coalesce buffer switches and
-- look up the pane without waiting for a shell or tmux on the editor thread.
local function with_pane(request, callback)
  if request ~= pending then
    return
  end
  pcall(
    vim.system,
    session_cmd,
    { text = true, timeout = 2000 },
    vim.schedule_wrap(function(result)
      if request ~= pending or result.code ~= 0 or not result.stdout then
        return
      end
      local session = result.stdout:gsub("%s+", "")
      if session == "" then
        return
      end
      local pane = get_claude_pane(session)
      if pane then
        callback(session, pane)
      end
    end)
  )
end

local function write_context(file, session)
  local bufs = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted and vim.bo[buf].buftype == "" then
      local name = vim.api.nvim_buf_get_name(buf)
      if name ~= "" then
        table.insert(bufs, name)
      end
    end
  end

  local ctx = io.open("/tmp/claude-nvim-context-" .. session, "w")
  if not ctx then
    return
  end
  ctx:write(string.format("current_buffer: %s\nopen_buffers:\n%s\n", file, table.concat(bufs, "\n")))
  ctx:close()
  claude_last_file = file
end

local function debounce_context(request, session, pane)
  claude_context_timer:start(
    10000,
    0,
    vim.schedule_wrap(function()
      -- The pane may have closed or been replaced during the debounce.
      with_pane(request, function(current, active)
        if current == session and active == pane then
          write_context(request.file, session)
        end
      end)
    end)
  )
end

vim.api.nvim_create_autocmd("BufEnter", {
  group = vim.api.nvim_create_augroup("ClaudeBufferContext", {}),
  callback = function()
    local file = vim.fn.expand("%:p")
    if file == "" then
      return
    end
    if not vim.bo.buflisted or vim.bo.buftype ~= "" then
      return
    end

    local request = { file = file }
    pending = request
    claude_context_timer:stop()
    if file == claude_last_file then
      return
    end

    vim.schedule(function()
      with_pane(request, function(session, pane)
        debounce_context(request, session, pane)
      end)
    end)
  end,
})
