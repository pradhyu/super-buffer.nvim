local M = {}

M._buf = nil
M._win = nil
M._line_actions = {}
M._ns = vim.api.nvim_create_namespace("buffer_buddy_help")
M._augroup = vim.api.nvim_create_augroup("BufferBuddyCheatsheet", { clear = true })

local function hl_fg(name, fallback)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
  return (ok and hl and hl.fg) or fallback
end

function M.setup_highlights()
  local normal_fg = hl_fg("NormalFloat", hl_fg("Normal", nil))
  local defs = {
    BufferBuddyHelpIcon = { fg = hl_fg("Keyword", 0xbe95ff), bold = true },
    BufferBuddyHelpTitle = { fg = hl_fg("Title", 0x8cb6ff), bold = true },
    BufferBuddyHelpRule = { fg = hl_fg("FloatBorder", hl_fg("Comment", 0x6e6f70)) },
    BufferBuddyHelpSec1 = { fg = hl_fg("DiagnosticInfo", 0x78a9ff), bold = true },
    BufferBuddyHelpSec2 = { fg = hl_fg("DiagnosticOk", 0x25be6a), bold = true },
    BufferBuddyHelpSec3 = { fg = hl_fg("DiagnosticWarn", 0xe0af68), bold = true },
    BufferBuddyHelpSec4 = { fg = hl_fg("DiagnosticError", 0xee5396), bold = true },
    BufferBuddyHelpSec5 = { fg = hl_fg("DiagnosticHint", 0x3ddbd9), bold = true },
    BufferBuddyHelpKey = { fg = hl_fg("Identifier", 0x33b1ff), bold = true },
    BufferBuddyHelpSpecialKey = { fg = hl_fg("Constant", 0x5ae0df), bold = true },
    BufferBuddyHelpCmd = { fg = hl_fg("Keyword", 0xbe95ff), bold = true },
    BufferBuddyHelpSep = { fg = hl_fg("Comment", 0x6e6f70) },
    BufferBuddyHelpDesc = { fg = normal_fg },
    BufferBuddyHelpNote = { fg = hl_fg("Comment", 0x8890a0), italic = true },
    BufferBuddyHelpFooterKey = { fg = hl_fg("DiagnosticOk", 0x25be6a), bold = true },
    BufferBuddyHelpFooterText = { fg = hl_fg("Comment", 0x8890a0) },
  }
  for group, spec in pairs(defs) do
    pcall(vim.api.nvim_set_hl, 0, group, spec)
  end
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = M._augroup,
  callback = M.setup_highlights,
})

local function add_hl(buf, row0, cs, ce, group)
  if ce > cs then
    pcall(vim.api.nvim_buf_set_extmark, buf, M._ns, row0, cs, { end_row = row0, end_col = ce, hl_group = group })
  end
end

local function highlight_key(buf, row0, start_col, key_str)
  local ke = start_col + #key_str
  if key_str:sub(1, 1) == ":" then
    add_hl(buf, row0, start_col, ke, "BufferBuddyHelpCmd")
    return
  end
  add_hl(buf, row0, start_col, ke, "BufferBuddyHelpKey")
  local pos = 1
  while true do
    local s, e = key_str:find("<[^>]+>", pos)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "BufferBuddyHelpSpecialKey")
    pos = e + 1
  end
  pos = 1
  while true do
    local s, e = key_str:find(" / ", pos, true)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "BufferBuddyHelpSep")
    pos = e + 1
  end
end

local function highlight_desc(buf, row0, start_col, desc_str)
  add_hl(buf, row0, start_col, start_col + #desc_str, "BufferBuddyHelpDesc")
  local pos = 1
  while true do
    local s, e = desc_str:find("%b()", pos)
    if not s then break end
    add_hl(buf, row0, start_col + s - 1, start_col + e, "BufferBuddyHelpNote")
    pos = e + 1
  end
end

function M.close()
  if M._win and vim.api.nvim_win_is_valid(M._win) then
    pcall(vim.api.nvim_win_close, M._win, true)
  end
  M._win = nil
  if M._buf and vim.api.nvim_buf_is_valid(M._buf) then
    pcall(vim.api.nvim_buf_delete, M._buf, { force = true })
  end
  M._buf = nil
  M._line_actions = {}
end

function M.open()
  M.close()
  M.setup_highlights()

  local bb = require("buffer_buddy")

  local sections = {
    {
      title = "Dashboard, Workspaces & Tab Scoping",
      icon = "󰓩",
      hl = "BufferBuddyHelpSec1",
      items = {
        { key = "<leader>BB", desc = "Open Interactive BufferBuddy HUD Dashboard", run = function() bb.open_hud() end },
        { key = "<leader>Bb", desc = "Toggle Buffer Breadcrumbs Winbar", run = function() bb.toggle_breadcrumbs() end },
        { key = "<leader>Bt / <leader>BT", desc = "Search & Switch Workspace Tabs (Picker)", run = function() bb.select_tab() end },
        { key = "<leader>Bn / <leader>BN", desc = "Rename Workspace Tab / Create New Tab", run = function() bb.rename_tab_interactive() end },
        { key = "<leader>Bm", desc = "Move Current Buffer to Target Tab", run = function() bb.move_buffer_interactive() end },
        { key = "[B / ]B", desc = "Cycle Prev / Next Buffer in Workspace Tab", run = function() bb.next_tab_buffer() end },
        { key = "<leader>Bx", desc = "Safe Close Tab & Clean Exclusive Buffers", run = function() bb.close_tab_confirm() end },
      },
    },
    {
      title = "Buffer Pinning & Hygiene Sweeps",
      icon = "󰐃",
      hl = "BufferBuddyHelpSec2",
      items = {
        { key = "<leader>Bp", desc = "Toggle Local Tab Pin (Protects from Sweeps)", run = function() bb.toggle_pin() end },
        { key = "<leader>BP", desc = "Toggle Global Pin (Visible Across All Tabs)", run = function() bb.toggle_global_pin() end },
        { key = "<leader>Bu", desc = "Sweep Unmodified Buffers in Current Tab", run = function() bb.close_tab_unmodified() end },
        { key = "<leader>Bc", desc = "Close Current Buffer Safely (Respects Pins)", run = function() bb.close_current() end },
        { key = "<leader>BC", desc = "Close All Unmodified Buffers Across All Tabs", run = function() bb.close_unmodified() end },
        { key = "<leader>Bo / <leader>Bh", desc = "Close Other Buffers / Close Hidden Buffers", run = function() bb.close_hidden() end },
        { key = ":BufferSweep dead", desc = "Sweep Deleted-on-Disk Dead Buffers", run = function() bb.close_dead() end },
      },
    },
    {
      title = "Diffs, Snapshots & Scratchpads",
      icon = "󰆓",
      hl = "BufferBuddyHelpSec3",
      items = {
        { key = "<leader>Bd", desc = "Diff Current Buffer Against File on Disk", run = function() bb.diff_disk() end },
        { key = "<leader>BD", desc = "Diff Current Buffer Against System Clipboard", run = function() bb.diff_clipboard() end },
        { key = "<leader>Bs", desc = "Open Scratchpad Picker (Markdown/Lua/SQL/JSON)", run = function() bb.select_scratchpad() end },
        { key = "<leader>BS", desc = "Create Named In-Memory Buffer Snapshot", run = function() bb.create_snapshot() end },
        { key = "<leader>BR", desc = "Restore Buffer from Snapshot Checkpoint", run = function() bb.select_snapshot() end },
      },
    },
    {
      title = "Buffer Transforms & Commands",
      icon = "󰁨",
      hl = "BufferBuddyHelpSec4",
      items = {
        { key = ":BufferJSON", desc = "Format / Prettify JSON Buffer or Selection", run = function() bb.json_format() end },
        { key = ":BufferTransform trim", desc = "Trim Trailing Whitespace Across Buffer", run = function() bb.trim_whitespace() end },
        { key = ":BufferTransform dedup", desc = "Remove Duplicate Lines (Preserves Order)", run = function() bb.dedup_lines() end },
        { key = ":BufferTransform table", desc = "Format Markdown Table Columns Cleanly", run = function() bb.format_markdown_table() end },
        { key = "<leader>B? / :BufferHelp", desc = "Open This Colorful Cheatsheet Anywhere", run = function() M.open() end },
      },
    },
    {
      title = "Inside BufferBuddy HUD (<leader>BB)",
      icon = "󰍉",
      hl = "BufferBuddyHelpSec5",
      items = {
        { key = "p / P", desc = "Toggle Local / Global Pin on Active Buffer" },
        { key = "n / N / m / x / 1-9", desc = "Rename / New / Move / Close / Jump Workspace Tab" },
        { key = "w / j / J / d / t / b", desc = "Trim / JSON Format / Minify / Dedup / Table / Breadcrumbs" },
        { key = "D / C / S / R", desc = "Diff Disk / Clipboard / Create Snapshot / Restore" },
        { key = "u / U / H / O / ?", desc = "Sweep Tab / All / Hidden / Others / Open Help" },
      },
    },
  }

  local lines = {}
  local hl_ops = {}
  local first_action_row = nil
  M._line_actions = {}

  local icon = "󰓩"
  local header = "  " .. icon .. "  SuperBuffer (BufferBuddy) Interactive Cheatsheet"
  table.insert(lines, header)
  table.insert(hl_ops, { kind = "header", row0 = #lines - 1, icon_end = 2 + #icon, len = #header })

  local rule = "  " .. string.rep("═", 76)
  table.insert(lines, rule)
  table.insert(hl_ops, { kind = "rule", row0 = #lines - 1, len = #rule })

  local key_col_w = 26
  local bullet = "•"
  local prefix = "    " .. bullet .. " "

  for _, sec in ipairs(sections) do
    table.insert(lines, "")
    local sec_line = string.format("  ▸ %s  %s", sec.icon, sec.title)
    table.insert(lines, sec_line)
    table.insert(hl_ops, { kind = "section", row0 = #lines - 1, hl = sec.hl, len = #sec_line })

    for _, item in ipairs(sec.items) do
      local pad = string.rep(" ", math.max(0, key_col_w - #item.key))
      local row_line = prefix .. item.key .. pad .. "  " .. item.desc
      table.insert(lines, row_line)
      local row1 = #lines
      if item.run then
        M._line_actions[row1] = item.run
        if not first_action_row then first_action_row = row1 end
      end
      table.insert(hl_ops, {
        kind = "item",
        row0 = row1 - 1,
        sec_hl = sec.hl,
        bullet_start = 4,
        bullet_end = 4 + #bullet,
        key_start = #prefix,
        key = item.key,
        desc_start = #prefix + #item.key + #pad + 2,
        desc = item.desc,
      })
    end
  end

  table.insert(lines, "")
  local bot_rule = "  " .. string.rep("─", 76)
  table.insert(lines, bot_rule)
  table.insert(hl_ops, { kind = "rule", row0 = #lines - 1, len = #bot_rule })

  local footer = "  <CR> Execute Selected Action  │  j/k Navigate  │  q / ? / <Esc> Close"
  table.insert(lines, footer)
  table.insert(hl_ops, { kind = "footer", row0 = #lines - 1, line = footer })

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "bufferbuddy_help"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  for _, op in ipairs(hl_ops) do
    if op.kind == "header" then
      add_hl(buf, op.row0, 2, op.icon_end, "BufferBuddyHelpIcon")
      add_hl(buf, op.row0, op.icon_end, op.len, "BufferBuddyHelpTitle")
    elseif op.kind == "rule" then
      add_hl(buf, op.row0, 2, op.len, "BufferBuddyHelpRule")
    elseif op.kind == "section" then
      add_hl(buf, op.row0, 2, op.len, op.hl)
    elseif op.kind == "item" then
      add_hl(buf, op.row0, op.bullet_start, op.bullet_end, op.sec_hl)
      highlight_key(buf, op.row0, op.key_start, op.key)
      highlight_desc(buf, op.row0, op.desc_start, op.desc)
    elseif op.kind == "footer" then
      add_hl(buf, op.row0, 2, #op.line, "BufferBuddyHelpFooterText")
      for _, pat in ipairs({ "<CR>", "j/k", " q ", " ? ", "<Esc>" }) do
        local s, e = op.line:find(pat, 1, true)
        if s then
          local trim = (pat == " q " or pat == " ? ")
          add_hl(buf, op.row0, trim and s or (s - 1), trim and (e - 1) or e, "BufferBuddyHelpFooterKey")
        end
      end
      local pos = 1
      while true do
        local s, e = op.line:find("│", pos, true)
        if not s then break end
        add_hl(buf, op.row0, s - 1, e, "BufferBuddyHelpRule")
        pos = e + 1
      end
    end
  end

  vim.bo[buf].modifiable = false
  M._buf = buf

  local cols = vim.o.columns
  local rows = vim.o.lines - vim.o.cmdheight
  local width = math.min(96, math.max(82, math.floor(cols * 0.80)))
  local height = math.min(#lines + 1, math.max(18, math.floor(rows * 0.86)))

  M._win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((rows - height) / 2),
    col = math.floor((cols - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " 󰓩 SuperBuffer Help & Cheatsheet ",
    title_pos = "center",
  })
  vim.wo[M._win].cursorline = true

  if first_action_row then
    pcall(vim.api.nvim_win_set_cursor, M._win, { first_action_row, 0 })
  end

  local mopts = { buffer = buf, silent = true, nowait = true }
  vim.keymap.set("n", "q", M.close, mopts)
  vim.keymap.set("n", "?", M.close, mopts)
  vim.keymap.set("n", "<Esc>", M.close, mopts)
  vim.keymap.set("n", "<CR>", function()
    local row = vim.api.nvim_win_get_cursor(M._win)[1]
    local fn = M._line_actions[row]
    if fn then
      M.close()
      pcall(fn)
    end
  end, mopts)

  return M._win
end

function M.toggle()
  if M._win and vim.api.nvim_win_is_valid(M._win) then
    M.close()
    return nil
  end
  return M.open()
end

return M
